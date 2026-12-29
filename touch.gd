class_name TouchControls
extends CanvasLayer

# On-screen buttons for phones. They press the same actions as player 1's keys.
const BUTTONS := [
	# action, label, center, radius
	["p1_left", "<", Vector2(90, 560), 62.0],
	["p1_right", ">", Vector2(250, 560), 62.0],
	["p1_crouch", "v", Vector2(170, 655), 56.0],
	["p1_jump", "JUMP", Vector2(1185, 520), 66.0],
	["p1_attack", "HIT", Vector2(1055, 635), 66.0],
	["p1_shield", "SHIELD", Vector2(915, 650), 60.0],
	["menu", "MENU", Vector2(1225, 50), 40.0],
	["restart", "AGAIN", Vector2(1125, 50), 40.0],
]


func _ready() -> void:
	layer = 2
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
		button.passby_press = true  # sliding a thumb between arrows works
		add_child(button)

		var label := Label.new()
		label.text = data[1]
		label.add_theme_font_size_override("font_size", 24)
		label.size = Vector2(radius, radius) * 2.0
		label.position = data[2] - Vector2(radius, radius)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var circle := StyleBoxFlat.new()
		circle.bg_color = Color(1, 1, 1, 0.16)
		circle.set_corner_radius_all(int(radius))
		label.add_theme_stylebox_override("normal", circle)
		add_child(label)
