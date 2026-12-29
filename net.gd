class_name Net
extends Node

# Connects two players' browsers directly (WebRTC). A small server passes the
# two connection descriptions between them, under a room code. If they can't
# reach each other directly, the same server relays the game instead.
signal status(text: String)
signal connected

const SERVER := "https://planatee.onrender.com"
const STUN := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]}
const GATHER_SECONDS := 4.0
const DIRECT_SECONDS := 6.0   # how long to try directly before relaying
const GIVE_UP_SECONDS := 25.0
# First byte of a tightly packed input message. A packed Dictionary, used for
# everything else, never starts with this.
const INPUTS := 1
const HEADER := 12  # marker, frame, first frame, count, which inputs are aimed

static var used_invite := false  # join from the link only once

var hosting := false
var code := ""
var seed := 0
var my_color := 0
var their_color := 0
var mode := 0           # co-op or 1 v 1: the host decides
var peer: WebRTCPeerConnection
var channel: WebRTCDataChannel
var request: HTTPRequest
var description := {}   # our offer or answer, with the ways to reach us
var gathering := 0.0    # seconds spent collecting those
var waiting_to_send := false
var opened := false
var relay: WebSocketPeer
var relayed := false    # the game is going through the server
var waited := 0.0       # seconds since both halves were swapped
var early: Array = []   # packets that arrived before the game began


# The code in an invite link such as ...?join=ABC123, or "".
static func invite_code() -> String:
	if not OS.has_feature("web"):
		return ""
	var found = JavaScriptBridge.eval("new URLSearchParams(location.search).get('join') || ''", true)
	return str(found).to_upper() if found else ""


func invite_link() -> String:
	if not OS.has_feature("web"):
		return code
	return str(JavaScriptBridge.eval("location.origin + location.pathname", true)) + "?join=" + code


func _ready() -> void:
	request = HTTPRequest.new()
	request.timeout = 90.0  # a sleeping server takes a while to wake
	request.accept_gzip = false  # the browser already handles compression
	add_child(request)


func host(color: int) -> void:
	hosting = true
	my_color = color
	seed = randi()
	if not _make_peer():
		return
	status.emit("Setting up...")
	peer.create_offer()


func join(room: String, color: int) -> void:
	hosting = false
	code = room.uri_encode()
	my_color = color
	status.emit("Finding the game (the server may take a minute to wake)...")
	var reply := await _call(HTTPClient.METHOD_GET, "/api/game/rooms/" + code)
	if reply.is_empty():
		return
	var offer = JSON.parse_string(reply.get("offer", ""))
	if not offer is Dictionary or not _make_peer():
		status.emit("Could not read that invite.")
		return
	seed = int(offer.get("seed", 0))
	their_color = int(offer.get("color", 0))
	mode = int(offer.get("mode", 1))
	status.emit("Connecting...")
	peer.set_remote_description("offer", offer.sdp)
	_add_candidates(offer)


func is_open() -> bool:
	if relayed:
		return relay != null and relay.get_ready_state() == WebSocketPeer.STATE_OPEN
	return channel != null and channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN


func send(packet: Dictionary) -> void:
	if not is_open():
		return
	var bytes := pack(packet)
	if relayed:
		relay.send(bytes)
	else:
		channel.put_packet(bytes)


func receive() -> Array:
	var packets := early
	early = []
	packets.append_array(_read_relay() if relayed else _read_direct())
	return packets


func _read_direct() -> Array:
	var packets := []
	if peer:
		peer.poll()
	while channel and channel.get_available_packet_count() > 0:
		_unpack(channel.get_packet(), packets)
	return packets


func _read_relay() -> Array:
	var packets := []
	if relay:
		relay.poll()
		while relay.get_available_packet_count() > 0:
			_unpack(relay.get_packet(), packets)
	return packets


# Button presses go out many times a second, so they are packed by hand: one
# byte per frame, plus eight for the rare frame that aims an egg.
static func pack(packet: Dictionary) -> PackedByteArray:
	if not packet.has("inputs"):
		return var_to_bytes(packet)
	var inputs: PackedInt64Array = packet.inputs
	var bytes := PackedByteArray()
	bytes.resize(HEADER + inputs.size())
	bytes.encode_u8(0, INPUTS)
	bytes.encode_u32(1, packet.frame)
	bytes.encode_u32(5, packet.first)
	bytes.encode_u8(9, inputs.size())
	var aimed := 0
	for i in inputs.size():
		bytes.encode_u8(HEADER + i, inputs[i] & 0xFF)
		if inputs[i] > 0xFF:
			aimed |= 1 << i
			bytes.resize(bytes.size() + 8)
			bytes.encode_s64(bytes.size() - 8, inputs[i])
	bytes.encode_u16(10, aimed)
	return bytes


# Returns {} for anything malformed. bytes_to_var never creates objects, so a
# packet can only carry plain data.
static func unpack(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty():
		return {}
	if bytes[0] != INPUTS:
		var packet = bytes_to_var(bytes)
		return packet if packet is Dictionary else {}
	if bytes.size() < HEADER:
		return {}
	var count := bytes.decode_u8(9)
	var aimed := bytes.decode_u16(10)
	var extra := 0
	for i in 16:
		extra += 8 * ((aimed >> i) & 1)
	if count > 16 or bytes.size() != HEADER + count + extra:
		return {}
	var inputs := PackedInt64Array()
	var at := HEADER + count
	for i in count:
		if aimed & (1 << i):
			inputs.append(bytes.decode_s64(at))
			at += 8
		else:
			inputs.append(bytes.decode_u8(HEADER + i))
	return {"frame": bytes.decode_u32(1), "first": bytes.decode_u32(5), "inputs": inputs}


func _unpack(bytes: PackedByteArray, into: Array) -> void:
	var packet := unpack(bytes)
	if not packet.is_empty():
		into.append(packet)


func close() -> void:
	if peer:
		peer.close()
	if relay:
		relay.close(1000)
	peer = null
	channel = null
	relay = null


# Joins the server's relay, ready in case the direct connection doesn't work.
func _open_relay() -> void:
	relay = WebSocketPeer.new()
	var url := "%s/api/game/relay?code=%s&side=%d" % [SERVER.replace("http", "ws"), code, 0 if hosting else 1]
	if relay.connect_to_url(url) != OK:
		relay = null


func _make_peer() -> bool:
	peer = WebRTCPeerConnection.new()
	if peer.initialize(STUN) != OK:
		status.emit("Online play needs the browser version.")
		peer = null
		return false
	peer.session_description_created.connect(_described)
	peer.ice_candidate_created.connect(func(media, index, sdp):
		if description.has("candidates"):
			description.candidates.append([media, index, sdp]))
	# Both sides make the same channel. Lost packets are not resent: newer ones
	# carry the same inputs again.
	channel = peer.create_data_channel("game", {"negotiated": true, "id": 1,
			"ordered": false, "maxRetransmits": 0})
	return true


func _described(type: String, sdp: String) -> void:
	description = {"sdp": sdp, "candidates": [], "color": my_color, "seed": seed, "mode": mode}
	peer.set_local_description(type, sdp)
	gathering = 0.0
	waiting_to_send = true


func _add_candidates(other: Dictionary) -> void:
	for entry in other.get("candidates", []):
		peer.add_ice_candidate(entry[0], int(entry[1]), entry[2])


func _process(delta: float) -> void:
	if not peer:
		return
	if waiting_to_send:
		peer.poll()
		gathering += delta
		if peer.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE \
				or gathering > GATHER_SECONDS:
			waiting_to_send = false
			if hosting:
				_open_room()
			else:
				_answer()
	if not opened:
		_choose_route(delta)


# The host picks the route: direct if it opens, otherwise the server. The guest
# follows whichever one the host's game arrives on.
func _choose_route(delta: float) -> void:
	var direct := _read_direct()
	var through := _read_relay()
	if relay:
		waited += delta
	if hosting and is_open():
		_start(false, [])
	elif hosting and relay and relay.get_ready_state() == WebSocketPeer.STATE_OPEN \
			and (waited > DIRECT_SECONDS or peer.get_connection_state() == WebRTCPeerConnection.STATE_FAILED):
		_start(true, [])
	elif not hosting and not direct.is_empty():
		_start(false, direct)
	elif not hosting and not through.is_empty():
		_start(true, through)
	elif waited > GIVE_UP_SECONDS:
		status.emit("Could not connect. Try again, or try another network.")
		close()


func _start(through_server: bool, packets: Array) -> void:
	opened = true
	relayed = through_server
	early = packets
	if not relayed and relay:
		relay.close(1000)  # "no longer needed": the partner stays connected
		relay = null
	connected.emit()


func _open_room() -> void:
	status.emit("Making your invite (the server may take a minute to wake)...")
	var reply := await _call(HTTPClient.METHOD_POST, "/api/game/rooms",
			{"offer": JSON.stringify(description)})
	if reply.is_empty():
		return
	code = reply.code
	status.emit("Send this link to your partner:\n" + invite_link())
	# Ask until the partner has answered.
	while peer and not opened:
		await get_tree().create_timer(1.5).timeout
		if not peer:
			return
		var room := await _call(HTTPClient.METHOD_GET, "/api/game/rooms/" + code)
		if room.is_empty():
			return
		var answer = JSON.parse_string(room.answer) if room.get("answer") else null
		if answer is Dictionary:
			status.emit("Partner found. Connecting...")
			their_color = int(answer.get("color", 0))
			peer.set_remote_description("answer", answer.sdp)
			_add_candidates(answer)
			_open_relay()
			return


func _answer() -> void:
	var reply := await _call(HTTPClient.METHOD_PUT, "/api/game/rooms/" + code + "/answer",
			{"answer": JSON.stringify(description)})
	if not reply.is_empty():
		status.emit("Connecting...")
		_open_relay()


# Returns the server's reply, or {} after reporting what went wrong.
func _call(method: int, path: String, body := {}) -> Dictionary:
	var headers := PackedStringArray(["Content-Type: application/json"])
	var text := "" if body.is_empty() else JSON.stringify(body)
	if request.request(SERVER + path, headers, method, text) != OK:
		status.emit("Could not reach the server.")
		return {}
	var result: Array = await request.request_completed
	var code_number: int = result[1]
	var reply: String = result[3].get_string_from_utf8()
	var parsed = JSON.parse_string(reply) if not reply.is_empty() else null
	if code_number >= 200 and code_number < 300:
		return parsed if parsed is Dictionary else {"ok": true}
	if parsed is Dictionary and parsed.get("error") is Dictionary:
		status.emit(str(parsed.error.get("message", "The server refused.")))
	else:
		status.emit("The online server isn't available yet. Try again later.")
	return {}
