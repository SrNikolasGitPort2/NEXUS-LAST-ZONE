extends Node3D
## Boneco articulado provisório com animação por código (modelo final na etapa 9).

var hips: Node3D
var torso: Node3D
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var arms: Array[Node3D] = []
var _phase := 0.0
var _landing := 0.0
var gun: MeshInstance3D
var aiming := false
var dead := false
var kick := 0.0
var flinch := 0.0
var swap := 0.0
var reload := 0.0

var look: Dictionary = {}
static var _cache := {}  # malhas compartilhadas entre personagens


func _ready() -> void:
	var suit := Color(str(look.get("suit", "#1a8ca6")))
	var dark := Color(str(look.get("dark", "#1f212e")))
	var accent := Color(str(look.get("accent", "#ff8c1a")))
	var skin := Color(str(look.get("skin", "#cc9973")))
	hips = _joint(self, Vector3(0, 0.9, 0))
	torso = _joint(hips, Vector3.ZERO)
	_box(torso, Vector3(0.44, 0.55, 0.26), Vector3(0, 0.3, 0), suit)
	_box(torso, Vector3(0.3, 0.3, 0.14), Vector3(0, 0.34, 0.2), accent)  # mochila
	_box(torso, Vector3(0.26, 0.26, 0.26), Vector3(0, 0.72, 0), skin)
	_box(torso, Vector3(0.22, 0.07, 0.03), Vector3(0, 0.74, -0.14), accent)  # visor
	match str(look.get("accessory", "")):
		"Capacete":
			_box(torso, Vector3(0.32, 0.14, 0.32), Vector3(0, 0.87, 0), accent)
		"Boné":
			_box(torso, Vector3(0.28, 0.07, 0.28), Vector3(0, 0.87, 0), accent)
			_box(torso, Vector3(0.22, 0.03, 0.14), Vector3(0, 0.85, -0.2), accent)
		"Antena":
			_box(torso, Vector3(0.025, 0.28, 0.025), Vector3(0.1, 0.98, 0), dark)
			_box(torso, Vector3(0.07, 0.07, 0.07), Vector3(0.1, 1.14, 0), accent)
		"Capa":
			_box(torso, Vector3(0.42, 0.85, 0.03), Vector3(0, 0.15, 0.29), accent)
	for side in [-1.0, 1.0]:
		var arm := _joint(torso, Vector3(side * 0.29, 0.53, 0))
		_box(arm, Vector3(0.12, 0.58, 0.14), Vector3(0, -0.27, 0), suit)
		arms.append(arm)
		var leg := _joint(hips, Vector3(side * 0.12, 0, 0))
		_box(leg, Vector3(0.17, 0.45, 0.19), Vector3(0, -0.22, 0), dark)
		var knee := _joint(leg, Vector3(0, -0.45, 0))
		_box(knee, Vector3(0.15, 0.45, 0.17), Vector3(0, -0.22, 0), dark)
		legs.append(leg)
		knees.append(knee)
	gun = _box(arms[1], Vector3(0.08, 0.5, 0.11), Vector3(0, -0.7, 0), dark)


func set_gun(length: float) -> void:
	gun.mesh = gun.mesh.duplicate()
	(gun.mesh as BoxMesh).size.y = length
	gun.position.y = -0.5 - length / 2.0


func land() -> void:
	_landing = 1.0


func animate(delta: float, local_velocity: Vector3, grounded: bool, crouched: bool) -> void:
	var speed := Vector2(local_velocity.x, local_velocity.z).length()
	var direction := 1.0 if local_velocity.z <= 0.5 else -1.0
	_phase += speed * delta * 2.0 * direction
	_landing = move_toward(_landing, 0.0, delta * 4.0)
	var amount := clampf(speed / 7.5, 0.0, 1.0)
	var weight := 1.0 - exp(-15.0 * delta)
	var bend := 1.1 if crouched else _landing * 0.5
	var height := 0.0
	for i in 2:
		var cycle := _phase + PI * i
		var thigh := bend + sin(cycle) * amount * 0.9
		var shin := -bend * 2.0 - maxf(0.0, cos(cycle)) * amount * 1.2
		var arm := -sin(cycle) * amount
		if not grounded:
			thigh = 0.8 - 0.4 * i
			shin = -1.2
			arm = 1.0
		legs[i].rotation.x = lerpf(legs[i].rotation.x, thigh, weight)
		legs[i].rotation.z = sin(cycle) * clampf(local_velocity.x / 7.5, -1.0, 1.0) * 0.4
		knees[i].rotation.x = lerpf(knees[i].rotation.x, shin, weight)
		arms[i].rotation.x = lerpf(arms[i].rotation.x, arm, weight)
		var t := legs[i].rotation.x
		height = maxf(height, 0.45 * cos(t) + 0.45 * cos(t + knees[i].rotation.x))
	var lower := sin(reload * PI) * 0.9 + swap + (0.8 if speed > 6.0 and not aiming else 0.0)
	arms[1].rotation.x = 1.5 - lower + kick * 0.25
	arms[0].rotation.x = 1.35 - lower - sin(reload * PI * 4.0) * 0.2
	arms[0].rotation.z = 0.45
	kick = move_toward(kick, 0.0, delta * 8.0)
	swap = move_toward(swap, 0.0, delta * 3.0)
	flinch = move_toward(flinch, 0.0, delta * 4.0)
	rotation.x = lerpf(rotation.x, PI / 2.0 if dead else 0.0, weight * 0.5)
	hips.position.y = lerpf(hips.position.y, height if grounded else 0.9, weight)
	torso.rotation.x = lerpf(torso.rotation.x, -amount * 0.25 - (0.25 if crouched else 0.0) + flinch * 0.35, weight)


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var key := [size, color]
	if not _cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		mesh.material = material
		_cache[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = _cache[key]
	instance.position = at
	parent.add_child(instance)
	return instance
