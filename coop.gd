class_name Coop
extends Node2D

# Side-scrolling co-op level. main.gd owns the dinos' controls and the menu.
const GROUND_Y := 540.0
const GOAL_X := 4300.0
const GROUND := [[-200, 1100], [1250, 2200], [2360, 3200], [3380, 4600]]  # gaps between
const LEDGES := [Vector2(600, 420), Vector2(1700, 430), Vector2(1950, 320), Vector2(3000, 420), Vector2(3600, 410)]
const WALKERS := [850, 1600, 2050, 2700, 3050, 3900]
const SPITTERS := [1400, 2150, 3150, 4100]
const SEED_SPEED := 330.0

var main
var lives := 5
var hearts := [3, 3]
var checkpoint := 200.0
var enemies: Array[Dictionary] = []
var seeds: Array[Dictionary] = []
var camera: Camera2D
var hud: Label


func _ready() -> void:
	for piece in GROUND:
		main._add_platform(Rect2(piece[0], GROUND_Y, piece[1] - piece[0], 200), false)
	for ledge in LEDGES:
		main._add_platform(Rect2(ledge, Vector2(200, 16)), true)
	for i in 2:
		main._add_fighter("p%d" % (i + 1), main.COLORS[main.picks[i]], Vector2(200 + i * 90, 450), 1)
	for x in WALKERS:
		enemies.append({"pos": Vector2(x, GROUND_Y - 20), "home": float(x), "dir": -1, "spits": false, "wait": 0.0})
	for x in SPITTERS:
		enemies.append({"pos": Vector2(x, GROUND_Y - 20), "home": float(x), "dir": -1, "spits": true, "wait": 1.5})
	camera = Camera2D.new()
	camera.position = Vector2(640, 360)
	add_child(camera)
	camera.make_current()
	hud = main._add_label(Vector2(40, 20 if main.touch else 650), 30)
	_update_hud()


func step(delta: float) -> void:
	var dinos: Array = main.fighters
	_move_enemies(delta, dinos)
	_move_seeds(delta, dinos)
	_attacks(dinos)

	for i in 2:
		var dino: Fighter = dinos[i]
		if dino.position.y > 850 or hearts[i] <= 0:
			_revive(i)
		# Neither player can leave the screen.
		var limit_left := camera.position.x - 610.0
		var limit_right := camera.position.x + 610.0
		dino.position.x = clampf(dino.position.x, limit_left, limit_right)

	var middle: float = (dinos[0].position.x + dinos[1].position.x) / 2.0
	camera.position.x = clampf(lerpf(camera.position.x, middle, 0.12), 640.0, GOAL_X - 340.0)
	if middle > 2400.0:
		checkpoint = 2450.0

	if lives < 0:
		_finish("Out of lives!")
	elif dinos[0].position.x > GOAL_X and dinos[1].position.x > GOAL_X:
		_finish("You both made it to the nest!")
	_update_hud()
	queue_redraw()


func _revive(i: int) -> void:
	lives -= 1
	hearts[i] = 3
	var dino: Fighter = main.fighters[i]
	dino.respawn()
	dino.position = Vector2(maxf(checkpoint, camera.position.x - 400.0), 150)
	# Never drop a dino over a gap.
	for n in GROUND.size() - 1:
		if dino.position.x > GROUND[n][1] - 30 and dino.position.x < GROUND[n + 1][0] + 30:
			dino.position.x = GROUND[n][1] - 60


func _move_enemies(delta: float, dinos: Array) -> void:
	for enemy in enemies:
		if absf(enemy.pos.x - camera.position.x) > 700.0:
			continue  # asleep until on screen
		if enemy.spits:
			var target: Fighter = dinos[0]
			if dinos[1].position.distance_to(enemy.pos) < target.position.distance_to(enemy.pos):
				target = dinos[1]
			enemy.dir = 1 if target.position.x > enemy.pos.x else -1
			enemy.wait -= delta
			if enemy.wait <= 0.0:
				enemy.wait = 2.2
				# Head height: a crouching dino ducks under it.
				seeds.append({"pos": enemy.pos + Vector2(enemy.dir * 26, -42), "dir": enemy.dir, "friendly": false})
		else:
			enemy.pos.x += enemy.dir * 90.0 * delta
			if absf(enemy.pos.x - enemy.home) > 120.0:
				enemy.dir = 1 if enemy.home > enemy.pos.x else -1
		for i in 2:
			if dinos[i].is_hit_by(Rect2(enemy.pos - Vector2(18, 18), Vector2(36, 36))):
				_hurt(i, 1 if dinos[i].position.x > enemy.pos.x else -1)


func _move_seeds(delta: float, dinos: Array) -> void:
	for seed_shot in seeds.duplicate():
		seed_shot.pos.x += seed_shot.dir * SEED_SPEED * delta
		var box := Rect2(seed_shot.pos - Vector2(8, 8), Vector2(16, 16))
		var gone: bool = absf(seed_shot.pos.x - camera.position.x) > 800.0
		if seed_shot.friendly:
			for enemy in enemies.duplicate():
				if box.intersects(Rect2(enemy.pos - Vector2(20, 20), Vector2(40, 40))):
					enemies.erase(enemy)
					gone = true
		else:
			for i in 2:
				if gone or not dinos[i].is_hit_by(box):
					continue
				var result := _hurt(i, seed_shot.dir, true)
				if result == "parry":
					seed_shot.dir *= -1
					seed_shot.friendly = true
				elif result != "miss":
					gone = true
		if gone:
			seeds.erase(seed_shot)


func _hurt(i: int, direction: int, projectile := false) -> String:
	var dino: Fighter = main.fighters[i]
	var result := dino.receive_hit(direction, projectile)
	if result == "hit" or result == "armor":  # armor still costs a heart
		hearts[i] -= 1
		dino.damage = 0.0  # co-op uses hearts, so knockback stays small
		dino.invulnerable = 1.0
	return result


func _attacks(dinos: Array) -> void:
	for dino in dinos:
		if not dino.attack_active():
			continue
		for enemy in enemies.duplicate():
			if dino.hitbox().intersects(Rect2(enemy.pos - Vector2(18, 18), Vector2(36, 36))):
				enemies.erase(enemy)


func _finish(text: String) -> void:
	main.game_over = true
	main.banner.text = text + "\nR / Start: play again      Esc / Back: menu"
	for dino in main.fighters:
		dino.set_physics_process(false)


func _update_hud() -> void:
	hud.text = "P1 hearts: %d      P2 hearts: %d      Shared lives: %d" % [hearts[0], hearts[1], maxi(lives, 0)]


func _draw() -> void:
	for piece in GROUND:
		draw_rect(Rect2(piece[0], GROUND_Y, piece[1] - piece[0], 200), Color("8d99ae"))
	for ledge in LEDGES:
		draw_rect(Rect2(ledge, Vector2(200, 16)), Color("8d99ae"))
	for enemy in enemies:
		var color := Color("9b59b6") if enemy.spits else Color("c0392b")
		if enemy.spits:  # a stalk up to its spout
			draw_line(enemy.pos, enemy.pos + Vector2(enemy.dir * 14, -42), color, 12.0)
		draw_circle(enemy.pos, 20.0, color)
		draw_circle(enemy.pos + Vector2(enemy.dir * 9, -5), 4.0, Color.BLACK)
	for seed_shot in seeds:
		draw_circle(seed_shot.pos, 8.0, Color.WHITE if seed_shot.friendly else Color("d35400"))
	# The goal nest.
	draw_circle(Vector2(GOAL_X + 80, GROUND_Y - 10), 50.0, Color("8b5a2b"))
	draw_circle(Vector2(GOAL_X + 80, GROUND_Y - 45), 24.0, Color.WHITE)
