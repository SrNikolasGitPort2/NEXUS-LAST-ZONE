extends CharacterBody3D
## Movimentação. Quem controla (toque, teclado ou bot) preenche as variáveis de entrada.

const Visual = preload("res://scripts/character/character_visual.gd")
const STAND := 1.8
const CROUCH := 1.2

var stats := {}
var move_input := Vector2.ZERO  # x: direita, y: trás
var look_yaw := 0.0
var wants_sprint := false
var wants_crouch := false
var wants_jump := false
var crouched := false
var combat_focus := false
var glide := false
var animate_visual := true

var visual := Visual.new()
var shape := CapsuleShape3D.new()
var collider := CollisionShape3D.new()
var _was_on_floor := true


func _ready() -> void:
	shape.radius = 0.35
	collider.shape = shape
	_set_height(STAND)
	add_child(collider)
	add_child(visual)
	floor_snap_length = 0.3


func _set_height(height: float) -> void:
	shape.height = height
	collider.position.y = height / 2.0


func _update_crouch() -> void:
	if wants_crouch and not crouched:
		crouched = true
		_set_height(CROUCH)
	elif not wants_crouch and crouched and not test_move(global_transform, Vector3.UP * (STAND - CROUCH)):
		crouched = false
		_set_height(STAND)


func _physics_process(delta: float) -> void:
	_update_crouch()
	var input := move_input.limit_length(1.0)
	var sprinting := wants_sprint and not crouched and input.y < -0.5 and not combat_focus
	var speed: float = stats.get("run_speed", 5.0)
	if crouched:
		speed = stats.get("crouch_speed", 2.0)
	elif sprinting:
		speed = stats.get("sprint_speed", 7.5)
	elif input.length() < 0.6:
		speed = stats.get("walk_speed", 2.5)

	if glide:
		speed = 18.0
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, look_yaw).normalized()
	var target := direction * speed
	var rate: float = stats.get("acceleration", 30.0) if direction != Vector3.ZERO else stats.get("deceleration", 40.0)
	if not is_on_floor():
		rate *= 0.3
		velocity.y -= 12.0 * delta
		if glide:
			velocity.y = maxf(velocity.y, -14.0)
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z

	if wants_jump and is_on_floor() and not crouched:
		velocity.y = stats.get("jump_velocity", 4.8)
	wants_jump = false
	move_and_slide()

	var facing := look_yaw
	if sprinting and direction != Vector3.ZERO:
		facing = atan2(-direction.x, -direction.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, facing, 1.0 - exp(-12.0 * delta))
	if is_on_floor() and not _was_on_floor:
		visual.land()
	_was_on_floor = is_on_floor()
	if animate_visual:
		visual.animate(delta, velocity.rotated(Vector3.UP, -visual.rotation.y), is_on_floor(), crouched)
