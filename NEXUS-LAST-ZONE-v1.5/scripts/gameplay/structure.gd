extends StaticBody3D
## Peça construída, com durabilidade.

var health := 100.0
var _material := StandardMaterial3D.new()


func setup(size: Vector3, durability: float) -> void:
	health = durability
	add_to_group("targets")
	add_to_group("structures")
	_material.albedo_color = Color(0.35, 0.75, 0.85)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)


## Retorna true quando a peça é destruída.
func take_hit(amount: float, _from_team := 0, _by_player := true) -> bool:
	if health <= 0.0:
		return false
	health -= amount
	_material.albedo_color = _material.albedo_color.darkened(0.08)
	if health <= 0.0:
		remove_from_group("targets")
		get_tree().call_group("feedback", "destroyed", global_position)
		queue_free()
		return true
	return false
