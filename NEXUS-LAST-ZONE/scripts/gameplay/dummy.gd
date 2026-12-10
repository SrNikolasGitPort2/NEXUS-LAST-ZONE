extends StaticBody3D
## Alvo de treino. O vermelho revida quando enxerga o jogador.

signal attacked(amount: float)

const Health = preload("res://scripts/gameplay/health.gd")

var health := Health.new()
var target: CharacterBody3D
var label := Label3D.new()
var collider := CollisionShape3D.new()
var _wait := 1.5


func _ready() -> void:
	add_to_group("targets")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	collider.shape = shape
	collider.position.y = 0.9
	add_child(collider)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.15, 0.15) if target else Color(0.85, 0.8, 0.3)
	mesh.material = material
	var body := MeshInstance3D.new()
	body.mesh = mesh
	collider.add_child(body)
	label.position.y = 2.2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	add_child(label)
	_refresh()


func take_hit(amount: float) -> bool:
	var killed := health.damage(amount)
	_refresh()
	if killed:
		visible = false
		collider.set_deferred("disabled", true)
		get_tree().create_timer(3.0).timeout.connect(_respawn)
	return killed


func _respawn() -> void:
	health = Health.new()
	visible = true
	collider.disabled = false
	_refresh()


func _refresh() -> void:
	label.text = "%d" % ceili(health.health + health.shield)


func _physics_process(delta: float) -> void:
	if not target or not visible:
		return
	_wait -= delta
	if _wait > 0.0 or position.distance_to(target.position) > 12.0:
		return
	_wait = 1.5
	var query := PhysicsRayQueryParameters3D.create(
		position + Vector3.UP * 1.4, target.position + Vector3.UP, 0xFFFFFFFF, [get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(query).get("collider") == target:
		attacked.emit(15.0)
