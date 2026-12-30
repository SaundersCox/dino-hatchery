class_name Fighter
extends CharacterBody2D

const SPEED := 380.0
const ACCEL := 3200.0
const AIR_ACCEL := 2000.0
const GRAVITY := 1900.0
const MAX_FALL := 900.0
const JUMP_SPEED := 720.0
const COYOTE_TIME := 0.08
const JUMP_BUFFER := 0.10
# Egg toss, timed like Melee's: thrown on frame 18 of 54.
const THROW_TIME := 18.0 / 60.0
const ATTACK_TOTAL := 54.0 / 60.0
const MAX_CHARGE := 0.6            # longest you can hold the egg past frame 18
const MAX_THROW_SPEED := 1500.0  # aim farther than this and the egg falls short
const SHORT_THROW := Vector2(260, -60)
const LONG_THROW := Vector2(560, -620)
# Melee Yoshi timing in frames (60 per second), from theyoshiguide.com.
const GUARD_ON_FRAMES := 6     # curling up: invincible, and you can jump out
const REFLECT_FRAMES := 2      # projectiles are sent back on frames 1-2
const SHIELD_FULL_FRAME := 7   # first frame inside the egg
const DROP_FRAMES := 16        # GuardOff: stuck while the egg opens
const JUMP_SQUAT_FRAMES := 5
const SQUAT_FRAMES := 7        # going down into a crouch
const STAND_FRAMES := 8        # getting back up
const SHORT_HOP := 0.72        # Melee's 1.8 short hop / 2.5 full hop speeds
# Yoshi's double jump is a set 70-frame path with knockback armor.
const DJ_FRAMES := 70
const DJ_RISE_FRAME := 9   # holds, then dips slightly, before this
const DJ_PEAK_FRAME := 54
const DJ_SPEED := 420.0    # upward speed as the rise starts
const DJ_DIP_SPEED := 60.0
const KNOCKBACK := 400.0
const HITSTUN := 0.14
const ARMOR := 600.0       # knockback absorbed, in this game's units
# Air dodge (Shield in the air). Landing from one is a waveland or wavedash.
const DODGE_SPEED := 900.0
const DODGE_DECAY := 0.9      # per frame
const DODGE_FRAMES := 30      # then gravity returns and you are helpless
const DODGE_SAFE := [4, 29]   # intangible on these frames
const DODGE_LAND_LAG := 10
const DODGE_BUFFER := 0.08    # so Shield pressed late in jumpsquat still works
const SLIDE_FRICTION := 2200.0
const SHIELD_MAX := 60.0
const SHIELD_DRAIN := 0.28
const SHIELD_REGEN := 0.07
const FEET := 37.0        # from the dino's center down
const STRIDE_STEP := TAU * 2.2 / 60.0  # a walking leg swings 2.2 times a second
const STRIDE_REACH := 7.0
const WAVELAND_WINDOW := 2  # frames after your feet rise past a platform
const PARRY_ATTACK_FRAMES := 60  # how long after a parry you may attack
const FAST_FALL := 1350.0
# From frame 3 the shield covers the body but not the head. Its size is measured
# from the guide's picture of Yoshi's shield.
const BUBBLE_AT := Vector2(-8, 2)  # behind the middle; x mirrors with facing
const BUBBLE_RADIUS := 28.5
const BODY_SIZE := Vector2(34, 70)  # for standing on platforms, not for hits

# The dino, facing right: [center, radii, rotation]. These ovals are both the
# drawing and the hurtbox.
# Hurtbox shapes, standing and crouched, measured from The Yoshi Guide's pictures
# of Yoshi's hurtboxes. Same order in both: the head ovals come last.
const FIRST_HEAD_OVAL := 6
const OVALS := [
	[Vector2(-6, 22), Vector2(10, 13), 0.0],   # back leg
	[Vector2(-24, -4), Vector2(7, 7), 0.0],    # tail tip
	[Vector2(-14, 2), Vector2(11, 9), 0.35],   # tail base
	[Vector2(-4, 6), Vector2(19, 15), 0.0],    # torso
	[Vector2(10, -1), Vector2(10, 14), 0.2],   # chest and neck
	[Vector2(4, 23), Vector2(11, 14), 0.0],    # front leg
	[Vector2(20, -30), Vector2(14, 15), 0.0],  # head: eyes (vertical)
	[Vector2(34, -20), Vector2(15, 12), 0.0],  # head: snout (horizontal)
]
const CROUCH_OVALS := [
	[Vector2(-9, 27), Vector2(11, 9), 0.0],
	[Vector2(-31, 5), Vector2(7, 7), 0.0],
	[Vector2(-21, 12), Vector2(12, 9), 0.35],
	[Vector2(-9, 17), Vector2(22, 15), 0.0],
	[Vector2(6, 16), Vector2(11, 13), 0.2],
	[Vector2(1, 28), Vector2(13, 9), 0.0],
	[Vector2(16, 8), Vector2(14, 15), 0.0],
	[Vector2(31, 18), Vector2(14, 12), 0.0],
]

# Buttons as bits, for online play where both players' inputs are replayed.
const BUTTONS := {"left": 1, "right": 2, "jump": 4, "crouch": 8, "shield": 16, "parry": 32, "attack": 64}
const AGAIN_BIT := 128
# Everything that changes as the game runs, for rewinding.
const STATE := ["position", "velocity", "facing", "jumps_left", "coyote", "buffer", "attack_time",
		"egg_to_throw", "egg_offset", "auto_jump", "parried", "reflected", "attack_window", "fast_falling",
		"charge", "hitstun", "invulnerable", "guard", "drop", "dodge", "dodge_velocity",
		"dodge_buffer", "helpless", "land_lag", "sliding", "recent_y", "waveland_open",
		"parry_flash", "dj", "squat", "crouch", "shield_health", "buttons", "last_buttons", "aim_at", "grounded", "stocks", "stride", "dazed"]

var parry_done := false  # a parry just completed; the level scores it and clears this
var upgrade_done := false  # the same, for jumping out after a reflect
var reflected := false  # reflected during this shield
var dazed := false  # the shield broke; dizzy until the stun ends
var stride := 0.0  # where the feet are in their swing; 0 is at rest
var grounded := false  # standing on something after the last move; ours, so it can be rewound
var toss_at := Vector2.INF  # a spot clicked or tapped this frame, to toss an egg at
var online := false  # reads "buttons" instead of the keyboard
var buttons := 0
var tag := ""  # the player's name, shown overhead in co-op and 1 v 1
var last_buttons := 0
var prefix := "p1"
var color := Color.WHITE
var spawn := Vector2.ZERO
var stocks := 3
var facing := 1
var jumps_left := 1
var coyote := 0.0
var buffer := 0.0
var attack_time := -1.0  # below 0 means not attacking
var egg_to_throw := Vector2.ZERO  # velocity of an egg leaving this frame
var egg_offset := Vector2.ZERO
var can_toss := true
var auto_jump := false  # the Parry button jumps out by itself
var parried := false  # hit while curling up; jumping out completes the parry
var attack_window := 0             # frames left to attack after a parry
var fast_falling := false
var dropping_from: Array = []  # platforms being fallen through: [body, rect index]
var charge := 0.0                 # seconds the throw has been held
var aim_at := Vector2.INF         # set for a computer-thrown egg
var hitstun := 0.0
var invulnerable := 0.0
var guard := 0   # frames since the shield started, 0 = not shielding
var drop := 0    # frames left while the egg opens
var dodge := 0       # frame of the air dodge, 0 = not dodging
var dodge_velocity := Vector2.ZERO
var dodge_buffer := 0.0
var helpless := false  # after an air dodge, until you land
var land_lag := 0
var sliding := false
var recent_y := [0.0, 0.0, 0.0]  # height now, 1 and 2 frames ago
var waveland_open := false  # pressing Shield with a direction wavelands now
var parry_flash := 0      # frames left to show "PARRY!"
var dj := 0     # frame of the double jump, 0 = not in one
var squat := 0   # frames into the jumpsquat, 0 = not jumping
var crouch := 0.0  # how far ducked, 0 to 1
var shield_health := SHIELD_MAX


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = BODY_SIZE
	shape.shape = rect
	shape.position.y = 2.0  # bottom lines up with the feet
	add_child(shape)
	collision_layer = 2  # fighters pass through each other
	collision_mask = 1


func held(button: String) -> bool:
	if online:
		return buttons & BUTTONS[button] != 0
	return Input.is_action_pressed(prefix + "_" + button)


func tapped(button: String) -> bool:
	if online:
		return buttons & ~last_buttons & BUTTONS[button] != 0
	return Input.is_action_just_pressed(prefix + "_" + button)


func axis(negative: String, positive: String) -> float:
	if online:
		return float(held(positive)) - float(held(negative))
	return Input.get_axis(prefix + "_" + negative, prefix + "_" + positive)


func save_state() -> Dictionary:
	var state := {}
	for key in STATE:
		var value = get(key)
		state[key] = value.duplicate() if value is Array else value
	state.dropping = dropping_from.map(func(entry): return entry[1])
	return state


func load_state(state: Dictionary) -> void:
	_end_drop()
	var world = get_parent()
	for index in state.dropping:
		add_collision_exception_with(world.bodies[index])
		dropping_from.append([world.bodies[index], index])
	for key in STATE:
		var value = state[key]
		set(key, value.duplicate() if value is Array else value)
	queue_redraw()


func respawn() -> void:
	position = spawn
	velocity = Vector2.ZERO
	grounded = false
	stride = 0.0
	dazed = false
	attack_time = -1.0
	attack_window = 0
	fast_falling = false
	_end_drop()
	egg_to_throw = Vector2.ZERO
	hitstun = 0.0
	buffer = 0.0
	jumps_left = 1
	invulnerable = 1.5
	guard = 0
	drop = 0
	shield_health = SHIELD_MAX
	squat = 0
	crouch = 0.0
	dj = 0
	dodge = 0
	dodge_buffer = 0.0
	helpless = false
	land_lag = 0
	sliding = false
	waveland_open = false
	parry_flash = 0


func _physics_process(delta: float) -> void:
	recent_y = [position.y, recent_y[0], recent_y[1]]
	attack_window = maxi(attack_window - 1, 0)
	invulnerable = maxf(invulnerable - delta, 0.0)
	buffer = maxf(buffer - delta, 0.0)
	coyote = COYOTE_TIME if grounded else maxf(coyote - delta, 0.0)
	if grounded:
		jumps_left = 1
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL if hitstun <= 0.0 else 2000.0)

	if tapped("shield") and (squat > 0 or not grounded):
		dodge_buffer = DODGE_BUFFER
	dazed = dazed and hitstun > 0.0
	if hitstun > 0.0:
		dodge_buffer = 0.0
		hitstun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	elif dodge > 0:
		_air_dodge()
	elif land_lag > 0:
		land_lag -= 1
		velocity.x = move_toward(velocity.x, 0.0, SLIDE_FRICTION * delta)
	elif helpless:
		var drift := axis("left", "right")
		velocity.x = move_toward(velocity.x, drift * SPEED * 0.6, AIR_ACCEL * 0.5 * delta)
	elif dodge_buffer > 0.0 and squat == 0 and not grounded and attack_time < 0.0:
		_start_air_dodge()
	else:
		_control(delta)
	dodge_buffer = maxf(dodge_buffer - delta, 0.0)
	if dj > 0:
		_follow_double_jump()
	if can_fast_fall() and tapped("crouch"):
		fast_falling = true
	if fast_falling:
		velocity.y = FAST_FALL

	move_and_slide()
	grounded = is_on_floor()
	if online:  # round away the tiny differences a rewind can leave
		position = position.snapped(Vector2.ONE / 64.0)
	# Solid again once the dino's head is below the platform.
	if not dropping_from.is_empty() and position.y - 33.0 > get_parent().platforms[dropping_from[0][1]].end.y:
		_end_drop()
	if grounded and dj > 1:
		dj = 0
	if grounded:
		fast_falling = false
	if grounded and (dodge > 0 or helpless):
		_land_from_dodge()
	if not grounded or absf(velocity.x) < 1.0:
		sliding = false
	waveland_open = _can_waveland()
	if dj > 0:
		stride = fposmod(stride + 2.0 * STRIDE_STEP, TAU)  # kicking, twice as fast
	elif grounded and absf(velocity.x) > 20.0 and not sliding:
		stride = fposmod(stride + STRIDE_STEP, TAU)
	else:
		stride = 0.0
	toss_at = Vector2.INF
	parry_flash = maxi(parry_flash - 1, 0)
	queue_redraw()


# Returns true while the shield has control of the dino.
func _shield(delta: float) -> bool:
	# Already shielding, then tap Down: fall through the platform. Holding Down
	# first and then shielding is a crouch parry instead.
	if guard > 0 and grounded and tapped("crouch") and _drop_through():
		guard = 0
		return true
	if attack_window > 0 and tapped("attack"):
		guard = 0
		drop = 0
		return false
	if drop > 0:
		drop -= 1
	elif guard > 0:
		guard += 1
		var jump_out := guard <= GUARD_ON_FRAMES and tapped("jump")
		# The Parry button waits out the whole window first.
		if jump_out or (auto_jump and guard == GUARD_ON_FRAMES + 1):
			guard = 0
			if parried:
				parried = false
				parry_flash = 30
				parry_done = true
				if can_toss:
					attack_window = PARRY_ATTACK_FRAMES
			elif reflected:
				parry_flash = 30
				upgrade_done = true
			reflected = false
			_start_jump()
			return false
		shield_health -= SHIELD_DRAIN
		if shield_health <= 0.0:  # shield break: a long stun
			guard = 0
			shield_health = SHIELD_MAX / 2.0
			hitstun = 3.0
			dazed = true
		elif guard > SHIELD_FULL_FRAME and not held("shield"):
			guard = 0
			drop = DROP_FRAMES
	elif grounded and attack_time < 0.0 and squat == 0 and (tapped("shield") or tapped("parry")):
		auto_jump = tapped("parry")
		guard = 1
		parried = false
		reflected = false
		buffer = 0.0
	else:
		shield_health = minf(shield_health + SHIELD_REGEN, SHIELD_MAX)
		return false
	velocity.x = move_toward(velocity.x, 0.0, (SLIDE_FRICTION if sliding else ACCEL) * delta)
	return true


# Something tries to hit this dino where "box" is. Returns "reflect", "parry",
# "block", "armor", "hit" or "miss".
func receive_hit(direction: int, box := Rect2(), projectile := false) -> String:
	if invulnerable > 0.0 or (dodge >= DODGE_SAFE[0] and dodge <= DODGE_SAFE[1]):
		return "miss"
	if guard > 0 and guard <= GUARD_ON_FRAMES:
		# Frames 1-2: the power shield sends projectiles back.
		if projectile and guard <= REFLECT_FRAMES:
			if can_toss:
				attack_window = PARRY_ATTACK_FRAMES
			reflected = true
			return "reflect"
		# Later the shield covers the body. Only a hit touching just the head can
		# still be parried.
		if guard <= REFLECT_FRAMES or _hits_only_head(box):
			parried = true
			return "parry"
	if guard > 0:
		shield_health = maxf(shield_health - (0.0 if guard <= 4 else 9.0), 0.01)
		velocity.x = direction * 25.0  # the egg barely slides
		guard = maxi(guard, SHIELD_FULL_FRAME)  # a blocked hit ends the jump-out window
		return "block"
	return take_hit(direction)


func _hits_only_head(box: Rect2) -> bool:
	if _hits_bubble(box):
		return false
	var head := false
	var ovals := _ovals()
	for i in ovals.size():
		if _box_touches(box, ovals[i]):
			if i < FIRST_HEAD_OVAL:
				return false
			head = true
	return head


func _hits_bubble(box: Rect2) -> bool:
	var center := position + Vector2(facing * BUBBLE_AT.x, BUBBLE_AT.y)
	return box.has_area() and center.distance_to(center.clamp(box.position, box.end)) < BUBBLE_RADIUS


func _control(delta: float) -> void:
	if _shield(delta):
		crouch = 0.0  # the shield pops you up to full height
		return
	if grounded and squat == 0 and attack_time < 0.0 and held("crouch"):
		crouch = minf(crouch + 1.0 / SQUAT_FRAMES, 1.0)
	elif attack_time >= 0.0 or not grounded or squat > 0:
		crouch = 0.0
	else:
		crouch = maxf(crouch - 1.0 / STAND_FRAMES, 0.0)
	var direction := axis("left", "right")
	# Tossing an egg roots you on the ground until the animation ends.
	var tossing := attack_time >= 0.0
	if crouch > 0 or (tossing and grounded):
		direction = 0.0
	var accel := ACCEL if grounded else AIR_ACCEL
	if sliding and direction == 0.0:
		accel = SLIDE_FRICTION  # a waveland keeps sliding
	velocity.x = move_toward(velocity.x, direction * SPEED, accel * delta)
	if direction != 0.0 and attack_time < 0.0:
		facing = 1 if direction > 0.0 else -1

	if tossing:
		buffer = 0.0
	elif tapped("jump"):
		buffer = JUMP_BUFFER
	if squat > 0:
		buffer = 0.0
		squat += 1
		if squat > JUMP_SQUAT_FRAMES:
			# Still holding jump: full hop. Already let go: short hop.
			_jump(1.0 if held("jump") else SHORT_HOP)
	elif buffer > 0.0:
		if grounded:
			_start_jump()
		elif coyote > 0.0:
			_jump()
		elif jumps_left > 0:
			jumps_left -= 1
			_double_jump()

	if _wants_to_toss():
		facing = 1 if toss_at.x >= position.x else -1
		aim_at = toss_at
		attack_time = 0.0
		charge = 0.0
		buffer = 0.0
		dj = 0  # double jump cancel
	elif attack_time >= 0.0:
		var before := attack_time
		attack_time += delta
		if before < THROW_TIME and attack_time >= THROW_TIME:
			# Holding Toss keeps the egg in hand, building a longer, higher throw.
			if aim_at == Vector2.INF and charge < MAX_CHARGE and held("attack"):
				charge += delta
				attack_time = before
			else:
				_release_egg()
		if attack_time >= ATTACK_TOTAL:
			attack_time = -1.0
	elif attack_window > 0 and tapped("attack"):
		attack_window = 0  # one attack for each parry
		attack_time = 0.0
		aim_at = Vector2.INF
		charge = 0.0
		dj = 0  # double jump cancel: keep the current speed, then fall


# A click or tap in the level, with an egg to spare and nothing else going on.
func _wants_to_toss() -> bool:
	var world = get_parent()
	return toss_at != Vector2.INF and world.rules != null and world.rules.ammo_of(world.fighters.find(self)) > 0 \
			and attack_time < 0.0 and squat == 0


func _drop_through() -> bool:
	var world = get_parent()
	for index in world.one_ways:
		var rect: Rect2 = world.platforms[index]
		if position.x + 17.0 > rect.position.x and position.x - 17.0 < rect.end.x \
				and absf(position.y + FEET - rect.position.y) < 6.0:
			add_collision_exception_with(world.bodies[index])
			dropping_from.append([world.bodies[index], index])
	if dropping_from.is_empty():
		return false  # the main floor is solid
	velocity.y = 150.0
	coyote = 0.0
	crouch = 0.0
	return true


func _end_drop() -> void:
	for entry in dropping_from:
		remove_collision_exception_with(entry[0])
	dropping_from.clear()


func _start_jump() -> void:
	squat = 1
	crouch = 0.0
	buffer = 0.0


func _jump(strength := 1.0) -> void:
	squat = 0
	velocity.y = -JUMP_SPEED * strength
	buffer = 0.0
	coyote = 0.0


func _start_air_dodge() -> void:
	# Jump doubles as "up". Left or right alone is a 0 degree dodge.
	var aim := Vector2(
		axis("left", "right"),
		axis("jump", "crouch"))
	# You may still be holding Jump from the double jump, so with Left or Right
	# held it doesn't count as "up" then.
	if dj > 0 and aim.x != 0.0:
		aim.y = maxf(aim.y, 0.0)
	dodge_velocity = aim.sign().normalized() * DODGE_SPEED
	# A 0 degree waveland: flat, rising in a double jump, just past a platform.
	var waveland := dj > 1 and velocity.y < 0.0 and aim.x != 0.0 and aim.y == 0.0
	dodge = 1
	dodge_buffer = 0.0
	fast_falling = false
	buffer = 0.0
	dj = 0
	attack_time = -1.0
	if waveland and _snap_to_platform():
		velocity.x = dodge_velocity.x  # carry the dodge's speed into the slide
		_land_from_dodge()
		return
	_air_dodge()


func _air_dodge() -> void:
	velocity = dodge_velocity
	dodge_velocity *= DODGE_DECAY
	dodge += 1
	if dodge > DODGE_FRAMES:
		dodge = 0
		helpless = true


# Raised platforms the dino is currently over.
func _platforms_here() -> Array:
	var world = get_parent()
	var here := []
	for index in world.one_ways:
		var rect: Rect2 = world.platforms[index]
		if position.x > rect.position.x and position.x < rect.end.x:
			here.append(rect)
	return here


func _snap_to_platform() -> bool:
	var feet := position.y + FEET
	var feet_before: float = recent_y[WAVELAND_WINDOW] + FEET
	for rect in _platforms_here():
		if feet <= rect.position.y and feet_before > rect.position.y:
			position.y = rect.position.y - FEET
			velocity.y = 1.0  # settle onto it this frame
			return true
	return false


# True when a waveland pressed on the next frame would work.
func _can_waveland() -> bool:
	if dj <= 1 or velocity.y >= 0.0 or dodge > 0 or helpless or hitstun > 0.0:
		return false
	var feet := position.y + FEET
	# What _snap_to_platform will compare against on that next frame.
	var feet_before: float = recent_y[WAVELAND_WINDOW - 1] + FEET
	for rect in _platforms_here():
		if feet <= rect.position.y and feet_before > rect.position.y:
			return true
	return false


func _land_from_dodge() -> void:
	dodge = 0
	helpless = false
	land_lag = DODGE_LAND_LAG
	sliding = true
	jumps_left = 1


# From the top of a jump onward. Not during the double jump's set path.
func can_fast_fall() -> bool:
	return not grounded and velocity.y >= 0.0 and dj == 0 and dodge == 0 \
			and hitstun <= 0.0 and not fast_falling


func _double_jump() -> void:
	fast_falling = false
	dj = 1
	buffer = 0.0
	# Full sideways speed at once, in whichever direction is held.
	var direction := axis("left", "right")
	velocity.x = direction * SPEED
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1


func _dj_speed(step: int) -> float:
	if step == 1:
		return 0.0
	if step < DJ_RISE_FRAME:
		return DJ_DIP_SPEED
	return -DJ_SPEED * (DJ_PEAK_FRAME - step) / float(DJ_PEAK_FRAME - DJ_RISE_FRAME)


func _follow_double_jump() -> void:
	velocity.y = _dj_speed(dj)
	dj = dj + 1 if dj < DJ_FRAMES else 0


func _release_egg() -> void:
	egg_offset = Vector2(facing * 24.0, -24.0)
	var throw := SHORT_THROW.lerp(LONG_THROW, clampf(charge / MAX_CHARGE, 0.0, 1.0))
	egg_to_throw = Vector2(throw.x * facing, throw.y)
	if aim_at != Vector2.INF:
		egg_to_throw = throw_at(position + egg_offset, aim_at)


# An arc through the spot, taking longer the farther it is.
static func throw_at(from: Vector2, spot: Vector2) -> Vector2:
	var gap := spot - from
	var time := clampf(gap.length() / 700.0, 0.3, 0.85)
	return Vector2(gap.x / time, gap.y / time - 0.5 * Eggs.GRAVITY * time).limit_length(MAX_THROW_SPEED)


# Where an egg tossed at "spot" from here would fly, for the aiming dots.
func arc_to(spot: Vector2) -> PackedVector2Array:
	var world = get_parent()
	var side := 1 if spot.x >= position.x else -1
	var egg := {"pos": position + Vector2(side * 24.0, -24.0), "burst": 0}
	egg.vel = throw_at(egg.pos, spot)
	var points := PackedVector2Array([egg.pos])
	for i in Eggs.LIFE_FRAMES:
		egg.vel.y += Eggs.GRAVITY / 60.0
		egg.pos += egg.vel / 60.0
		points.append(egg.pos)
		if world.eggs._touches_stage(egg):
			break
	return points


# Crouching and jumpsquat squash the dino, hurtbox included.
func _duck() -> float:
	return 0.9 if squat > 0 else crouch  # jumpsquat ducks low too


# The body shape right now, part way between standing and crouched.
func _ovals() -> Array:
	var duck := _duck()
	var ovals := []
	for i in OVALS.size():
		ovals.append([OVALS[i][0].lerp(CROUCH_OVALS[i][0], duck),
				OVALS[i][1].lerp(CROUCH_OVALS[i][1], duck), OVALS[i][2]])
	return ovals


func _oval_points(oval: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * i / 24.0
		var point: Vector2 = oval[0] + (Vector2(cos(angle), sin(angle)) * oval[1]).rotated(oval[2])
		point.x *= facing
		points.append(point)
	return points


func is_hit_by(box: Rect2) -> bool:
	for oval in _ovals():
		if _box_touches(box, oval):
			return true
	return false


func _box_touches(box: Rect2, oval: Array) -> bool:
	var local := Rect2(box.position - position, box.size)
	var corners := PackedVector2Array([
		local.position, Vector2(local.end.x, local.position.y),
		local.end, Vector2(local.position.x, local.end.y),
	])
	return not Geometry2D.intersect_polygons(corners, _oval_points(oval)).is_empty()


func take_hit(direction: int) -> String:
	dazed = false
	var force := KNOCKBACK
	var stun := HITSTUN
	if dj > 0:
		# Armor: only knockback above ARMOR is felt.
		if force <= ARMOR:
			return "armor"
		stun *= (force - ARMOR) / force
		force -= ARMOR
	velocity = Vector2(direction * 0.85, -0.55) * force
	hitstun = stun
	dj = 0
	dodge = 0
	dodge_buffer = 0.0
	helpless = false
	land_lag = 0
	sliding = false
	attack_time = -1.0
	guard = 0
	drop = 0
	squat = 0
	crouch = 0.0
	return "hit"


# The dino as drawn: the hurtbox ovals, but with the tail as one curved crescent
# and the legs swinging. The swing is only for show.
func _outline(grow: float) -> Array:
	var ovals := _ovals()
	var shapes := []
	for i in ovals.size():
		if i == 1 or i == 2:
			continue  # the tail ovals
		var oval: Array = ovals[i]
		var center: Vector2 = oval[0]
		if i == 0 or i == 5:  # legs move opposite ways, lifting as they come forward
			var swing := sin(stride) * (1.0 if i == 5 else -1.0)
			center += Vector2(swing * STRIDE_REACH, -maxf(cos(stride) * (1.0 if i == 5 else -1.0), 0.0) * 4.0 if stride > 0.0 else 0.0)
		shapes.append(_oval_points([center, oval[1] + Vector2.ONE * grow, oval[2]]))
	var tail := tail_points(ovals[1][0], ovals[2][0], grow)
	for i in tail.size():
		tail[i].x *= facing
	shapes.insert(1, tail)  # over the back leg, under the body
	return shapes


# A crescent from the rump, sweeping back and curling up to a point. An outline
# or glow grows the finished shape, so it can't fold over on itself.
static func tail_points(tip_oval: Vector2, base_oval: Vector2, grow: float) -> PackedVector2Array:
	var start := base_oval + Vector2(8, 2)
	var tip := tip_oval + Vector2(-2, -13)
	var bend := Vector2(tip_oval.x - 9.0, base_oval.y + 12.0)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for step in 12:
		var t := step / 12.0
		var at := start.lerp(bend, t).lerp(bend.lerp(tip, t), t)
		var along := (bend - start).lerp(tip - bend, t).normalized()
		var across := Vector2(-along.y, along.x)
		var width := 8.0 * (1.0 - t * t)
		outer.append(at + across * width)
		inner.append(at - across * width)
	inner.reverse()
	outer.append(tip)
	outer.append_array(inner)
	if grow <= 0.0:
		return outer
	var grown := Geometry2D.offset_polygon(outer, grow, Geometry2D.JOIN_ROUND)
	return grown[0] if not grown.is_empty() else outer


func _draw() -> void:
	var tint := Color.WHITE if hitstun > 0.0 and not dazed else color
	if dazed:  # sway slowly, 10 degrees each way, about the feet
		var lean := deg_to_rad(10.0) * sin(TAU * (3.0 - hitstun) / 1.6)
		var feet := Vector2(0, FEET)
		draw_set_transform(feet - feet.rotated(lean), lean)
	if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0:
		tint.a = 0.35
	if dodge >= DODGE_SAFE[0] and dodge <= DODGE_SAFE[1]:
		tint.a = 0.45
	_draw_glow()
	if dj > 0:  # white rim while armored
		for points in _outline(3.0):
			draw_colored_polygon(points, Color.WHITE)
	var straining := attack_time >= 0.0  # tossing an egg, until you can act again
	if straining:
		var red := Color(1.0, 0.18, 0.15, tint.a)
		for points in _outline(3.5):
			draw_colored_polygon(points, red)
		var from: Vector2 = _ovals()[FIRST_HEAD_OVAL - 2][0]
		var to: Vector2 = _ovals()[FIRST_HEAD_OVAL][0]
		draw_line(Vector2(facing * from.x, from.y - 6.0), Vector2(facing * to.x, to.y + 6.0), red, 18.0)
	var ovals := _ovals()
	# A neck so the head sits on the body. Only the ovals can be hit.
	var chest: Vector2 = ovals[FIRST_HEAD_OVAL - 2][0]
	var head: Vector2 = ovals[FIRST_HEAD_OVAL][0]
	draw_line(Vector2(facing * chest.x, chest.y - 6.0), Vector2(facing * head.x, head.y + 6.0), tint, 11.0)
	var shapes := _outline(0.0)
	for i in shapes.size():
		var shade := tint.darkened(0.25) if i == 0 else tint  # back leg
		draw_colored_polygon(shapes[i], shade)
	var eye: Vector2 = ovals[FIRST_HEAD_OVAL][0] + Vector2(3, -4)
	if dazed:  # a turning swirl for an eye
		var middle := Vector2(facing * eye.x, eye.y)
		draw_circle(middle, 7.0, Color(1, 1, 1, tint.a))
		var swirl := PackedVector2Array()
		for step in 40:
			var turn := step / 40.0
			swirl.append(middle + Vector2.from_angle(facing * (turn * TAU * 2.5 - hitstun * 9.0)) * turn * 7.0)
		draw_polyline(swirl, Color(0, 0, 0, tint.a), 1.6)
	elif straining:  # squeezed shut: > facing right, < facing left
		draw_polyline(PackedVector2Array([Vector2(facing * (eye.x - 4), eye.y - 5),
				Vector2(facing * (eye.x + 3), eye.y), Vector2(facing * (eye.x - 4), eye.y + 5)]),
				Color(0, 0, 0, tint.a), 2.5)
		_draw_strain(ovals)
	else:
		draw_circle(Vector2(facing * eye.x, eye.y), 3.5, Color(0, 0, 0, tint.a))
	if guard > 0 or drop > 0:
		_draw_egg()
	_draw_parry_text()
	if can_fast_fall():  # tap Down now
		draw_polyline(PackedVector2Array([Vector2(-12, 44), Vector2(0, 54), Vector2(12, 44)]), Color.WHITE, 5.0)
	if attack_window > 0:  # an egg is ready
		draw_circle(Vector2(0, -60), 8.0, Color(1.0, 0.98, 0.9))
		draw_circle(Vector2(3, -62), 3.0, color)
	if attack_time >= 0.0 and attack_time < THROW_TIME:  # the egg in hand
		var held := 1.0 + charge / MAX_CHARGE
		draw_circle(Vector2(facing * 24.0, -24.0), 7.0 * held, Color(1.0, 0.98, 0.9))
	_draw_tag()  # last, as it undoes the sway


# A sweatdrop sliding off the back of the head and puffs of breath from the
# snout, each fading as it goes.
func _draw_strain(ovals: Array) -> void:
	var head: Vector2 = ovals[FIRST_HEAD_OVAL][0]
	var snout: Vector2 = ovals[FIRST_HEAD_OVAL + 1][0]
	var drip := fmod(attack_time, 0.45) / 0.45
	var drop_at := Vector2(facing * (head.x - 17.0 - 6.0 * drip), head.y - 16.0 + 16.0 * drip)
	var water := Color(0.55, 0.85, 1.0, 1.0 - drip)
	draw_circle(drop_at, 4.5, water)
	draw_colored_polygon(PackedVector2Array([drop_at + Vector2(-4, -2), drop_at + Vector2(0, -11),
			drop_at + Vector2(4, -2)]), water)
	var puff := fmod(attack_time, 0.3) / 0.3
	var mouth := Vector2(facing * (snout.x + 18.0 + 16.0 * puff), snout.y + 3.0)
	var air := Color(1, 1, 1, 0.75 * (1.0 - puff))
	for bit in [[Vector2(0, 0), 4.0], [Vector2(6, -4), 3.0], [Vector2(8, 3), 2.5]]:
		draw_circle(mouth + Vector2(facing * bit[0].x, bit[0].y) * (0.6 + puff), bit[1] * (0.7 + puff), air)


func _draw_tag() -> void:
	if tag.is_empty():
		return
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	var at := Vector2(-200, -74)
	draw_string_outline(font, at, tag, HORIZONTAL_ALIGNMENT_CENTER, 400, 18, 6, Color(0, 0, 0, 0.8))
	draw_string(font, at, tag, HORIZONTAL_ALIGNMENT_CENTER, 400, 18, Color.WHITE)


func _draw_egg() -> void:
	var closed := minf(guard / float(SHIELD_FULL_FRAME), 1.0) if guard > 0 else drop / float(DROP_FRAMES)
	var size := closed * (0.6 + 0.4 * shield_health / SHIELD_MAX)  # shrinks as it wears
	var egg := PackedVector2Array()
	for i in 32:
		var angle := TAU * i / 32.0
		egg.append(Vector2(cos(angle) * 46.0, sin(angle) * 49.0) * size + Vector2(facing * 5.0, -2))
	if size < 0.05:
		return
	draw_colored_polygon(egg, Color(1.0, 0.98, 0.9, 1.0 if closed >= 1.0 else 0.6))
	for spot in [Vector2(-14, -14), Vector2(15, 2), Vector2(-6, 20)]:
		draw_circle(spot * size + Vector2(0, -2), 8.0 * size, color)


# A soft glow that follows the dino's shape, drawn behind it.
# Cyan: parries and reflects. Gold: parries. Green: waveland now.
func _draw_glow() -> void:
	var glow: Color
	if guard > 0 and guard <= GUARD_ON_FRAMES:
		glow = Color.CYAN if guard <= REFLECT_FRAMES else Color.GOLD
	elif waveland_open:
		glow = Color.GREEN
	else:
		return
	for layer in [[14.0, 0.12], [9.0, 0.22], [5.0, 0.55]]:
		for points in _outline(layer[0]):
			draw_colored_polygon(points, Color(glow, layer[1]))


func _draw_parry_text() -> void:
	if parry_flash > 0:
		# Above the name, if there is one.
		draw_string(ThemeDB.fallback_font, Vector2(-34, -62 if tag.is_empty() else -96), "PARRY!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.GOLD)
