extends Node2D

# Area a fighter must stay inside to avoid losing a life.
const BLAST_ZONE := Rect2(-150, -250, 1580, 1100)

var fighters: Array[Fighter] = []
var platforms: Array[Rect2] = []
var hud: Array[Label] = []
var banner: Label
var game_over := false


func _ready() -> void:
	process_physics_priority = 10  # resolve hits after both fighters move
	_setup_input()
	_add_platform(Rect2(240, 500, 800, 40), false)
	_add_platform(Rect2(330, 370, 200, 16), true)
	_add_platform(Rect2(750, 370, 200, 16), true)
	_add_fighter("p1", Color("4fc3f7"), Vector2(420, 300), 1)
	_add_fighter("p2", Color("ff8a65"), Vector2(860, 300), -1)
	hud = [_add_label(Vector2(100, 640), 32), _add_label(Vector2(880, 640), 32)]
	banner = _add_label(Vector2(0, 120), 40)
	banner.size = Vector2(1280, 100)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_hud()


func _setup_input() -> void:
	_bind("p1_left", [KEY_A], 0, JOY_BUTTON_DPAD_LEFT, -1.0)
	_bind("p1_right", [KEY_D], 0, JOY_BUTTON_DPAD_RIGHT, 1.0)
	_bind("p1_jump", [KEY_W], 0, JOY_BUTTON_A)
	_bind("p1_attack", [KEY_F], 0, JOY_BUTTON_X)
	_bind("p2_left", [KEY_LEFT], 1, JOY_BUTTON_DPAD_LEFT, -1.0)
	_bind("p2_right", [KEY_RIGHT], 1, JOY_BUTTON_DPAD_RIGHT, 1.0)
	_bind("p2_jump", [KEY_UP], 1, JOY_BUTTON_A)
	_bind("p2_attack", [KEY_L], 1, JOY_BUTTON_X)
	_bind("restart", [KEY_R], -1, JOY_BUTTON_START)


func _bind(action: String, keys: Array, device: int, button: JoyButton, stick := 0.0) -> void:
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
		motion.axis = JOY_AXIS_LEFT_X
		motion.axis_value = stick
		InputMap.action_add_event(action, motion)


func _add_platform(rect: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	platforms.append(rect)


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
	add_child(label)
	return label


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	if game_over:
		return

	# Check both hits before applying either, so neither player has priority.
	var hits: Array = []
	for i in 2:
		var attacker := fighters[i]
		var target := fighters[1 - i]
		if attacker.attack_active() and not attacker.has_hit and target.invulnerable <= 0.0 \
				and attacker.hitbox().intersects(target.hurtbox()):
			hits.append([attacker, target, attacker.facing])
	for hit in hits:
		hit[0].has_hit = true
		hit[1].take_hit(hit[2])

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


func _end_game() -> void:
	game_over = true
	var text := "Draw!"
	if fighters[0].stocks > 0:
		text = "Player 1 wins!"
	elif fighters[1].stocks > 0:
		text = "Player 2 wins!"
	banner.text = text + "\nPress R or Start to play again"
	for fighter in fighters:
		fighter.set_physics_process(false)


func _update_hud() -> void:
	for i in 2:
		hud[i].text = "P%d   %d%%   Lives: %d" % [i + 1, fighters[i].damage, maxi(fighters[i].stocks, 0)]
		hud[i].modulate = fighters[i].color


func _draw() -> void:
	for rect in platforms:
		draw_rect(rect, Color("8d99ae"))
