class_name Menu
extends CanvasLayer

# Mode select, dino color and the help panel.
const MODE_NAMES := ["SOLO", "CO-OP", "1V1"]

var main
var mode_buttons: Array[Button] = []
var preview: DinoPreview
var info: Label
var start_button: Button
var help: Panel
var help_button: Button
var lobby: Panel
var lobby_text: Label
var copy_button: Button


func _ready() -> void:
	_text("DINO HATCHERY", Vector2(0, 30), 52)
	for i in MODE_NAMES.size():
		var button := _button(MODE_NAMES[i], Vector2(250 + i * 230, 130), Vector2(210, 80))
		button.pressed.connect(choose_mode.bind(i))
		mode_buttons.append(button)
	mode_buttons[2].disabled = true  # 1v1 comes later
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
	var github := _button("GitHub", Vector2(1090, 640), Vector2(160, 56))
	github.add_theme_font_size_override("font_size", 24)
	github.pressed.connect(OS.shell_open.bind("https://github.com/SaundersCox/dino-hatchery"))
	_build_lobby()
	_build_help()
	_refresh()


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


func _row(y: float, title: String, parts: Array) -> void:
	var name_label := Label.new()
	name_label.text = title
	name_label.position = Vector2(40, y + 10)
	name_label.add_theme_font_size_override("font_size", 22)
	help.add_child(name_label)
	var x := 120.0
	for part in parts:
		var block := Label.new()
		block.text = part[0]
		block.position = Vector2(x, y)
		block.size = Vector2(part[1] - 6, 54)
		block.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		block.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		block.add_theme_font_size_override("font_size", 18)
		block.add_theme_constant_override("line_spacing", -4)
		var fill := StyleBoxFlat.new()
		fill.bg_color = part[2]
		fill.set_corner_radius_all(14)
		block.add_theme_stylebox_override("normal", fill)
		help.add_child(block)
		x += part[1]


func _build_help() -> void:
	help = Panel.new()
	help.position = Vector2(90, 25)
	help.size = Vector2(1100, 670)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.08, 0.18, 0.98)
	back.set_corner_radius_all(32)
	help.add_theme_stylebox_override("panel", back)
	var lines := [
		"Solo: clear each area to scroll on. 3 lives, 100 points per enemy.",
		"Co-op: START makes an invite link; share your 3 lives. 1v1: coming soon.",
		"Reflect a laser to defeat whoever fired it: Shield on frame 1 or 2.",
		"Parry: get hit on your uncovered head while curling up, then jump out.",
		"Tip: it is much easier if you crouch, shield, then jump fast. Your head rises into high shots.",
		"To reach an enemy on a platform, reflect from the same platform.",
		"",
		"FRAMES AFTER PRESSING SHIELD (60 = 1 second)",
		"",
		"",
		"",
		"",
		"",
		"",
	]
	if main.touch:
		lines.append_array([
			"Left pad: run; its bottom crouches or fast falls.",
			"Jump: tap the oval, or slide into it from Shield.",
			"PARRY button: shields and jumps out for you.",
			"Drop through a platform: hold Shield, then slide the pad down.",
		])
	else:
		lines.append_array([
			"A / D run    Space jump    S crouch, fast fall    Left Shift shield",
			"E: parry button, shields and jumps out for you.    Left click: toss an egg.",
			"Drop through a platform: shield first, then tap S.",
			"R restart    Esc menu    1 2 mode    H help    Enter start",
		])
	# What happens to a shot that arrives on each frame after pressing Shield.
	var teal := Color("0097a7")
	var gold := Color("b58900")
	var red := Color("8a4444")
	var grey := Color("555a66")
	_row(286, "Body", [["1-2\nREFLECT", 250, teal], ["3-4\nblocked", 250, red],
			["5-6\nblocked", 250, red], ["7+\nin the egg", 180, red]])
	_row(346, "Head", [["1-2\nREFLECT", 250, teal], ["3-6\nPARRY if you jump out", 500, gold],
			["7+\nin the egg", 180, red]])
	_row(406, "Jump", [["1\nshield", 120, grey], ["2-6\njump out", 630, grey],
			["7+\ntoo late", 180, red]])
	var text := Label.new()
	text.text = "\n".join(lines)
	text.position = Vector2(40, 25)
	text.add_theme_font_size_override("font_size", 23)
	help.add_child(text)
	var close := Button.new()
	close.text = "CLOSE"
	close.position = Vector2(910, 585)
	close.size = Vector2(160, 70)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(toggle_help)
	_round(close)
	help.add_child(close)
	help.visible = false
	add_child(help)


func toggle_help() -> void:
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
	if not main.can_start() or help.visible or lobby.visible:
		return
	if main.mode == main.Mode.COOP:
		_connect()
		main.net.host(main.picks[0])
	else:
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
		"1v1 stages: Low Nest, High Nest, Seesaw.\nComing soon.",
	][main.mode]
	preview.color = main.COLORS[main.picks[0]]
	start_button.disabled = not main.can_start()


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
