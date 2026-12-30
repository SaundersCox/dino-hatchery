class_name Menu
extends CanvasLayer

# Mode select, dino color and the help panel.
const MODE_NAMES := ["SOLO", "CO-OP", "1 v 1"]

var main
var mode_buttons: Array[Button] = []
var preview: DinoPreview
var info: Label
var start_button: Button
var cpu_button: Button
var help: Panel
var help_pages: Array[Control] = []  # how to play, then game modes
var page_button: Button
var help_button: Button
var scores: Scores
var account: Account
var account_button: Button
var account_label: Label
var rename_button: Button
var lobby: Panel
var lobby_text: Label
var copy_button: Button


func _exit_tree() -> void:
	if account and account.changed.is_connected(_show_account):
		account.changed.disconnect(_show_account)


func _ready() -> void:
	_text("DINO HATCHERY", Vector2(0, 30), 52)
	for i in MODE_NAMES.size():
		var button := _button(MODE_NAMES[i], Vector2(250 + i * 230, 130), Vector2(210, 80))
		button.pressed.connect(choose_mode.bind(i))
		mode_buttons.append(button)
	help_button = _button("?", Vector2(960, 130), Vector2(80, 80))
	help_button.pressed.connect(toggle_help)
	info = _text("", Vector2(0, 250), 30)
	_button("<", Vector2(380, 390), Vector2(80, 70)).pressed.connect(change_color.bind(-1))
	_button(">", Vector2(820, 390), Vector2(80, 70)).pressed.connect(change_color.bind(1))
	preview = DinoPreview.new()
	preview.position = Vector2(626, 420)
	preview.scale = Vector2(1.6, 1.6)
	add_child(preview)
	start_button = _button("START", Vector2(490, 520), Vector2(300, 100))
	start_button.pressed.connect(start)
	cpu_button = _button("VS COMPUTER", Vector2(660, 520), Vector2(300, 100))
	cpu_button.pressed.connect(start_cpu)
	var github := _button("GitHub", Vector2(1090, 640), Vector2(160, 56))
	github.add_theme_font_size_override("font_size", 24)
	github.pressed.connect(OS.shell_open.bind("https://github.com/SaundersCox/dino-hatchery"))
	_build_account()
	_build_lobby()
	_build_help()
	scores = Scores.new()
	scores.menu = self
	scores.account = account
	add_child(scores)
	_refresh()


func _build_account() -> void:
	account = Account.of(get_tree())
	var board := _button("SCORES", Vector2(30, 640), Vector2(180, 56))
	board.add_theme_font_size_override("font_size", 24)
	board.pressed.connect(func():
		if not help.visible and not lobby.visible:
			scores.open(main.mode))
	account_button = _button("SIGN IN", Vector2(225, 640), Vector2(180, 56))
	account_button.add_theme_font_size_override("font_size", 24)
	account_button.pressed.connect(func():
		if account.token.is_empty():
			account.sign_in()
		else:
			account.sign_out())
	account_button.visible = OS.has_feature("web")
	rename_button = _button("RENAME", Vector2(420, 640), Vector2(180, 56))
	rename_button.add_theme_font_size_override("font_size", 24)
	rename_button.pressed.connect(func():
		if not help.visible and not lobby.visible and not scores.visible:
			account.rename())
	account_label = _text("", Vector2(30, 608), 18)
	account_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	account.changed.connect(_show_account)
	_show_account()


func _show_account() -> void:
	account_button.text = "SIGN IN" if account.token.is_empty() else "SIGN OUT"
	rename_button.visible = not account.username.is_empty()
	account_label.text = "" if account.username.is_empty() else "Signed in as " + account.username


func _text(text: String, at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = Vector2(1280, size * 1.5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _button(text: String, at: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = size
	button.focus_mode = Control.FOCUS_NONE  # keys are handled below
	button.add_theme_font_size_override("font_size", 34)
	_round(button)
	add_child(button)
	return button


# Pill-shaped buttons.
func _round(button: Button) -> void:
	var colors := {"normal": Color("34306b"), "hover": Color("453f8c"),
			"pressed": Color("5a52b0"), "disabled": Color("24233d")}
	for state in colors:
		var box := StyleBoxFlat.new()
		box.bg_color = colors[state]
		box.set_corner_radius_all(int(button.size.y / 2.0))
		box.anti_aliasing = true
		button.add_theme_stylebox_override(state, box)


# One box of a table.
func _cell(page: Control, at: Vector2, size: Vector2, text: String, fill: Color, font := 19) -> void:
	var block := Label.new()
	block.text = text
	block.position = at
	block.size = size - Vector2(4, 4)
	block.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	block.add_theme_font_size_override("font_size", font)
	block.add_theme_constant_override("line_spacing", -4)
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(10)
	block.add_theme_stylebox_override("normal", box)
	page.add_child(block)


func _line(page: Control, y: float, text: String, font := 19, color := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0, y)
	label.size = Vector2(1100, font * 1.5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", color)
	page.add_child(label)


# A row of the frame tables: a name, then [text, width, color] boxes.
func _row(page: Control, y: float, title: String, parts: Array) -> void:
	_cell(page, Vector2(36, y), Vector2(100, 48), title, Color("2a2850"))
	var x := 136.0
	for part in parts:
		_cell(page, Vector2(x, y), Vector2(part[1], 48), part[0], part[2], 18)
		x += part[1]


func _build_help() -> void:
	help = Panel.new()
	help.position = Vector2(90, 25)
	help.size = Vector2(1100, 670)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.08, 0.18, 0.98)
	back.set_corner_radius_all(32)
	help.add_theme_stylebox_override("panel", back)
	help_pages = [_build_how_to(), _build_modes()]
	for page in help_pages:
		help.add_child(page)
	page_button = _help_button("GAME MODES", 300)
	page_button.pressed.connect(func(): _show_page(0 if help_pages[1].visible else 1))
	_help_button("CLOSE", 580).pressed.connect(toggle_help)
	help.visible = false
	add_child(help)


func _help_button(text: String, x: float) -> Button:
	var button := Button.new()
	button.text = text
	button.position = Vector2(x, 600)
	button.size = Vector2(220, 56)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 26)
	_round(button)
	help.add_child(button)
	return button


func _show_page(index: int) -> void:
	for i in help_pages.size():
		help_pages[i].visible = i == index
	page_button.text = "GAME MODES" if index == 0 else "HOW TO PLAY"


func _build_how_to() -> Control:
	var page := Control.new()
	var name_fill := Color("2a2850")
	var value_fill := Color("3d3a74")
	var gold_text := Color("ffe45c")
	_line(page, 10, "HOW TO PLAY", 30)
	_line(page, 52, "Goal: rack up points and clear levels by reflecting lasers and tossing eggs at bad guys.", 22, gold_text)
	var controls := [
		["Run", "A / D"], ["Shield", "Left Shift"],
		["Jump", "Space or W"], ["Parry button", "E (jumps out for you)"],
		["Crouch, fast fall", "S"], ["Toss an egg", "Left click"],
		["Drop through", "Shield, then tap S"], ["Restart / menu", "R / Esc"],
	]
	if main.touch:
		controls = [
			["Run", "Left pad"], ["Shield", "SHIELD"],
			["Jump", "Oval, or slide from Shield"], ["Parry button", "PARRY (jumps out for you)"],
			["Crouch, fast fall", "Bottom of the pad"], ["Toss an egg", "Tap the level"],
			["Drop through", "Shield, then slide down"], ["Restart / menu", "AGAIN / MENU"],
		]
	for i in controls.size():
		var x := 36.0 + (i % 2) * 516.0
		var y := 92.0 + (i / 2) * 36.0
		_cell(page, Vector2(x, y), Vector2(200, 36), controls[i][0], name_fill)
		_cell(page, Vector2(x + 200, y), Vector2(312, 36), controls[i][1], value_fill)

	var teal := Color("0097a7")
	var gold := Color("b58900")
	var red := Color("8a4444")
	var grey := Color("555a66")
	_line(page, 244, "SHIELD: pressing it is frame 1 (60 frames = 1 second). What a laser does on each frame:", 20)
	_row(page, 276, "Body", [["1-2  REFLECT", 260, teal], ["3-6  blocked (5-6 wear the shield down)", 560, red], ["7+  in the egg", 180, red]])
	_row(page, 324, "Head", [["1-2  REFLECT", 260, teal], ["3-6  PARRY if you jump out", 560, gold], ["7+  in the egg", 180, red]])
	_row(page, 372, "Jump", [["1  press Shield", 130, grey], ["2-6  jump out", 690, grey], ["7+  stuck", 180, grey]])
	_line(page, 428, "EGG TOSS, 54 frames", 20)
	_row(page, 460, "Egg", [["1-17  wind up", 320, grey], ["18  egg leaves", 220, gold], ["19-54  finishing: stuck if on the ground", 460, grey]])
	_line(page, 516, "Tip: crouch, shield, then jump fast. Your head rises into high shots, which makes a parry easier.")
	_line(page, 546, "To reach an enemy on a platform, reflect from the same platform, or toss an egg.")
	return page


func _build_modes() -> Control:
	var page := Control.new()
	var head := Color("555a66")
	var name_fill := Color("2a2850")
	var value_fill := Color("3d3a74")
	_line(page, 14, "GAME MODES", 30)
	var modes := [
		["Mode", "Players", "How it works"],
		["Solo", "1", "Clear each area to scroll on. 3 lives, a boss every 3rd area."],
		["Co-op", "2 online", "The same level with shared lives and eggs. START gives an invite link."],
		["1 v 1", "1 or 2", "Eggs and falls cost a heart. Play online or vs the computer."],
	]
	for i in modes.size():
		var y := 66.0 + i * 52.0
		_cell(page, Vector2(36, y), Vector2(120, 52), modes[i][0], head if i == 0 else name_fill)
		_cell(page, Vector2(156, y), Vector2(130, 52), modes[i][1], head if i == 0 else value_fill)
		_cell(page, Vector2(286, y), Vector2(778, 52), modes[i][2], head if i == 0 else value_fill)
	_line(page, 290, "POINTS (solo and co-op)", 22)
	var points := [
		["Reflect a laser", "100"], ["Jump out of a parry or reflect", "200"],
		["Enemy beaten by a laser", "100"], ["Enemy beaten by an egg", "50"],
		["Area cleared", "300, and 1 more egg"], ["Boss beaten", "1 more life"],
	]
	for i in points.size():
		var y := 326.0 + i * 36.0
		_cell(page, Vector2(250, y), Vector2(360, 36), points[i][0], name_fill)
		_cell(page, Vector2(610, y), Vector2(240, 36), points[i][1], value_fill)
	_line(page, 556, "Keys: 1 2 3 pick a mode, H opens help, Enter starts.", 18)
	page.visible = false
	return page


func toggle_help() -> void:
	_show_page(0)
	help.visible = not help.visible


func choose_mode(index: int) -> void:
	if mode_buttons[index].disabled or lobby.visible:
		return
	main.mode = index
	_refresh()


func change_color(step: int) -> void:
	if lobby.visible:
		return
	main.picks[0] = posmod(main.picks[0] + step, main.COLORS.size())
	_refresh()


func start() -> void:
	if scores.visible:
		return
	if help.visible or lobby.visible:
		return
	if main.mode != main.Mode.SOLO:
		_connect()
		main.net.mode = main.mode
		main.net.host(main.picks[0])
	else:
		main.start_fight.call_deferred()


func start_cpu() -> void:
	if scores.visible:
		return
	if help.visible or lobby.visible or main.mode != main.Mode.VERSUS:
		return
	main.cpu = true
	main.stage = randi() % main.STAGES.size()
	if main.picks[1] == main.picks[0]:
		main.picks[1] = (main.picks[0] + 2) % main.COLORS.size()
	main.start_fight.call_deferred()


# Opened from an invite link.
func join(code: String) -> void:
	_refresh()
	_connect()
	main.net.join(code, main.picks[0])


func _connect() -> void:
	var net := Net.new()
	main.net = net
	main.add_child(net)
	lobby.visible = true
	copy_button.visible = false
	net.status.connect(func(text):
		lobby_text.text = text
		copy_button.visible = net.hosting and not net.code.is_empty())
	net.connected.connect(func():
		main.picks = [net.my_color, net.their_color] if net.hosting else [net.their_color, net.my_color]
		if main.picks[1] == main.picks[0]:  # tell the two dinos apart
			main.picks[1] = (main.picks[0] + 2) % main.COLORS.size()
		main.start_online.call_deferred())


func _cancel() -> void:
	if main.net:
		main.net.close()
		main.net.queue_free()
		main.net = null
	lobby.visible = false


func _build_lobby() -> void:
	lobby = Panel.new()
	lobby.position = Vector2(140, 240)
	lobby.size = Vector2(1000, 420)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.08, 0.18, 0.98)
	back.set_corner_radius_all(32)
	lobby.add_theme_stylebox_override("panel", back)
	lobby_text = Label.new()
	lobby_text.position = Vector2(40, 40)
	lobby_text.size = Vector2(920, 220)
	lobby_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	lobby_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_text.add_theme_font_size_override("font_size", 28)
	lobby.add_child(lobby_text)
	copy_button = Button.new()
	copy_button.text = "COPY LINK"
	copy_button.position = Vector2(210, 300)
	copy_button.size = Vector2(280, 80)
	copy_button.focus_mode = Control.FOCUS_NONE
	copy_button.add_theme_font_size_override("font_size", 28)
	copy_button.pressed.connect(func():
		DisplayServer.clipboard_set(main.net.invite_link())
		copy_button.text = "COPIED")
	_round(copy_button)
	lobby.add_child(copy_button)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.position = Vector2(530, 300)
	cancel.size = Vector2(260, 80)
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.add_theme_font_size_override("font_size", 28)
	cancel.pressed.connect(_cancel)
	_round(cancel)
	lobby.add_child(cancel)
	lobby.visible = false
	add_child(lobby)


func _refresh() -> void:
	for i in mode_buttons.size():
		mode_buttons[i].modulate = Color("ffe45c") if i == main.mode else Color.WHITE
	info.text = [
		"Side-scroller: reflect the lasers to defeat the enemies.",
		"Play the side-scroller together: START gives you an invite link.",
		"Land an egg or knock them off to take a heart. Click or tap to toss.",
	][main.mode]
	preview.color = main.COLORS[main.picks[0]]
	var versus: bool = main.mode == main.Mode.VERSUS
	cpu_button.visible = versus
	start_button.position.x = 320.0 if versus else 490.0
	start_button.text = "ONLINE" if versus else "START"


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			choose_mode(event.physical_keycode - KEY_1)
		KEY_H:
			toggle_help()
		KEY_A:
			change_color(-1)
		KEY_D:
			change_color(1)
		KEY_ENTER, KEY_F:
			start()
