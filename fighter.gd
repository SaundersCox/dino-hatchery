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
const ATTACK_STARTUP := 0.06
const ATTACK_ACTIVE := 0.10
const ATTACK_TOTAL := 0.34
const SIZE := Vector2(40, 60)

var prefix := "p1"
var color := Color.WHITE
var spawn := Vector2.ZERO
var stocks := 3
var damage := 0.0
var facing := 1
var jumps_left := 1
var coyote := 0.0
var buffer := 0.0
var attack_time := -1.0  # below 0 means not attacking
var has_hit := false
var hitstun := 0.0
var invulnerable := 0.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	add_child(shape)
	collision_layer = 2  # fighters pass through each other
	collision_mask = 1


func respawn() -> void:
	position = spawn
	velocity = Vector2.ZERO
	damage = 0.0
	attack_time = -1.0
	hitstun = 0.0
	buffer = 0.0
	jumps_left = 1
	invulnerable = 1.5


func _physics_process(delta: float) -> void:
	invulnerable = maxf(invulnerable - delta, 0.0)
	buffer = maxf(buffer - delta, 0.0)
	coyote = COYOTE_TIME if is_on_floor() else maxf(coyote - delta, 0.0)
	if is_on_floor():
		jumps_left = 1
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL if hitstun <= 0.0 else 2000.0)

	if hitstun > 0.0:
		hitstun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	else:
		_control(delta)

	move_and_slide()
	queue_redraw()


func _control(delta: float) -> void:
	var direction := Input.get_axis(prefix + "_left", prefix + "_right")
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, direction * SPEED, accel * delta)
	if direction != 0.0 and attack_time < 0.0:
		facing = 1 if direction > 0.0 else -1

	if Input.is_action_just_pressed(prefix + "_jump"):
		buffer = JUMP_BUFFER
	if buffer > 0.0:
		if coyote > 0.0:
			_jump()
		elif jumps_left > 0:
			jumps_left -= 1
			_jump()
	# Letting go early gives a short hop.
	if Input.is_action_just_released(prefix + "_jump") and velocity.y < 0.0:
		velocity.y *= 0.5

	if attack_time >= 0.0:
		attack_time += delta
		if attack_time >= ATTACK_TOTAL:
			attack_time = -1.0
	elif Input.is_action_just_pressed(prefix + "_attack"):
		attack_time = 0.0
		has_hit = false


func _jump() -> void:
	velocity.y = -JUMP_SPEED
	buffer = 0.0
	coyote = 0.0


func attack_active() -> bool:
	return attack_time >= ATTACK_STARTUP and attack_time < ATTACK_STARTUP + ATTACK_ACTIVE


func hurtbox() -> Rect2:
	return Rect2(position - SIZE / 2.0, SIZE)


func hitbox() -> Rect2:
	return Rect2(position + Vector2(facing * 45.0 - 27.0, -22.0), Vector2(54, 44))


# The more damage you have taken, the farther you fly.
func take_hit(direction: int) -> void:
	damage += 9.0
	var force := 320.0 + damage * 9.0
	velocity = Vector2(direction * 0.85, -0.55) * force
	hitstun = 0.12 + damage * 0.002
	attack_time = -1.0


func _draw() -> void:
	var tint := color
	if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0:
		tint.a = 0.35
	draw_rect(Rect2(-SIZE / 2.0, SIZE), Color.WHITE if hitstun > 0.0 else tint)
	draw_circle(Vector2(facing * 9.0, -15.0), 5.0, Color.BLACK)
	if attack_active():
		var box := hitbox()
		box.position -= position
		draw_rect(box, Color(color, 0.6))
