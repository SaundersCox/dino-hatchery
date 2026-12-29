class_name Level
extends Node2D

# The side-scrolling level: one long floor split into screen-wide areas. Each
# area uses one of the stage layouts. Defeat both enemies to move on.
# The only way to defeat one is to reflect its laser back.
const AREA := 1280.0
const POINTS := 100          # for each enemy defeated
const REFLECT_POINTS := 100
const PARRY_POINTS := 200    # for jumping out of a parry
const EGG_POINTS := 50       # for an enemy defeated with an egg
const CLEAR_POINTS := 300    # for clearing an area
const POPUP_FRAMES := 45
const START_EGGS := 2        # plus one for each new area
const BOSS_EVERY := 3        # every third area
const BOSS_HEALTH := 5
const TURN_FRAMES := 30      # enemies face away until you arrive, then turn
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
var ammo := START_EGGS  # eggs left, shared in co-op
var score := 0
var area := 0
var cleared := false
var enemies: Array[Dictionary] = []
var waiting: Array[Dictionary] = []  # seen on the next screen, not yet awake
var go_tween: Tween
var frame := 0
var seed := 0        # decides what the enemies do; shared by both players online
var built := -1      # the last area whose platforms exist
var go_shown := -1   # the area whose GO sign has been shown
var popups: Array[Dictionary] = []  # points that ride above a dino, so a jump cannot cover them
var lasers: Array[Dictionary] = []
var camera: Camera2D
var heart_tally: Tally
var egg_counter: Tally
var score_counter: Counter


func _ready() -> void:
	main._add_platform(Rect2(-200, main.FLOOR_Y, AREA + 200, 200), false)
	_build_area(0)
	if main.mode == main.Mode.COOP:
		main._add_fighter("p1", main.COLORS[main.picks[0]], Vector2(200, 450), 1)
		main._add_fighter("p2", main.COLORS[main.picks[1]], Vector2(320, 450), 1)
	else:
		main._add_fighter("p1", main.COLORS[main.picks[0]], Vector2(200, 450), 1)
		seed = randi()
	enemies = _make_enemies(0)
	camera = Camera2D.new()
	camera.position = Vector2(AREA / 2.0, 360)
	add_child(camera)
	camera.make_current()
	var y := 20 if main.touch else 650
	heart_tally = main._add_tally(Vector2(40, y), true)
	egg_counter = main._add_tally(Vector2(270, y), false)
	score_counter = main._add_counter(Vector2(430, y), 30, "Score", 1, true)
	_update_hud()


func _layout(index: int) -> Dictionary:
	return main.STAGES[index % main.STAGES.size()]


# Adds the three platforms of an area. The floor under them is added with it.
func _build_area(index: int) -> void:
	if index <= built:
		return  # already there, from before a rewind
	built = index
	# Rewinding can't replay a moving platform's push, so they hold still online.
	var swing: float = 0.0 if main.mode == main.Mode.COOP else _layout(index).swing
	var left := index * AREA
	var layout := _layout(index)
	if index > 0:
		main._add_platform(Rect2(left, main.FLOOR_Y, AREA, 200), false)
	main._add_platform(Rect2(left + 300, main.FLOOR_Y - layout.side, 200, 16), true, swing, 1.0)
	main._add_platform(Rect2(left + 540, main.FLOOR_Y - layout.middle, 200, 16), true)
	main._add_platform(Rect2(left + 780, main.FLOOR_Y - layout.side, 200, 16), true, swing, -1.0)


# One enemy on the floor and one on the right-hand platform. Platforms are added
# four per area (the first area's floor, then three, then floor and three), so the
# right-hand one has a fixed place in the list. Boss areas have just the boss.
func _make_enemies(index: int) -> Array[Dictionary]:
	var left := index * AREA
	if is_boss_area(index):
		var boss := _enemy(left + 1100, -1, 60, 10 * index)
		boss.boss = true
		boss.health = BOSS_HEALTH
		return [boss]
	return [_enemy(left + 1150, -1, 60, 10 * index), _enemy(left + 900, 3 + 4 * index, 120, 10 * index + 1)]


func is_boss_area(index: int) -> bool:
	return index % BOSS_EVERY == BOSS_EVERY - 1


# Starts facing away from the way you come in.
func _enemy(x: float, platform: int, wait: int, id := 0) -> Dictionary:
	return {"x": x, "platform": platform, "height": 0.0, "dir": 1, "turn_to": 1,
			"state": "turn", "frame": 0, "wait": wait, "id": id, "health": 1, "boss": false}


func feet_of(enemy: Dictionary) -> float:
	var ground: float = main.FLOOR_Y
	if enemy.platform >= 0:
		ground = main.platforms[enemy.platform].position.y
	return ground - enemy.height


func body_of(enemy: Dictionary) -> Rect2:
	return Rect2(enemy.x - 18, feet_of(enemy) - 72, 36, 72)


func ammo_of(_who: int) -> int:
	return ammo


func spend(_who: int) -> void:
	ammo -= 1


func step(delta: float) -> void:
	advance(delta)
	present()


# One frame of the game. Only changes state that save_state covers.
func advance(delta: float) -> void:
	frame += 1
	main._move_platforms(delta)
	for dino in main.fighters:
		if dino.parry_done:
			dino.parry_done = false
			award(PARRY_POINTS, dino)
		if dino.upgrade_done:
			dino.upgrade_done = false
			_upgrade(dino)
	popups.assign(popups.filter(func(popup): return frame - popup.born < POPUP_FRAMES))
	_move_enemies()
	_move_lasers(delta)
	main.eggs.step(delta)

	var left := area * AREA
	if enemies.is_empty() and not cleared:
		cleared = true
		ammo += 1  # the reward for the round, announced with the GO sign
		score += CLEAR_POINTS
		_build_area(area + 1)
		waiting = _make_enemies(area + 1)
	# The way right only opens once the area is clear.
	var right := left + AREA * (2.0 if cleared else 1.0)
	var lead := -INF
	for dino in main.fighters:
		dino.position.x = clampf(dino.position.x, camera.position.x - AREA / 2.0 + 30.0, right - 30.0)
		lead = maxf(lead, dino.position.x)
	var target := left + AREA / 2.0
	if cleared:
		target = clampf(lead, target, left + AREA * 1.5)
	camera.position.x = move_toward(camera.position.x, target, 700.0 * delta)
	if cleared and camera.position.x >= left + AREA * 1.5 - 1.0:
		area += 1
		cleared = false
		lasers.clear()
		main.eggs.eggs.clear()
		main.clock = 0.0  # moving platforms start out level
		enemies = waiting.duplicate()
		waiting.clear()
	if lives <= 0:
		main.game_over = true


# Updates the signs and score to match the state.
func present() -> void:
	if main.game_over:
		_show_game_over()
	else:
		if main.banner.text.begins_with("GAME OVER"):
			main.banner.text = ""
		if cleared and go_shown != area:
			go_shown = area
			_flash_go()
	_update_hud()
	queue_redraw()


func restart() -> void:
	lives = 3
	ammo = START_EGGS
	main.eggs.eggs.clear()
	main.clock = 0.0
	score = 0
	area = 0
	cleared = false
	go_shown = -1
	lasers.clear()
	popups.clear()
	waiting.clear()
	enemies = _make_enemies(0)
	camera.position.x = AREA / 2.0
	main.game_over = false
	for i in main.fighters.size():
		var dino: Fighter = main.fighters[i]
		dino.respawn()
		dino.position = Vector2(200 + 120 * i, 450)


func save_state() -> Dictionary:
	return {"frame": frame, "lives": lives, "ammo": ammo, "eggs": main.eggs.eggs.duplicate(true), "score": score, "area": area, "cleared": cleared,
			"enemies": enemies.duplicate(true), "waiting": waiting.duplicate(true),
			"lasers": lasers.duplicate(true), "popups": popups.duplicate(true),
			"camera": camera.position.x, "over": main.game_over}


func load_state(state: Dictionary) -> void:
	_build_area(state.area + (1 if state.cleared else 0))
	frame = state.frame
	lives = state.lives
	ammo = state.ammo
	main.eggs.eggs.assign(state.eggs.duplicate(true))
	main.eggs.queue_redraw()
	score = state.score
	area = state.area
	cleared = state.cleared
	enemies.assign(state.enemies.duplicate(true))
	waiting.assign(state.waiting.duplicate(true))
	lasers.assign(state.lasers.duplicate(true))
	popups.assign(state.popups.duplicate(true))
	camera.position.x = state.camera
	main.game_over = state.over


# The same "random" choice on both players' machines.
func _chance(enemy: Dictionary) -> float:
	return (hash([seed, frame, int(enemy.x)]) % 1000) / 1000.0


# The dino closest to this enemy.
func _nearest(x: float) -> Fighter:
	var best: Fighter = main.fighters[0]
	for dino in main.fighters:
		if absf(dino.position.x - x) < absf(best.position.x - x):
			best = dino
	return best


func _move_enemies() -> void:
	for enemy in enemies:
		if enemy.get("again", 0) > 0:
			enemy.again -= 1
			if enemy.again == 0:
				_fire(enemy)
		match enemy.state:
			"turn":
				if enemy.frame == 0:
					enemy.turn_to = 1 if _nearest(enemy.x).position.x > enemy.x else -1
				enemy.frame += 1
				if enemy.frame >= TURN_FRAMES:
					enemy.dir = enemy.turn_to
					enemy.state = "wait"
			"wait":
				enemy.dir = 1 if _nearest(enemy.x).position.x > enemy.x else -1
				enemy.wait -= 1
				if enemy.wait <= 0:
					enemy.state = "hop" if area == 0 or _chance(enemy) < HOP_CHANCE else "aim"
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
	var extra := "      +1 LIFE" if is_boss_area(area) else ""
	main.banner.text = "+%d      +1 EGG%s\nGO  >>>" % [CLEAR_POINTS, extra]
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


func _move_lasers(delta: float) -> void:
	for laser in lasers.duplicate():
		laser.pos.x += laser.dir * LASER_SPEED * delta
		var box := _laser_box(laser)
		var gone: bool = absf(laser.pos.x - camera.position.x) > 800.0
		if laser.friendly:
			for enemy in enemies.duplicate():
				if not gone and box.intersects(body_of(enemy)):
					hurt(enemy, POINTS)
					gone = true
		else:
			for dino in main.fighters:
				if gone or laser.friendly or not dino.is_hit_by(box):
					continue
				var result: String = dino.receive_hit(laser.dir, box, true)
				if result == "reflect":
					laser.dir *= -1  # a power shield sends it back
					laser.friendly = true
					award(REFLECT_POINTS, dino)
				elif result != "miss":
					gone = true
					if result == "hit" or result == "armor":
						lives -= 1
						dino.damage = 0.0  # lives count here, so knockback stays small
						dino.invulnerable = 1.5
		if gone:
			lasers.erase(laser)


# A reflected laser or an egg lands on an enemy. Points come when it falls.
func hurt(enemy: Dictionary, points: int, thrower: Fighter = null) -> void:
	enemy.health -= 1
	if enemy.health > 0:
		return
	enemies.erase(enemy)
	score += points
	if enemy.boss:
		lives += 1
	if thrower:
		_pop(points, thrower)


func award(points: int, dino: Fighter) -> void:
	score += points
	_pop(points, dino)


# Jumping out turns a reflect's 100 into a parry's 200.
func _upgrade(dino: Fighter) -> void:
	score += PARRY_POINTS - REFLECT_POINTS
	var who: int = main.fighters.find(dino)
	popups.assign(popups.filter(func(popup): return popup.who != who or popup.points != REFLECT_POINTS))
	_pop(PARRY_POINTS, dino)


func _pop(points: int, dino: Fighter) -> void:
	popups.append({"points": points, "born": frame, "who": main.fighters.find(dino)})


func _show_game_over() -> void:
	if go_tween:
		go_tween.kill()
	main.banner.modulate.a = 1.0
	var again: String = "Tap AGAIN or MENU" if main.touch else "R: play again      Esc: menu"
	main.banner.text = "GAME OVER\nScore: %d\n%s" % [score, again]
	if main.mode == main.Mode.SOLO:
		for dino in main.fighters:
			dino.set_physics_process(false)


func _update_hud() -> void:
	heart_tally.show_value(maxi(lives, 0))
	egg_counter.show_value(ammo)
	score_counter.show_value(score)


func _draw() -> void:
	for popup in popups:
		var age: float = (frame - popup.born) / float(POPUP_FRAMES)
		var color := Color.GOLD if popup.points == PARRY_POINTS else Color.CYAN
		color.a = 1.0 - age * age
		draw_string(ThemeDB.fallback_font, main.fighters[popup.who].position + Vector2(-28, -90.0 - 30.0 * age), "+%d" % popup.points,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 30, color)
	for rect in main.platforms:
		draw_rect(rect, Color("8d99ae"))
	for enemy in enemies + waiting:
		_draw_enemy(enemy)
	for enemy in enemies:
		if enemy.boss:
			var at := Vector2(camera.position.x - AREA / 2.0, 170)
			draw_string(ThemeDB.fallback_font, at, "HP %d / %d" % [enemy.health, BOSS_HEALTH],
					HORIZONTAL_ALIGNMENT_CENTER, AREA, 32, Color("d2a8ff"))
	for laser in lasers:
		draw_rect(_laser_box(laser), Color.CYAN if laser.friendly else Color("ff3b30"))


# A stand-in bad guy: dark body, red visor and a blaster. The boss, not designed
# yet, is the same in purple.
func _draw_enemy(enemy: Dictionary) -> void:
	var feet := Vector2(enemy.x, feet_of(enemy))
	var side: float = enemy.dir
	var width := 1.0
	if enemy.state == "turn" and enemy.turn_to != enemy.dir and enemy.frame > 0:
		# Narrows to edge-on, then widens facing the other way, with a little hop.
		var t: float = enemy.frame / float(TURN_FRAMES)
		var swing := cos(PI * t)
		side = enemy.dir if swing > 0.0 else enemy.turn_to
		width = maxf(absf(swing), 0.2)
		feet.y -= sin(PI * t) * 10.0
	draw_set_transform(feet, 0.0, Vector2(width, 1.0))
	feet = Vector2.ZERO
	var crouch := 8.0 if enemy.state == "hop" and enemy.frame <= SQUAT_FRAMES else 0.0
	var top := feet + Vector2(0, crouch)
	var body := Color("8e44ad") if enemy.boss else Color("5b5470")
	for leg in [-10.0, 3.0]:
		draw_rect(Rect2(feet + Vector2(leg, -26 + crouch), Vector2(7, 26 - crouch)), body.darkened(0.3))
	draw_rect(Rect2(top + Vector2(-13, -52), Vector2(26, 28)), body)
	draw_circle(top + Vector2(0, -61), 12.0, body)
	draw_rect(Rect2(top + Vector2(side * 2 - 6, -66), Vector2(12, 5)), Color("ff6b6b"))
	var glow := Color("ff3b30") if (enemy.state == "aim" and enemy.frame > 8) or enemy.get("again", 0) > 0 else Color("2b2b2b")
	draw_line(top + Vector2(side * 6, -42), top + Vector2(side * 30, -40), glow, 6.0)
	draw_set_transform(Vector2.ZERO)
