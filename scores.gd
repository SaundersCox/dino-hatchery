class_name Scores
extends Panel

# The leaderboards: one tab for each mode.
const TABS := ["SOLO", "CO-OP", "1 v 1"]

var menu
var account: Account
var boards := {}
var tab := 0
var rows := Control.new()
var tabs: Array[Button] = []


func _ready() -> void:
	position = Vector2(140, 40)
	size = Vector2(1000, 640)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.08, 0.18, 0.98)
	back.set_corner_radius_all(32)
	add_theme_stylebox_override("panel", back)
	for i in TABS.size():
		var button := _button(TABS[i], Vector2(170 + i * 225, 28), Vector2(210, 64))
		button.pressed.connect(func():
			tab = i
			_show())
		tabs.append(button)
	_button("CLOSE", Vector2(390, 560), Vector2(220, 56)).pressed.connect(func(): visible = false)
	add_child(rows)
	visible = false


func _button(text: String, at: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 28)
	menu._round(button)
	add_child(button)
	return button


func open(mode: int) -> void:
	tab = mode
	visible = true
	boards = {}
	_show("Loading... the server may take a minute to wake.")
	var reply := await account.call_server(HTTPClient.METHOD_GET, "/api/game/scores")
	if reply.code == 200:
		boards = reply.body
		_show()
	else:
		_show("Could not load the scores. Try again later.")


func _show(message := "") -> void:
	for i in tabs.size():
		tabs[i].modulate = Color("ffe45c") if i == tab else Color.WHITE
	for child in rows.get_children():
		child.queue_free()
	if boards.is_empty():
		_cell(Vector2(100, 280), 800, message, Color(0, 0, 0, 0))
		return
	var lines: Array = []
	var head := ["", "Player", "Best score"]
	if tab == 0 or tab == 1:
		head[1] = "Player" if tab == 0 else "Pair"
		for best in boards.get(["solo", "coop"][tab], []):
			lines.append([" & ".join(PackedStringArray(best.players)), str(int(best.score))])
	else:
		head[2] = "Wins - losses"
		for tally in boards.get("versus", []):
			lines.append([str(tally.player), "%d - %d" % [int(tally.wins), int(tally.losses)]])
	_line(116, head[0], head[1], head[2], Color("555a66"))
	for i in lines.size():
		_line(160 + i * 38, str(i + 1), lines[i][0], lines[i][1], Color("3d3a74"))
	if lines.is_empty():
		_cell(Vector2(100, 240), 800, "No scores yet.", Color(0, 0, 0, 0))


func _line(y: float, place: String, who: String, score: String, fill: Color) -> void:
	_cell(Vector2(60, y), 80, place, Color("2a2850"))
	_cell(Vector2(140, y), 560, who, fill)
	_cell(Vector2(700, y), 240, score, fill)


func _cell(at: Vector2, width: float, text: String, fill: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = Vector2(width - 4, 34)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(9)
	label.add_theme_stylebox_override("normal", box)
	rows.add_child(label)
