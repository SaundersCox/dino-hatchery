class_name TouchControls
extends CanvasLayer

# On-screen buttons for phones. They press the same actions as player 1's keys.
# Left thumb: two halves to run, with a rounded bottom edge to crouch.
const PAD_AT := Vector2(170, 560)
const PAD_RADIUS := 120.0
const CROUCH_LINE := 55.0  # this far below the middle counts as crouch
const SHIELD_AT := Vector2(1040, 645)
const SHIELD_RADIUS := 62.0
const JUMP_AT := Vector2(1185, 505)
const JUMP_RADIUS := 68.0
# The curved strip from Shield up to Jump.
const BRIDGE := [SHIELD_AT, Vector2(1120, 632), Vector2(1166, 588), JUMP_AT]
const BUTTONS := [
	# action, label, center, radius
	["p1_jump", "JUMP", JUMP_AT, JUMP_RADIUS],
	["p1_attack", "TOSS", Vector2(895, 650), 62.0],
	["menu", "MENU", Vector2(1225, 50), 40.0],
	["restart", "AGAIN", Vector2(1125, 50), 40.0],
]

var finger := -1     # the finger that started on Shield
var jumped := false  # it has slid up to Jump
var pad_finger := -1


func _ready() -> void:
	layer = 2
	var strip := Line2D.new()
	strip.points = PackedVector2Array(BRIDGE)
	strip.width = 74.0
	strip.default_color = Color(1, 1, 1, 0.1)
	strip.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(strip)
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


func _add_circle(text: String, center: Vector2, radius: float) -> void:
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


# Shield is handled by hand so one thumb can hold it and then slide into Jump.
func _input(event: InputEvent) -> void:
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
		elif not event.pressed and event.index == finger:
			finger = -1
			Input.action_release("p1_shield")
			if jumped:
				Input.action_release("p1_jump")
	elif event is InputEventScreenDrag and event.index == finger and not jumped:
		if event.position.distance_to(JUMP_AT) <= JUMP_RADIUS:
			jumped = true
			Input.action_release("p1_shield")
			Input.action_press("p1_jump")
