class_name TouchControls
extends CanvasLayer

# On-screen buttons for phones. They press the same actions as player 1's keys.
# Left thumb: two halves to run, with a rounded bottom edge to crouch.
const PAD_AT := Vector2(170, 560)
const PAD_RADIUS := 120.0
const CROUCH_LINE := 55.0  # this far below the middle counts as crouch
const SHIELD_AT := Vector2(1100, 635)
const SHIELD_RADIUS := 62.0
# Jump is an oval tucked behind Shield, as tall as Shield is wide, pointing up
# and away from the screen's corner at 45 degrees.
const JUMP_AT := Vector2(1012, 547)
const JUMP_HALF := Vector2(115, 62)  # half length, half width
const JUMP_ANGLE := PI / 4.0
const BUTTONS := [
	# action, label, center, radius
	["p1_parry", "PARRY", Vector2(880, 658), 58.0],
	["menu", "MENU", Vector2(1225, 50), 40.0],
	["restart", "AGAIN", Vector2(1125, 50), 40.0],
]

var main
var jump_finger := -1
var finger := -1     # the finger that started on Shield
var jumped := false  # it has slid up to Jump
var pad_finger := -1
var aim_finger := -1  # 1 v 1: hold on the level to see the arc, let go to toss


func _ready() -> void:
	layer = 2
	var oval := PackedVector2Array()
	for i in 48:
		var angle := TAU * i / 48.0
		oval.append(JUMP_AT + (Vector2(cos(angle), sin(angle)) * JUMP_HALF).rotated(JUMP_ANGLE))
	_add_shape(oval, Color(1, 1, 1, 0.14))
	var jump := Label.new()
	jump.text = "JUMP"
	jump.add_theme_font_size_override("font_size", 24)
	jump.position = JUMP_AT + Vector2(-62, -52)
	add_child(jump)
	for data in BUTTONS:
		var radius: float = data[3]
		var button := TouchScreenButton.new()
		button.action = data[0]
		var shape := CircleShape2D.new()
		shape.radius = radius
		button.shape = shape
		button.position = data[2]
		button.shape_centered = false
		button.shape_visible = false
		add_child(button)
		_add_circle(data[1], data[2], radius)
	_add_pad()
	_add_circle("SHIELD", SHIELD_AT, SHIELD_RADIUS)


func _show_aim(screen: Vector2) -> void:
	if main.rules is Versus:
		main.rules.aim_spot = Vector2.INF if screen == Vector2.INF \
				else main.get_canvas_transform().affine_inverse() * screen


func _add_circle(text: String, center: Vector2, radius: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.size = Vector2(radius, radius) * 2.0
	label.position = center - Vector2(radius, radius)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var circle := StyleBoxFlat.new()
	circle.bg_color = Color(1, 1, 1, 0.16)
	circle.set_corner_radius_all(int(radius))
	label.add_theme_stylebox_override("normal", circle)
	add_child(label)
	return label


func _on_jump(at: Vector2) -> bool:
	var local := (at - JUMP_AT).rotated(-JUMP_ANGLE) / JUMP_HALF
	return local.length() <= 1.0 and at.distance_to(SHIELD_AT) > SHIELD_RADIUS


func _on_button(at: Vector2) -> bool:
	for data in BUTTONS:
		if at.distance_to(data[2]) <= data[3]:
			return true
	return false


func _add_pad() -> void:
	_add_shape(_arc(0.0, TAU), Color(1, 1, 1, 0.14))
	var edge := asin(CROUCH_LINE / PAD_RADIUS)
	_add_shape(_arc(edge, PI - edge), Color(1, 1, 1, 0.14))  # the rounded bottom
	var split := Line2D.new()
	split.points = PackedVector2Array([PAD_AT + Vector2(0, -PAD_RADIUS), PAD_AT + Vector2(0, CROUCH_LINE)])
	split.width = 3.0
	split.default_color = Color(1, 1, 1, 0.4)
	add_child(split)
	for data in [["<", Vector2(-60, -15)], [">", Vector2(60, -15)], ["v", Vector2(0, 85)]]:
		var label := Label.new()
		label.text = data[0]
		label.add_theme_font_size_override("font_size", 34)
		label.position = PAD_AT + data[1] - Vector2(10, 22)
		add_child(label)


func _arc(from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 40
	for i in steps if to - from >= TAU else steps + 1:
		points.append(PAD_AT + Vector2.from_angle(lerpf(from, to, i / float(steps))) * PAD_RADIUS)
	return points


func _add_shape(points: PackedVector2Array, color: Color) -> void:
	var shape := Polygon2D.new()
	shape.polygon = points
	shape.color = color
	add_child(shape)


# Holds whatever the left thumb is over.
func _steer(at: Vector2) -> void:
	var offset := at - PAD_AT
	var low := offset.y > CROUCH_LINE
	# The bottom corners give down plus a direction, for wavedashes.
	_hold("p1_left", offset.x < (-45.0 if low else 0.0))
	_hold("p1_right", offset.x > (45.0 if low else 0.0))
	_hold("p1_crouch", low)


func _hold(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down and Input.is_action_pressed(action):
		Input.action_release(action)


func _release_pad() -> void:
	pad_finger = -1
	for action in ["p1_left", "p1_right", "p1_crouch"]:
		_hold(action, false)


# MENU or AGAIN can remove these controls while a thumb is still down.
func _exit_tree() -> void:
	for action in ["p1_shield", "p1_jump", "p1_left", "p1_right", "p1_crouch"]:
		_hold(action, false)


# A new touch with a finger's number means its release never arrived.
func _forget(index: int) -> void:
	if index == finger:
		finger = -1
		Input.action_release("p1_shield")
		if jumped:
			Input.action_release("p1_jump")
	if index == jump_finger:
		jump_finger = -1
		Input.action_release("p1_jump")
	if index == pad_finger:
		_release_pad()
	if index == aim_finger:
		aim_finger = -1
		_show_aim(Vector2.INF)


# Shield is handled by hand so one thumb can hold it and then slide into Jump.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_forget(event.index)
	if event is InputEventScreenTouch and event.pressed and pad_finger < 0 \
			and event.position.distance_to(PAD_AT) <= PAD_RADIUS + 30.0:
		pad_finger = event.index
		_steer(event.position)
	elif event is InputEventScreenTouch and not event.pressed and event.index == pad_finger:
		_release_pad()
	elif event is InputEventScreenDrag and event.index == pad_finger:
		_steer(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and finger < 0 and event.position.distance_to(SHIELD_AT) <= SHIELD_RADIUS:
			finger = event.index
			jumped = false
			Input.action_press("p1_shield")
		elif event.pressed and jump_finger < 0 and _on_jump(event.position):
			jump_finger = event.index
			Input.action_press("p1_jump")
		elif event.pressed and not _on_button(event.position) \
				and event.position.distance_to(PAD_AT) > PAD_RADIUS + 30.0 \
				and event.position.distance_to(SHIELD_AT) > SHIELD_RADIUS and not _on_jump(event.position):
			if main.mode == main.Mode.VERSUS:
				aim_finger = event.index
				_show_aim(event.position)
			else:
				main.aim(event.position)  # a tap on the level tosses an egg there
		elif not event.pressed and event.index == aim_finger:
			aim_finger = -1
			_show_aim(Vector2.INF)
			main.aim(event.position)
		elif not event.pressed and event.index == jump_finger:
			jump_finger = -1
			Input.action_release("p1_jump")
		elif not event.pressed and event.index == finger:
			finger = -1
			Input.action_release("p1_shield")
			if jumped:
				Input.action_release("p1_jump")
	elif event is InputEventScreenDrag and event.index == aim_finger:
		_show_aim(event.position)
	elif event is InputEventScreenDrag and event.index == finger and not jumped:
		if _on_jump(event.position):
			jumped = true
			Input.action_release("p1_shield")
			Input.action_press("p1_jump")
