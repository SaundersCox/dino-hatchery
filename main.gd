extends Node2D

# Area a fighter must stay inside to avoid losing a life.
const BLAST_ZONE := Rect2(-150, -250, 1580, 1100)

enum Mode { SOLO, COOP, VERSUS }

const COLOR_NAMES := ["Light Green", "Light Red", "Light Blue", "Yellow", "Pink"]
const COLORS := [Color("90ee90"), Color("ff7b7b"), Color("62c4ff"), Color("ffe45c"), Color("ffb6d9")]
const FLOOR_Y := 540.0
# 1v1 stages. Heights are measured up from the main platform. "swing" is how far
# the left and right platforms travel up and down.
const STAGES := [
	{"name": "Low Nest", "side": 100.0, "middle": 200.0, "swing": 0.0},
	{"name": "High Nest", "side": 200.0, "middle": 310.0, "swing": 0.0},
	{"name": "Seesaw", "side": 150.0, "middle": 255.0, "swing": 24.0},
]
# A moving stage sways there and back once, then rests level.
const SWAY_SECONDS := 4.0
const REST_SECONDS := 7.0

# Static, so the choices survive a rematch.
static var mode := Mode.SOLO
static var picks := [0, 2]
static var stage := 0
static var fighting := false
static var cpu := false  # 1 v 1 against the computer

var one_ways: Array[int] = []  # platforms you can jump up through
var movers: Array = []  # [body, rect index, base y, direction]
var clock := 0.0
var pending_aim := Vector2.INF  # where an egg was just aimed, by click or tap
var fighters: Array[Fighter] = []
var platforms: Array[Rect2] = []
var bodies: Array[AnimatableBody2D] = []  # same order as platforms
var hud: Array[Label] = []
var was_over := false
var reported := false  # this game's result has gone to the leaderboards
var egg_counters: Array = []   # 1 v 1: one of each for each player
var heart_tallies: Array = []
var banner: Label
var game_over := false
var ui: CanvasLayer
var menu: Menu
var level: Level
var rules            # the Level, or the Versus match: whichever is being played
var eggs: Eggs
var net: Net          # the connection to the other player, in co-op
var session: Rollback
var touch := DisplayServer.is_touchscreen_available()


func _ready() -> void:
	process_physics_priority = 10  # resolve hits after the dinos move
	_setup_input()
	add_child(Galaxy.new())
	ui = CanvasLayer.new()  # text stays put when the camera scrolls
	add_child(ui)
	banner = _add_label(Vector2(0, 90), 36)
	banner.size = Vector2(1280, 200)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fighting:
		start_fight()
	else:
		menu = Menu.new()
		menu.main = self
		add_child(menu)
		var code := Net.invite_code()
		if not code.is_empty() and not Net.used_invite:
			Net.used_invite = true
			mode = Mode.COOP
			menu.join(code)


# Both players are connected: start the level and keep the two in step.
func start_online() -> void:
	mode = net.mode
	cpu = false
	stage = net.seed % STAGES.size()
	start_fight()
	rules.seed = net.seed
	for fighter in fighters:
		fighter.online = true
		fighter.floor_snap_length = 0.0  # so a rewound frame moves exactly as it first did
		fighter.set_physics_process(false)
	session = Rollback.new()
	session.main = self
	session.net = net
	session.player = 0 if net.hosting else 1
	add_child(session)


func start_fight() -> void:
	fighting = true
	Account.of(get_tree()).start_run()
	if menu:
		menu.queue_free()
		menu = null
	if touch:
		var controls := TouchControls.new()
		controls.main = self
		add_child(controls)
	eggs = Eggs.new()
	eggs.main = self
	add_child(eggs)
	if mode != Mode.VERSUS:
		level = Level.new()
		level.main = self
		rules = level
		add_child(level)
		return
	var layout: Dictionary = STAGES[stage]
	# A rewind can't replay a moving platform's push, so they hold still online.
	var swing: float = 0.0 if net else layout.swing
	_add_platform(Rect2(190, FLOOR_Y, 900, 40), false)
	_add_platform(Rect2(300, FLOOR_Y - layout.side, 200, 16), true, swing, 1.0)
	_add_platform(Rect2(540, FLOOR_Y - layout.middle, 200, 16), true)
	_add_platform(Rect2(780, FLOOR_Y - layout.side, 200, 16), true, swing, -1.0)
	_add_fighter("p1", COLORS[picks[0]], Vector2(400, 180), 1)
	_add_fighter("p2", COLORS[picks[1]], Vector2(880, 180), -1)
	var y := 20 if touch else 640  # keep clear of the thumb buttons
	var right := 660 if touch else 800
	hud = [_add_label(Vector2(40, y), 30), _add_label(Vector2(right, y), 30)]
	heart_tallies = [_add_tally(Vector2(170, y), true), _add_tally(Vector2(right + 130, y), true)]
	egg_counters = [_add_tally(Vector2(295, y), false), _add_tally(Vector2(right + 255, y), false)]
	var match_rules := Versus.new()
	match_rules.main = self
	rules = match_rules
	add_child(match_rules)
	if cpu and not net:
		match_rules.seed = randi()
		fighters[1].online = true  # it takes its buttons from the bot
		var bot := Bot.new()
		bot.main = self
		add_child(bot)
	match_rules.present()
	queue_redraw()


# Shield is bound to the left Shift. Should a browser report its release without
# saying which side, let go anyway so the shield can't stay stuck on.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_SHIFT \
			and not event.pressed and event.location == KEY_LOCATION_UNSPECIFIED:
		Input.action_release("p1_shield")


func _setup_input() -> void:
	_bind("p1_left", [KEY_A], 0, JOY_BUTTON_DPAD_LEFT, -1.0)
	_bind("p1_right", [KEY_D], 0, JOY_BUTTON_DPAD_RIGHT, 1.0)
	_bind("p1_jump", [KEY_SPACE, KEY_W], 0, JOY_BUTTON_A)
	_bind("p1_attack", [KEY_F], 0, JOY_BUTTON_X)
	_bind("p2_left", [KEY_LEFT], 1, JOY_BUTTON_DPAD_LEFT, -1.0)
	_bind("p2_right", [KEY_RIGHT], 1, JOY_BUTTON_DPAD_RIGHT, 1.0)
	_bind("p2_jump", [KEY_UP], 1, JOY_BUTTON_A)
	_bind("p2_attack", [KEY_L], 1, JOY_BUTTON_X)
	_bind("p1_parry", [KEY_E], 0, JOY_BUTTON_Y)
	_bind("p2_parry", [KEY_SEMICOLON], 1, JOY_BUTTON_Y)
	_bind("p1_shield", [KEY_SHIFT], 0, JOY_BUTTON_RIGHT_SHOULDER)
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
		if key == KEY_SHIFT:
			event.location = KEY_LOCATION_LEFT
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
	bodies.append(body)
	if one_way:
		one_ways.append(platforms.size() - 1)
	if swing > 0.0:
		movers.append([body, platforms.size() - 1, body.position.y, swing * direction])


func _move_platforms(delta: float) -> void:
	clock += delta
	var t := fmod(clock, SWAY_SECONDS + REST_SECONDS)
	var sway := sin(TAU * t / SWAY_SECONDS) if t < SWAY_SECONDS else 0.0
	for mover in movers:
		var body: AnimatableBody2D = mover[0]
		# In the level only the area you are in moves; the others wait level.
		var here := not level or int(body.position.x / Level.AREA) == level.area
		body.position.y = mover[2] + (mover[3] * sway if here else 0.0)
		platforms[mover[1]].position.y = body.position.y - platforms[mover[1]].size.y / 2.0
	if not movers.is_empty():
		queue_redraw()


# A spot on the screen to toss an egg at.
func aim(screen: Vector2) -> void:
	if fighting and rules and not game_over:
		pending_aim = get_canvas_transform().affine_inverse() * screen


# Left click. A touch also sends a pretend click, which TouchControls handles
# itself so that thumbs on the buttons don't toss eggs.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		aim(event.position)


func _report() -> void:
	reported = true
	Account.of(get_tree()).report(_result())


# A solo game left part way still counts.
func _report_unfinished() -> void:
	if not session and mode == Mode.SOLO and not reported:
		_report()


# What to tell the leaderboards about this game; nothing against the computer.
func _result() -> Dictionary:
	if not session:
		if mode == Mode.SOLO and level and level.score > 0:
			return {"mode": "SOLO", "score": level.score}
		return {}
	# Both players build the same name for the match, and both must send it.
	var match_name := "%s-%d-%d" % [net.code, net.seed, session.over_frame]
	if mode == Mode.COOP:
		return {"mode": "COOP", "score": level.score, "match": match_name} if level.score > 0 else {}
	var mine: int = fighters[session.player].stocks
	var theirs: int = fighters[1 - session.player].stocks
	if mine == theirs:
		return {}
	return {"mode": "VERSUS", "won": mine > theirs, "match": match_name}


func _add_fighter(prefix: String, color: Color, spawn: Vector2, facing: int) -> void:
	var fighter := Fighter.new()
	fighter.prefix = prefix
	fighter.color = color
	fighter.spawn = spawn
	fighter.position = spawn
	fighter.facing = facing
	fighter.can_toss = false  # eggs are aimed by click or tap, from a supply
	add_child(fighter)
	fighters.append(fighter)


func _add_counter(at: Vector2, font_size: int, caption: String, pulses := 1, rolls := false) -> Counter:
	var counter := Counter.new()
	counter.position = at
	counter.caption = caption
	counter.pulses = pulses
	counter.rolls = rolls
	counter.add_theme_font_size_override("font_size", font_size)
	ui.add_child(counter)
	return counter


func _add_tally(at: Vector2, heart: bool) -> Tally:
	var tally := Tally.new()
	tally.position = at
	tally.heart = heart
	tally.pulses = 3
	if heart:
		tally.slots = 3
	else:
		tally.limit = 3
	tally.add_theme_font_size_override("font_size", 30)
	ui.add_child(tally)
	return tally


func _add_label(at: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	ui.add_child(label)
	return label


func _physics_process(delta: float) -> void:
	if not fighting:
		return  # the menu handles itself
	if Input.is_action_just_pressed("menu"):
		_report_unfinished()
		fighting = false
		get_tree().reload_current_scene()
		return
	if mode != Mode.SOLO:  # each side puts its own name on its own dino
		fighters[session.player if session else 0].tag = Account.of(get_tree()).username
	if session:
		session.step()  # "restart" travels with the other inputs
		if was_over and not game_over:
			Account.of(get_tree()).start_run()  # a rematch
		was_over = game_over
		# Only once both sides' buttons have arrived is the ending certain.
		if not game_over:
			reported = false
		elif not reported and session.confirmed >= session.over_frame:
			_report()
		return
	if game_over and not reported:
		_report()
	if Input.is_action_just_pressed("restart"):
		_report_unfinished()
		get_tree().reload_current_scene()
		return
	if game_over:
		return
	fighters[0].toss_at = pending_aim  # the dino acts on it next frame
	pending_aim = Vector2.INF
	rules.step(delta)
	if game_over and mode == Mode.VERSUS:
		for fighter in fighters:
			fighter.set_physics_process(false)


func _draw() -> void:
	for rect in platforms:
		draw_rect(rect, Color("8d99ae"))
