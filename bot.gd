class_name Bot
extends Node

# A simple computer opponent for 1 v 1. It presses buttons for its dino the way a
# player would: walks, jumps, gets back to the stage, fetches eggs and throws
# them. It doesn't shield.
const NEAR := 160.0          # backs off when you're closer than this
const FAR := 330.0           # closes in when you're farther than this
const THROW_EVERY := 150     # frames between throws, at least
const AIM_ERROR := 45.0

var main
var who := 1
var wait := 120              # frames until it may throw


func _ready() -> void:
	process_physics_priority = -10  # choose before the dinos move


func _physics_process(_delta: float) -> void:
	if main.game_over:
		return
	var me: Fighter = main.fighters[who]
	var foe: Fighter = main.fighters[1 - who]
	var stage: Rect2 = main.platforms[0]
	var bits := 0
	var goal := foe.position
	var gap := foe.position.x - me.position.x
	var offstage := me.position.x < stage.position.x or me.position.x > stage.end.x \
			or me.position.y > stage.position.y
	if offstage:
		goal = Vector2(stage.get_center().x, stage.position.y - 120.0)
	elif not main.rules.pickups.is_empty() and main.rules.ammo[who] < 2:
		goal = main.rules.spot(main.rules.pickups[0])
	elif absf(gap) < NEAR:
		goal.x = me.position.x - signf(gap) * 100.0
	elif absf(gap) < FAR:
		goal.x = me.position.x
	# Something below: walk off the end of a side platform to get down to it.
	if me.grounded and goal.y > me.position.y + 60.0:
		for i in range(1, main.platforms.size()):
			var top: Rect2 = main.platforms[i]
			if absf(top.position.y - me.position.y - Fighter.FEET) < 10.0:
				var right := goal.x > top.get_center().x
				goal.x = top.end.x + 60.0 if right else top.position.x - 60.0
	if not offstage:  # never walk off the edge
		goal.x = clampf(goal.x, stage.position.x + 50.0, stage.end.x - 50.0)

	if goal.x - me.position.x > 20.0:
		bits |= Fighter.BUTTONS.right
	elif goal.x - me.position.x < -20.0:
		bits |= Fighter.BUTTONS.left

	var higher := goal.y < me.position.y - 60.0 and absf(goal.x - me.position.x) < 200.0
	var held := me.buttons & Fighter.BUTTONS.jump != 0
	if me.grounded or me.squat > 0:
		# Press afresh, then keep holding for a full hop.
		if me.squat > 0 or (higher and not held):
			bits |= Fighter.BUTTONS.jump
	elif me.velocity.y < 0.0 and held:
		bits |= Fighter.BUTTONS.jump
	elif me.velocity.y > 0.0 and me.jumps_left > 0 and (offstage or higher) and not held:
		bits |= Fighter.BUTTONS.jump  # the double jump

	me.last_buttons = me.buttons
	me.buttons = bits

	wait = maxi(wait - 1, 0)
	if wait == 0 and not offstage and main.rules.ammo[who] > 0 \
			and me.position.distance_to(foe.position) < 650.0:
		me.toss_at = foe.position + Vector2(randf_range(-AIM_ERROR, AIM_ERROR), randf_range(-AIM_ERROR, AIM_ERROR))
		wait = THROW_EVERY + randi() % 90
