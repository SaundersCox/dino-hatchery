extends Node2D

# Area a fighter must stay inside to avoid losing a life.
const BLAST_ZONE := Rect2(-150, -250, 1580, 1100)

const COLOR_NAMES := ["Light Green", "Light Red", "Light Blue", "Yellow", "Pink"]
const COLORS := [Color("90ee90"), Color("ff7b7b"), Color("add8e6"), Color("ffe45c"), Color("ffb6d9")]
const FLOOR_Y := 540.0
# Heights are measured up from the main platform. "swing" is how far the left
# and right platforms travel up and down.
const STAGES := [
	{"name": "Low Nest", "side": 100.0, "middle": 200.0, "swing": 0.0},
	{"name": "High Nest", "side": 200.0, "middle": 310.0, "swing": 0.0},
	{"name": "Seesaw", "side": 150.0, "middle": 255.0, "swing": 60.0},
	{"name": "Co-op: Egg Trail"},
]
const SWING_SECONDS := 5.0

# Static, so the choices survive a rematch.
static var picks := [0, 2]
static var stage := 0
static var fighting := false

var ready_players := [false, false]
var one_ways: Array[int] = []  # platforms you can jump up through
var movers: Array = []  # [body, rect index, base y, direction]
var clock := 0.0
var fighters: Array[Fighter] = []
var platforms: Array[Rect2] = []
var hud: Array[Label] = []
var banner: Label
var game_over := false
var ui: CanvasLayer
var coop: Coop
var eggs: Eggs
var practice_wait := 2.0  # phone practice: seconds until the dino tosses
var touch := DisplayServer.is_touchscreen_available()


func _ready() -> void:
	process_physics_priority = 10  # resolve hits after both fighters move
	_setup_input()
	if touch:
		add_child(TouchControls.new())
	ui = CanvasLayer.new()  # text stays put when the co-op camera scrolls
	add_child(ui)
	banner = _add_label(Vector2(0, 40), 36)
	banner.size = Vector2(1280, 600)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fighting:
		start_fight()
	else:
		_update_menu()


func start_fight() -> void:
	fighting = true
	banner.text = ""
	eggs = Eggs.new()
	eggs.main = self
	add_child(eggs)
	if STAGES[stage].name.begins_with("Co-op"):
		coop = Coop.new()
		coop.main = self
		add_child(coop)
		return
	var layout: Dictionary = STAGES[stage]
	_add_platform(Rect2(190, FLOOR_Y, 900, 40), false)
	_add_platform(Rect2(300, FLOOR_Y - layout.side, 200, 16), true, layout.swing, 1.0)
	_add_platform(Rect2(540, FLOOR_Y - layout.middle, 200, 16), true)
	_add_platform(Rect2(780, FLOOR_Y - layout.side, 200, 16), true, layout.swing, -1.0)
	_add_fighter("p1", COLORS[picks[0]], Vector2(400, 180), 1)
	_add_fighter("p2", COLORS[picks[1]], Vector2(880, 180), -1)
	var y := 20 if touch else 640  # keep clear of the thumb buttons
	hud = [_add_label(Vector2(100, y), 32), _add_label(Vector2(720 if touch else 880, y), 32)]
	_update_hud()
	queue_redraw()


func _update_menu() -> void:
	var lines := ["DINO HATCHERY", ""]
	for i in 2:
		var state := "READY" if ready_players[i] else "choosing"
		lines.append("Player %d:  < %s >   %s" % [i + 1, COLOR_NAMES[picks[i]], state])
	lines.append_array(["", "Stage:  " + STAGES[stage].name, "",
		"Left / Right: color      Jump: mode / stage      Toss: ready",
		"P1: A D W S, F toss, G shield      P2: arrows, L toss, K shield"])
	if touch:  # keyboard help would only sit under the buttons
		lines = lines.slice(0, -3) + ["< >: color    JUMP: stage    TOSS: start"]
	banner.text = "\n".join(lines)
	queue_redraw()


func _menu_input() -> void:
	if touch:
		ready_players[1] = true  # one phone, one player, until online play exists
	for i in 2:
		var prefix := "p%d" % (i + 1)
		if Input.is_action_just_pressed(prefix + "_attack"):
			ready_players[i] = not ready_players[i]
		if ready_players[i]:
			continue
		var step := int(Input.is_action_just_pressed(prefix + "_right")) \
				- int(Input.is_action_just_pressed(prefix + "_left"))
		if step != 0:
			picks[i] = posmod(picks[i] + step, COLORS.size())
			if picks[i] == picks[1 - i]:  # no two dinos the same color
				picks[i] = posmod(picks[i] + step, COLORS.size())
		if Input.is_action_just_pressed(prefix + "_jump"):
			stage = (stage + 1) % STAGES.size()
	if ready_players[0] and ready_players[1]:
		start_fight()
	else:
		_update_menu()


func _setup_input() -> void:
	_bind("p1_left", [KEY_A], 0, JOY_BUTTON_DPAD_LEFT, -1.0)
	_bind("p1_right", [KEY_D], 0, JOY_BUTTON_DPAD_RIGHT, 1.0)
	_bind("p1_jump", [KEY_W], 0, JOY_BUTTON_A)
	_bind("p1_attack", [KEY_F], 0, JOY_BUTTON_X)
	_bind("p2_left", [KEY_LEFT], 1, JOY_BUTTON_DPAD_LEFT, -1.0)
	_bind("p2_right", [KEY_RIGHT], 1, JOY_BUTTON_DPAD_RIGHT, 1.0)
	_bind("p2_jump", [KEY_UP], 1, JOY_BUTTON_A)
	_bind("p2_attack", [KEY_L], 1, JOY_BUTTON_X)
	_bind("p1_shield", [KEY_G], 0, JOY_BUTTON_RIGHT_SHOULDER)
	_bind("p1_crouch", [KEY_S], 0, JOY_BUTTON_DPAD_DOWN, 1.0, JOY_AXIS_LEFT_Y)
	_bind("p2_shield", [KEY_K], 1, JOY_BUTTON_RIGHT_SHOULDER)
	_bind("p2_crouch", [KEY_DOWN], 1, JOY_BUTTON_DPAD_DOWN, 1.0, JOY_AXIS_LEFT_Y)
	_bind("restart", [KEY_R], -1, JOY_BUTTON_START)
	_bind("menu", [KEY_ESCAPE], -1, JOY_BUTTON_BACK)


func _bind(action: String, keys: Array, device: int, button: JoyButton, stick := 0.0, axis := JOY_AXIS_LEFT_X) -> void:
	if InputMap.has_action(action):
		return  # already set up before a rematch
	InputMap.add_action(action, 0.3)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	var pad := InputEventJoypadButton.new()
	pad.device = device
	pad.button_index = button
	InputMap.action_add_event(action, pad)
	if stick != 0.0:
		var motion := InputEventJoypadMotion.new()
		motion.device = device
		motion.axis = axis
		motion.axis_value = stick
		InputMap.action_add_event(action, motion)


func _add_platform(rect: Rect2, one_way: bool, swing := 0.0, direction := 0.0) -> void:
	# AnimatableBody2D carries fighters standing on it when it moves.
	var body := AnimatableBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	platforms.append(rect)
	if one_way:
		one_ways.append(platforms.size() - 1)
	if swing > 0.0:
		movers.append([body, platforms.size() - 1, body.position.y, swing * direction])


func _move_platforms(delta: float) -> void:
	clock += delta
	for mover in movers:
		var body: AnimatableBody2D = mover[0]
		body.position.y = mover[2] + mover[3] * sin(TAU * clock / SWING_SECONDS)
		platforms[mover[1]].position.y = body.position.y - platforms[mover[1]].size.y / 2.0
	if not movers.is_empty():
		queue_redraw()


func _add_fighter(prefix: String, color: Color, spawn: Vector2, facing: int) -> void:
	var fighter := Fighter.new()
	fighter.prefix = prefix
	fighter.color = color
	fighter.spawn = spawn
	fighter.position = spawn
	fighter.facing = facing
	add_child(fighter)
	fighters.append(fighter)


func _add_label(at: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	ui.add_child(label)
	return label


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("menu"):
		fighting = false
		get_tree().reload_current_scene()
		return
	if not fighting:
		_menu_input()
		return
	if coop:
		if Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
		elif not game_over:
			coop.step(delta)
			eggs.step(delta)
		return
	_move_platforms(delta)
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	if game_over:
		return

	if touch:
		_practice_toss(delta)
	eggs.step(delta)

	var lost: Array[Fighter] = []
	for fighter in fighters:
		if not BLAST_ZONE.has_point(fighter.position):
			fighter.stocks -= 1
			lost.append(fighter)
	for fighter in lost:
		if fighter.stocks > 0:
			fighter.respawn()
	if fighters.any(func(f): return f.stocks <= 0):
		_end_game()
	_update_hud()


# Until online play exists, the other dino lobs eggs so you can practice parries.
func _practice_toss(delta: float) -> void:
	practice_wait -= delta
	var dummy := fighters[1]
	if practice_wait > 0.0 or dummy.attack_time >= 0.0 or dummy.hitstun > 0.0:
		return
	practice_wait = 2.5
	dummy.facing = 1 if fighters[0].position.x > dummy.position.x else -1
	dummy.aim_at = fighters[0].position
	dummy.attack_time = 0.0


func _end_game() -> void:
	game_over = true
	var text := "Draw!"
	if fighters[0].stocks > 0:
		text = "Player 1 wins!"
	elif fighters[1].stocks > 0:
		text = "Player 2 wins!"
	banner.text = text + "\nR / Start: rematch      Esc / Back: menu"
	for fighter in fighters:
		fighter.set_physics_process(false)


func _update_hud() -> void:
	for i in 2:
		hud[i].text = "P%d   %d%%   Lives: %d" % [i + 1, fighters[i].damage, maxi(fighters[i].stocks, 0)]
		hud[i].modulate = fighters[i].color


func _draw() -> void:
	for rect in platforms:
		draw_rect(rect, Color("8d99ae"))
