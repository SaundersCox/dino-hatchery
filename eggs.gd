class_name Eggs
extends Node2D

# Tossed eggs: they fly in an arc and burst on whatever they touch.
const GRAVITY := 1400.0
const LIFE_FRAMES := 55
const BURST_FRAMES := 11
const EGG_RADIUS := 11.0
const BURST_RADIUS := 36.0

var main
var eggs: Array[Dictionary] = []


func _ready() -> void:
	z_index = 1  # in front of the stage and dinos


func step(delta: float) -> void:
	for i in main.fighters.size():
		var thrower: Fighter = main.fighters[i]
		if thrower.egg_to_throw == Vector2.ZERO:
			continue
		if not main.rules or main.rules.ammo_of(i) > 0:
			if main.rules:
				main.rules.spend(i)
			eggs.append({"pos": thrower.position + thrower.egg_offset, "vel": thrower.egg_to_throw,
					"owner": i, "age": 0, "burst": 0, "done": []})
		thrower.egg_to_throw = Vector2.ZERO
	for egg in eggs.duplicate():
		if egg.burst > 0:
			egg.burst += 1
			if egg.burst > BURST_FRAMES:
				eggs.erase(egg)
				continue
		else:
			egg.age += 1
			egg.vel.y += GRAVITY * delta
			egg.pos += egg.vel * delta
			if egg.age >= LIFE_FRAMES or _touches_stage(egg):
				egg.burst = 1
		if main.level:
			_shield_eggs(egg)
			_hit_enemies(egg)
		else:
			_hit_dinos(egg)
	queue_redraw()


func _radius(egg: Dictionary) -> float:
	return BURST_RADIUS if egg.burst > 0 else EGG_RADIUS


func _box(egg: Dictionary) -> Rect2:
	var radius := _radius(egg)
	return Rect2(egg.pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0)


func _touches_stage(egg: Dictionary) -> bool:
	for index in main.platforms.size():
		# Eggs rise up through the thin platforms but break on the way down.
		if egg.vel.y < 0.0 and index in main.one_ways:
			continue
		if main.platforms[index].intersects(_box(egg)):
			return true
	return false


func _hit_dinos(egg: Dictionary) -> void:
	for i in main.fighters.size():
		var dino: Fighter = main.fighters[i]
		if i == egg.owner or i in egg.done or not dino.is_hit_by(_box(egg)):
			continue
		var direction := 1 if dino.position.x >= egg.pos.x else -1
		if egg.burst == 0 and egg.vel.x != 0.0:
			direction = 1 if egg.vel.x > 0.0 else -1
		var result: String = dino.receive_hit(direction, _box(egg), egg.burst == 0)
		if result == "miss":
			continue
		egg.done.append(i)  # one egg only hits each dino once
		if result == "hit" or result == "armor":  # armor stops the knockback, not the loss
			main.rules.hurt(dino)
		if egg.burst > 0:
			continue
		if result == "reflect":
			_send_back(egg, i)
		else:
			egg.burst = 1


# In the level eggs never hurt a dino, but a shield meets them like a laser: it
# can reflect, parry or block them. Your own only once it is well on its way.
func _shield_eggs(egg: Dictionary) -> void:
	if egg.burst > 0:
		return
	for i in main.fighters.size():
		var dino: Fighter = main.fighters[i]
		if dino.guard <= 0 or (i == egg.owner and egg.age <= 12) or not dino.is_hit_by(_box(egg)):
			continue
		var result: String = dino.receive_hit(1 if egg.vel.x >= 0.0 else -1, _box(egg), true)
		if result == "reflect":
			_send_back(egg, i)
			main.level.award(main.level.REFLECT_POINTS, dino)
		elif result != "miss":
			egg.burst = 1
		return


# Flies back up and away from the dino that reflected it, which now owns it.
func _send_back(egg: Dictionary, by: int) -> void:
	var across: float = -egg.vel.x
	if absf(across) < 250.0:
		across = main.fighters[by].facing * 500.0
	egg.vel = Vector2(across, -maxf(absf(egg.vel.y), 250.0))
	egg.owner = by
	egg.done = []
	egg.age = 0


func _hit_enemies(egg: Dictionary) -> void:
	for enemy in main.level.enemies.duplicate():
		if enemy.id in egg.done or not _box(egg).intersects(main.level.body_of(enemy)):
			continue
		egg.done.append(enemy.id)  # the egg and its burst hit once between them
		main.level.hurt(enemy, main.level.EGG_POINTS, main.fighters[egg.owner])
		egg.burst = maxi(egg.burst, 1)


func _draw() -> void:
	for egg in eggs:
		if egg.burst > 0:
			draw_circle(egg.pos, BURST_RADIUS, Color(1.0, 0.85, 0.4, 0.6 * (1.0 - egg.burst / 12.0)))
		else:
			draw_circle(egg.pos, EGG_RADIUS, Color(1.0, 0.98, 0.9))
			draw_circle(egg.pos + Vector2(3, -2), 4.0, main.fighters[egg.owner].color)
