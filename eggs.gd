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
	for thrower in main.fighters:
		if thrower.egg_to_throw != Vector2.ZERO:
			eggs.append({"pos": thrower.position + thrower.egg_offset, "vel": thrower.egg_to_throw,
					"owner": thrower, "age": 0, "burst": 0, "done": []})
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
		_hit_dinos(egg)
		if main.coop:
			_hit_enemies(egg)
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
	for dino in main.fighters:
		# No friendly fire in co-op, and your own eggs never hurt you.
		if main.coop or dino == egg.owner or dino in egg.done or not dino.is_hit_by(_box(egg)):
			continue
		var direction := 1 if dino.position.x >= egg.pos.x else -1
		if egg.burst == 0 and egg.vel.x != 0.0:
			direction = 1 if egg.vel.x > 0.0 else -1
		var result: String = dino.receive_hit(direction)
		if result == "miss":
			continue
		egg.done.append(dino)  # one egg only hits each dino once
		if egg.burst > 0:
			continue
		if result == "parry" and dino.guard <= Fighter.REFLECT_FRAMES:
			# Earliest frames: the egg flies back at whoever threw it.
			egg.vel = Vector2(-egg.vel.x, -absf(egg.vel.y))
			egg.owner = dino
			egg.done = []
			egg.age = 0
		else:
			egg.burst = 1


func _hit_enemies(egg: Dictionary) -> void:
	for enemy in main.coop.enemies.duplicate():
		if _box(egg).intersects(Rect2(enemy.pos - Vector2(18, 18), Vector2(36, 36))):
			main.coop.enemies.erase(enemy)
			egg.burst = maxi(egg.burst, 1)


func _draw() -> void:
	for egg in eggs:
		if egg.burst > 0:
			draw_circle(egg.pos, BURST_RADIUS, Color(1.0, 0.85, 0.4, 0.6 * (1.0 - egg.burst / 12.0)))
		else:
			draw_circle(egg.pos, EGG_RADIUS, Color(1.0, 0.98, 0.9))
			draw_circle(egg.pos + Vector2(3, -2), 4.0, egg.owner.color)
