class_name Versus
extends Node2D

# 1 v 1 on one stage: knock the other dino off three times. Eggs to toss appear
# on the stage now and then; touch one to pick it up.
const START_EGGS := 2
const MAX_EGGS := 3
const SPAWN_FRAMES := 360   # a new egg every 6 seconds...
const MAX_ON_STAGE := 2     # ...unless this many are already waiting
const PICKUP := 14.0        # half the size of a waiting egg
const NOTE_FRAMES := 45

var main
var frame := 0
var seed := 0               # where eggs appear; the same for both players
var ammo := [START_EGGS, START_EGGS]
var pickups: Array[Dictionary] = []  # {platform, offset}
var notes: Array[Dictionary] = []    # "+1 egg" above whoever picked one up


func ammo_of(who: int) -> int:
	return ammo[who]


func spend(who: int) -> void:
	ammo[who] -= 1


func step(delta: float) -> void:
	advance(delta)
	present()


func advance(delta: float) -> void:
	frame += 1
	main._move_platforms(delta)
	main.eggs.step(delta)
	if frame % SPAWN_FRAMES == 0 and pickups.size() < MAX_ON_STAGE:
		var roll := hash([seed, frame])
		var index: int = roll % main.platforms.size()
		var room: float = main.platforms[index].size.x / 2.0 - 40.0
		pickups.append({"platform": index, "offset": (float((roll >> 8) % 201) / 100.0 - 1.0) * room})
	for pickup in pickups.duplicate():
		var box := Rect2(spot(pickup) - Vector2(PICKUP, PICKUP), Vector2(PICKUP, PICKUP) * 2.0)
		for i in main.fighters.size():
			if ammo[i] < MAX_EGGS and main.fighters[i].is_hit_by(box):
				ammo[i] += 1
				pickups.erase(pickup)
				notes.append({"who": i, "born": frame})
				break
	notes.assign(notes.filter(func(note): return frame - note.born < NOTE_FRAMES))
	var fallen: Array = main.fighters.filter(func(dino): return not main.BLAST_ZONE.has_point(dino.position))
	for dino in fallen:
		dino.stocks -= 1
		if dino.stocks > 0:
			dino.respawn()
		else:
			main.game_over = true


func spot(pickup: Dictionary) -> Vector2:
	var rect: Rect2 = main.platforms[pickup.platform]
	return Vector2(rect.get_center().x + pickup.offset, rect.position.y - PICKUP)


func present() -> void:
	for i in 2:
		var dino: Fighter = main.fighters[i]
		var title: String = "CPU" if i == 1 and main.cpu else "P%d" % (i + 1)
		main.hud[i].text = "%s  %d%%" % [title, dino.damage]
		main.heart_tallies[i].show_value(maxi(dino.stocks, 0))
		main.egg_counters[i].show_value(ammo[i])
		main.hud[i].modulate = dino.color
	if main.game_over:
		var first: int = main.fighters[0].stocks
		var second: int = main.fighters[1].stocks
		var text := "Draw!"
		if first > second:
			text = "Player 1 wins!"
		elif second > first:
			text = "Player 2 wins!"
		if main.cpu and first != second:
			text = "You win!" if first > second else "The computer wins!"
		main.banner.text = text + ("\nTap AGAIN or MENU" if main.touch else "\nR: rematch      Esc: menu")
	elif main.banner.text.contains("wins") or main.banner.text.begins_with("Draw"):
		main.banner.text = ""
	queue_redraw()


func restart() -> void:
	ammo = [START_EGGS, START_EGGS]
	pickups.clear()
	notes.clear()
	main.eggs.eggs.clear()
	main.game_over = false
	for dino in main.fighters:
		dino.stocks = 3
		dino.respawn()


func save_state() -> Dictionary:
	return {"frame": frame, "ammo": ammo.duplicate(), "pickups": pickups.duplicate(true),
			"notes": notes.duplicate(true), "eggs": main.eggs.eggs.duplicate(true), "over": main.game_over}


func load_state(state: Dictionary) -> void:
	frame = state.frame
	ammo = state.ammo.duplicate()
	pickups.assign(state.pickups.duplicate(true))
	notes.assign(state.notes.duplicate(true))
	main.eggs.eggs.assign(state.eggs.duplicate(true))
	main.eggs.queue_redraw()
	main.game_over = state.over


func _draw() -> void:
	for pickup in pickups:
		var at := spot(pickup)
		draw_circle(at, PICKUP + 3.0 + sin(frame * 0.12) * 2.0, Color(1.0, 0.9, 0.5, 0.25))
		draw_set_transform(at, 0.0, Vector2(0.82, 1.0))
		draw_circle(Vector2.ZERO, PICKUP, Color(1.0, 0.98, 0.9))
		draw_circle(Vector2(-3, -3), 4.0, Color("7bc96f"))
		draw_circle(Vector2(4, 5), 3.0, Color("7bc96f"))
		draw_set_transform(Vector2.ZERO)
	for note in notes:
		var age: float = (frame - note.born) / float(NOTE_FRAMES)
		draw_string(ThemeDB.fallback_font, main.fighters[note.who].position + Vector2(-32, -90.0 - 30.0 * age),
				"+1 egg", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.95, 0.7, 1.0 - age * age))
