class_name Level
extends Node2D

# The side-scrolling level: one long floor split into screen-wide areas. Each
# area uses one of the stage layouts. Defeat both enemies to move on.
# The only way to defeat one is to reflect its laser back.
const AREA := 1280.0
const POINTS := 100
const LASER_SPEED := 900.0
# The first area only has short hop lasers, high enough to duck under. After it,
# doubles join in: a hop shot, then a standing shot. The gap starts long and
# tightens to about the loop of a grounded Falco blaster in Melee.
const FIRST_GAP := 39
const LATER_GAP := 24
const SQUAT_FRAMES := 5
const AIR_FRAMES := 25
const HOP_SHOT := 7
const HOP_HEIGHT := 36.0
const AIM_FRAMES := 23       # warning before a standing shot
const HOP_CHANCE := 0.4

var main
var lives := 3
var score := 0
var area := 0
var cleared := false
var enemies: Array[Dictionary] = []
var waiting: Array[Dictionary] = []  # seen on the next screen, not yet awake
var go_tween: Tween
var lasers: Array[Dictionary] = []
var camera: Camera2D
var hud: Label


func _ready() -> void:
	main._add_platform(Rect2(-200, main.FLOOR_Y, AREA + 200, 200), false)
	_build_area(0)
	main._add_fighter("p1", main.COLORS[main.picks[0]], Vector2(200, 450), 1)
	enemies = _make_enemies(0)
	camera = Camera2D.new()
	camera.position = Vector2(AREA / 2.0, 360)
	add_child(camera)
	camera.make_current()
	hud = main._add_label(Vector2(40, 20 if main.touch else 650), 30)
	_update_hud()


func _layout(index: int) -> Dictionary:
	return main.STAGES[index % main.STAGES.size()]


# Adds the three platforms of an area. The floor under them is added with it.
func _build_area(index: int) -> void:
	var left := index * AREA
	var layout := _layout(index)
	if index > 0:
		main._add_platform(Rect2(left, main.FLOOR_Y, AREA, 200), false)
	main._add_platform(Rect2(left + 300, main.FLOOR_Y - layout.side, 200, 16), true, layout.swing, 1.0)
	main._add_platform(Rect2(left + 540, main.FLOOR_Y - layout.middle, 200, 16), true)
	main._add_platform(Rect2(left + 780, main.FLOOR_Y - layout.side, 200, 16), true, layout.swing, -1.0)


# One enemy on the floor and one on the right-hand platform. Call right after
# that area is built.
func _make_enemies(index: int) -> Array[Dictionary]:
	var left := index * AREA
	var right_platform: int = main.platforms.size() - 1
	return [_enemy(left + 1150, -1, 90), _enemy(left + 900, right_platform, 150)]


func _enemy(x: float, platform: int, wait: int) -> Dictionary:
	return {"x": x, "platform": platform, "height": 0.0, "dir": -1,
			"state": "wait", "frame": 0, "wait": wait}


func feet_of(enemy: Dictionary) -> float:
	var ground: float = main.FLOOR_Y
	if enemy.platform >= 0:
		ground = main.platforms[enemy.platform].position.y
	return ground - enemy.height


func body_of(enemy: Dictionary) -> Rect2:
	return Rect2(enemy.x - 18, feet_of(enemy) - 72, 36, 72)


func step(delta: float) -> void:
	main._move_platforms(delta)
	var dino: Fighter = main.fighters[0]
	_move_enemies(dino)
	_move_lasers(delta, dino)

	var left := area * AREA
	if enemies.is_empty() and not cleared:
		cleared = true
		_build_area(area + 1)
		waiting = _make_enemies(area + 1)
		_flash_go()
	# The way right only opens once the area is clear.
	var right := left + AREA * (2.0 if cleared else 1.0)
	dino.position.x = clampf(dino.position.x, camera.position.x - AREA / 2.0 + 30.0, right - 30.0)
	var target := left + AREA / 2.0
	if cleared:
		target = clampf(dino.position.x, target, left + AREA * 1.5)
	camera.position.x = move_toward(camera.position.x, target, 700.0 * delta)
	if cleared and camera.position.x >= left + AREA * 1.5 - 1.0:
		area += 1
		cleared = false
		lasers.clear()
		enemies = waiting.duplicate()
		waiting.clear()

	if lives <= 0:
		_game_over()
	_update_hud()
	queue_redraw()


func _move_enemies(dino: Fighter) -> void:
	for enemy in enemies:
		if enemy.get("again", 0) > 0:
			enemy.again -= 1
			if enemy.again == 0:
				_fire(enemy)
		match enemy.state:
			"wait":
				enemy.dir = 1 if dino.position.x > enemy.x else -1
				enemy.wait -= 1
				if enemy.wait <= 0:
					enemy.state = "hop" if area == 0 or randf() < HOP_CHANCE else "aim"
					enemy.frame = 0
			"aim":
				enemy.frame += 1
				if enemy.frame >= AIM_FRAMES:
					_fire(enemy)
					_rest(enemy)
			"hop":
				enemy.frame += 1
				var air: int = enemy.frame - SQUAT_FRAMES
				if air > 0:
					var t := air / float(AIR_FRAMES)
					enemy.height = maxf(4.0 * HOP_HEIGHT * t * (1.0 - t), 0.0)
					if air == HOP_SHOT:
						_fire(enemy)
						if area > 0:
							enemy.again = FIRST_GAP if area == 1 else LATER_GAP
					if air >= AIR_FRAMES:
						enemy.height = 0.0
						_rest(enemy)


# The GO sign fades in and out twice.
func _flash_go() -> void:
	main.banner.text = "GO  >>>"
	main.banner.modulate.a = 0.0
	go_tween = create_tween().set_loops(2)
	go_tween.tween_property(main.banner, "modulate:a", 1.0, 0.2)
	go_tween.tween_interval(0.25)
	go_tween.tween_property(main.banner, "modulate:a", 0.0, 0.35)
	go_tween.finished.connect(func(): main.banner.text = "")


func _rest(enemy: Dictionary) -> void:
	enemy.state = "wait"
	enemy.wait = 100


func _fire(enemy: Dictionary) -> void:
	lasers.append({"pos": Vector2(enemy.x + enemy.dir * 28, feet_of(enemy) - 40),
			"dir": enemy.dir, "friendly": false})


func _laser_box(laser: Dictionary) -> Rect2:
	return Rect2(laser.pos - Vector2(14, 3), Vector2(28, 6))


func _move_lasers(delta: float, dino: Fighter) -> void:
	for laser in lasers.duplicate():
		laser.pos.x += laser.dir * LASER_SPEED * delta
		var box := _laser_box(laser)
		var gone: bool = absf(laser.pos.x - camera.position.x) > 800.0
		if laser.friendly:
			for enemy in enemies.duplicate():
				if not gone and box.intersects(body_of(enemy)):
					enemies.erase(enemy)
					score += POINTS
					gone = true
		elif not gone and dino.is_hit_by(box):
			var result := dino.receive_hit(laser.dir, box, true)
			if result == "reflect":
				laser.dir *= -1  # a power shield sends it back
				laser.friendly = true
			elif result != "miss":
				gone = true
				if result == "hit" or result == "armor":
					lives -= 1
					dino.damage = 0.0  # lives count here, so knockback stays small
					dino.invulnerable = 1.5
		if gone:
			lasers.erase(laser)


func _game_over() -> void:
	main.game_over = true
	if go_tween:
		go_tween.kill()
	main.banner.modulate.a = 1.0
	main.banner.text = "GAME OVER\nScore: %d\n%s" % [score,
			"Tap AGAIN or MENU" if main.touch else "R: play again      Esc: menu"]
	for dino in main.fighters:
		dino.set_physics_process(false)


func _update_hud() -> void:
	hud.text = "Lives: %d      Score: %d" % [maxi(lives, 0), score]


func _draw() -> void:
	for rect in main.platforms:
		draw_rect(rect, Color("8d99ae"))
	for enemy in enemies + waiting:
		_draw_enemy(enemy)
	for laser in lasers:
		draw_rect(_laser_box(laser), Color.CYAN if laser.friendly else Color("ff3b30"))


# A stand-in bad guy: dark body, red visor and a blaster.
func _draw_enemy(enemy: Dictionary) -> void:
	var feet := Vector2(enemy.x, feet_of(enemy))
	var side: float = enemy.dir
	var crouch := 8.0 if enemy.state == "hop" and enemy.frame <= SQUAT_FRAMES else 0.0
	var top := feet + Vector2(0, crouch)
	var body := Color("5b5470")
	for leg in [-10.0, 3.0]:
		draw_rect(Rect2(feet + Vector2(leg, -26 + crouch), Vector2(7, 26 - crouch)), body.darkened(0.3))
	draw_rect(Rect2(top + Vector2(-13, -52), Vector2(26, 28)), body)
	draw_circle(top + Vector2(0, -61), 12.0, body)
	draw_rect(Rect2(top + Vector2(side * 2 - 6, -66), Vector2(12, 5)), Color("ff6b6b"))
	var glow := Color("ff3b30") if (enemy.state == "aim" and enemy.frame > 8) or enemy.get("again", 0) > 0 else Color("2b2b2b")
	draw_line(top + Vector2(side * 6, -42), top + Vector2(side * 30, -40), glow, 6.0)
