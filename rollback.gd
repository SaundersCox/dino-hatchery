class_name Rollback
extends Node

# Keeps two copies of the game in step. Each side plays its own buttons right
# away, guesses that the partner is still holding what they held last, and when
# the real buttons arrive and differ, rewinds to that frame and replays.
const STEP := 1.0 / 60.0
const DELAY := 1          # frames before your own press takes effect
const MAX_AHEAD := 8      # frames that may be guessed before waiting
const RESEND := 16        # recent inputs in every packet, in case some are lost
const CHECK_EVERY := 30   # compare the two games this often
const LOST_AFTER := 600   # frames of silence before giving up

var main
var net               # sends and receives dictionaries
var player := 0       # which dino is this side's
var frame := 0        # the next frame to play
var mine := {}        # frame -> buttons
var theirs := {}      # frame -> buttons that really arrived
var used := {}        # frame -> the partner buttons it was played with
var states := {}      # frame -> the game just before that frame
var checks := {}      # frame -> fingerprint of the game
var their_checks := {}
var confirmed := -1   # every partner input up to here has arrived
var their_frame := 0
var silence := 0
var rewinds := 0
var mismatches := 0
var lost := false
var over_frame := -1   # the frame the current game ended on, or -1
var sends := 0
# An input is the buttons in the low byte, then perhaps an aimed egg.
const AIMED := 1 << 8
const AIM_Y_OFFSET := 4096


func _ready() -> void:
	for early in DELAY:
		mine[early] = 0


func step() -> void:
	if lost:
		return
	var rewind_to := _receive()
	silence += 1
	if silence > LOST_AFTER or not net.is_open():
		lost = true
		main.banner.modulate.a = 1.0
		main.banner.text = "Lost the connection to your partner.\n" \
				+ ("Tap MENU" if main.touch else "Esc: menu")
		return
	if rewind_to < frame:
		rewinds += 1
		var last := frame
		_load(rewind_to)
		while frame < last:
			_advance()
	# Play a new frame, unless we have guessed too far, or run ahead of the partner.
	var too_far := frame - confirmed > MAX_AHEAD
	var running_ahead := frame - their_frame > 3 and Engine.get_physics_frames() % 8 == 0
	if not too_far and not running_ahead:
		mine[frame + DELAY] = _buttons_now()
		_advance()
	_send()
	main.rules.present()
	_compare()
	_forget_old()


func _buttons_now() -> int:
	var bits := 0
	for button in Fighter.BUTTONS:
		if Input.is_action_pressed("p1_" + button):
			bits |= Fighter.BUTTONS[button]
	if Input.is_action_pressed("restart"):
		bits |= Fighter.AGAIN_BIT
	if main.pending_aim != Vector2.INF:
		var x := clampi(int(main.pending_aim.x), 0, 0xFFFFFF)
		var y := clampi(int(main.pending_aim.y) + AIM_Y_OFFSET, 0, 0xFFFF)
		bits |= AIMED | (x << 9) | (y << 33)
		main.pending_aim = Vector2.INF
	return bits


func _guess(at: int) -> int:
	if theirs.has(at):
		return theirs[at]
	return theirs.get(confirmed, 0) & 0xFF  # held buttons carry on; a toss does not


func _advance() -> void:
	states[frame] = save()
	used[frame] = _guess(frame)
	var pressed := [0, 0]
	pressed[player] = mine.get(frame, 0)
	pressed[1 - player] = used[frame]
	var again := false
	for i in 2:
		var dino: Fighter = main.fighters[i]
		dino.last_buttons = dino.buttons
		dino.buttons = pressed[i] & 0xFF
		dino.toss_at = Vector2.INF
		if pressed[i] & AIMED:
			dino.toss_at = Vector2((pressed[i] >> 9) & 0xFFFFFF, ((pressed[i] >> 33) & 0xFFFF) - AIM_Y_OFFSET)
		again = again or dino.buttons & ~dino.last_buttons & Fighter.AGAIN_BIT != 0
	if main.game_over:
		if again:
			main.rules.restart()
	else:
		for dino in main.fighters:
			dino._physics_process(STEP)
		main.rules.advance(STEP)
	frame += 1
	if not main.game_over:
		over_frame = -1
	elif over_frame < 0 or over_frame > frame:
		over_frame = frame


func save() -> Dictionary:
	return {"dinos": main.fighters.map(func(dino): return dino.save_state()),
			"level": main.rules.save_state()}


func _load(at: int) -> void:
	var state: Dictionary = states[at]
	main.rules.load_state(state.level)
	for i in 2:
		main.fighters[i].load_state(state.dinos[i])
	frame = at


# Takes in what has arrived. Returns the first frame that has to be replayed.
func _receive() -> int:
	var rewind_to := frame
	for packet in net.receive():
		silence = 0
		their_frame = maxi(their_frame, packet.get("frame", 0))
		if packet.has("inputs"):
			var first: int = packet.first
			for i in packet.inputs.size():
				var at: int = first + i
				if theirs.has(at) or at <= confirmed:
					continue
				theirs[at] = packet.inputs[i]
				if at < frame and used.get(at, 0) != theirs[at]:
					rewind_to = mini(rewind_to, at)
		if packet.has("name"):
			main.fighters[1 - player].tag = str(packet.name).left(40)
		if packet.has("check"):
			their_checks[packet.check[0]] = packet.check[1]
		# The host is the judge: if the games ever differ, the guest takes its copy.
		if packet.has("state") and player == 1:
			var at: int = packet.state_frame
			if at <= frame and at > frame - MAX_AHEAD * 4:
				states[at] = packet.state
				rewind_to = mini(rewind_to, at)
	while theirs.has(confirmed + 1):
		confirmed += 1
	return rewind_to


func _send() -> void:
	# Through the server, send every other step: each message covers both frames.
	sends += 1
	if net.relayed and sends % 2 == 1:
		return
	var newest := frame + DELAY - 1
	var first := maxi(newest - RESEND + 1, 0)
	var inputs := PackedInt64Array()
	for at in range(first, newest + 1):
		inputs.append(mine.get(at, 0))
	net.send({"frame": frame, "first": first, "inputs": inputs})


# Once a frame is certain on both sides, the two games must look the same.
func _compare() -> void:
	var at: int = (mini(confirmed, frame - 1) / CHECK_EVERY) * CHECK_EVERY
	if at <= 0 or not states.has(at):
		return
	if not checks.has(at):
		checks[at] = hash(var_to_bytes(states[at]))
		# The name rides along every time, as packets can be lost.
		net.send({"frame": frame, "check": [at, checks[at]], "name": main.fighters[player].tag})
	if their_checks.has(at) and their_checks[at] != checks[at]:
		their_checks.erase(at)
		mismatches += 1
		if player == 0:
			net.send({"frame": frame, "state_frame": at, "state": states[at]})


func _forget_old() -> void:
	var limit := frame - MAX_AHEAD * 6
	for table in [mine, theirs, used, states, checks, their_checks]:
		for at in table.keys():
			if at < limit:
				table.erase(at)
