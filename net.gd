class_name Net
extends Node

# Connects two players' browsers directly (WebRTC). A small server only passes
# the two connection descriptions between them, under a room code.
signal status(text: String)
signal connected

const SERVER := "https://planatee.onrender.com"
const STUN := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]}
const GATHER_SECONDS := 4.0

static var used_invite := false  # join from the link only once

var hosting := false
var code := ""
var seed := 0
var my_color := 0
var their_color := 0
var peer: WebRTCPeerConnection
var channel: WebRTCDataChannel
var request: HTTPRequest
var description := {}   # our offer or answer, with the ways to reach us
var gathering := 0.0    # seconds spent collecting those
var waiting_to_send := false
var opened := false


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
	status.emit("Connecting...")
	peer.set_remote_description("offer", offer.sdp)
	_add_candidates(offer)


func is_open() -> bool:
	return channel != null and channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN


func send(packet: Dictionary) -> void:
	if is_open():
		channel.put_packet(var_to_bytes(packet))


func receive() -> Array:
	var packets := []
	if peer:
		peer.poll()
	while channel and channel.get_available_packet_count() > 0:
		# bytes_to_var never creates objects, so a packet can only carry plain data.
		var packet = bytes_to_var(channel.get_packet())
		if packet is Dictionary:
			packets.append(packet)
	return packets


func close() -> void:
	if peer:
		peer.close()
	peer = null
	channel = null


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
	description = {"sdp": sdp, "candidates": [], "color": my_color, "seed": seed}
	peer.set_local_description(type, sdp)
	gathering = 0.0
	waiting_to_send = true


func _add_candidates(other: Dictionary) -> void:
	for entry in other.get("candidates", []):
		peer.add_ice_candidate(entry[0], int(entry[1]), entry[2])


func _process(delta: float) -> void:
	if not peer:
		return
	if not opened:
		peer.poll()
	if waiting_to_send:
		gathering += delta
		if peer.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE \
				or gathering > GATHER_SECONDS:
			waiting_to_send = false
			if hosting:
				_open_room()
			else:
				_answer()
	if not opened and is_open():
		opened = true
		connected.emit()
	elif not opened and peer.get_connection_state() == WebRTCPeerConnection.STATE_FAILED:
		status.emit("Could not connect. Some networks block direct play.")
		close()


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
			return


func _answer() -> void:
	var reply := await _call(HTTPClient.METHOD_PUT, "/api/game/rooms/" + code + "/answer",
			{"answer": JSON.stringify(description)})
	if not reply.is_empty():
		status.emit("Connecting...")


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
