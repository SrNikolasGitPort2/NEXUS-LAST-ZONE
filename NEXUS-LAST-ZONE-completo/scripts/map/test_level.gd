extends Node3D
## Campo de treino: chão, caixas, rampa e passagem baixa para testar o agachamento.


func _ready() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	sun.add_to_group("sun")
	add_child(sun)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.45, 0.65, 0.85)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.5, 0.55, 0.65)
	var world := WorldEnvironment.new()
	world.environment = sky
	world.add_to_group("world")
	add_child(world)

	_block(Vector3(60, 1, 60), Vector3(0, -0.5, 0), Color(0.3, 0.5, 0.28))
	for i in 3:
		_block(Vector3(2, 0.5 + 0.5 * i, 2), Vector3(-6 + i * 2.5, 0.25 + 0.25 * i, -8), Color(0.6, 0.45, 0.3))
	var ramp := _block(Vector3(3, 0.3, 8), Vector3(7, 1.2, -6), Color(0.5, 0.5, 0.55))
	ramp.rotation_degrees.x = 20
	# Passagem com vão de 1,4 m.
	_block(Vector3(0.4, 1.4, 4), Vector3(-9.2, 0.7, 2), Color(0.35, 0.35, 0.4))
	_block(Vector3(0.4, 1.4, 4), Vector3(-6.8, 0.7, 2), Color(0.35, 0.35, 0.4))
	_block(Vector3(2.8, 0.3, 4), Vector3(-8, 1.55, 2), Color(0.8, 0.4, 0.15))


func _block(size: Vector3, at: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	body.add_child(instance)
	add_child(body)
	return body
