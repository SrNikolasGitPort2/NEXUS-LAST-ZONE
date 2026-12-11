extends Node3D
## Câmera em terceira pessoa que recua ao encostar em paredes.

const DISTANCES := [2.5, 4.0, 6.0]

var yaw := 0.0
var pitch := -0.25
var arm := SpringArm3D.new()
var camera := Camera3D.new()
var _distance := 1
var aim_fov := 0.0
var sensitivity := 1.0
var aim_sensitivity := 1.0


func _ready() -> void:
	var probe := SphereShape3D.new()
	probe.radius = 0.2
	arm.shape = probe
	arm.spring_length = DISTANCES[_distance]
	add_child(arm)
	camera.h_offset = 0.55
	arm.add_child(camera)
	camera.make_current()


func look(delta: Vector2) -> void:
	delta *= sensitivity * camera.fov / 75.0 * (aim_sensitivity if aim_fov > 0.0 else 1.0)
	yaw -= delta.x * 0.006
	pitch = clampf(pitch - delta.y * 0.005, -1.2, 0.7)
	rotation = Vector3(pitch, yaw, 0)


func recoil(degrees: float) -> void:
	pitch = clampf(pitch + deg_to_rad(degrees), -1.2, 0.7)
	rotation.x = pitch


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-12.0 * delta)
	camera.fov = lerpf(camera.fov, aim_fov if aim_fov > 0.0 else 75.0, weight)
	var wanted: float = 1.6 if aim_fov > 0.0 else DISTANCES[_distance]
	arm.spring_length = lerpf(arm.spring_length, wanted, weight)


func cycle_distance() -> void:
	_distance = (_distance + 1) % DISTANCES.size()
