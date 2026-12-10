extends Node3D
## Modo de construção: pré-visualização, validação e custo.

const Structure = preload("res://scripts/gameplay/structure.gd")

var player: CharacterBody3D
var inventory
var yaw := 0.0
var active := false
var selected := 0
var config: Dictionary
var built: Array = []
var _preview := MeshInstance3D.new()
var _material := StandardMaterial3D.new()
var _held := false


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/build.json"))
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview.material_override = _material
	_preview.visible = false
	add_child(_preview)


func piece() -> Dictionary:
	return config.pieces[selected]


func next_piece() -> void:
	selected = (selected + 1) % config.pieces.size()


func _size() -> Vector3:
	var s: Array = piece().size
	return Vector3(s[0], s[1], s[2])


## Encaixa a peça numa grade, à frente do jogador, em ângulos de 90 graus.
func target() -> Transform3D:
	var turn := snappedf(yaw, PI / 2.0)
	var at := player.position + Vector3.FORWARD.rotated(Vector3.UP, turn) * 2.5
	at.x = snappedf(at.x, 1.5)
	at.z = snappedf(at.z, 1.5)
	at.y = player.position.y + float(piece().lift)
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, float(piece().tilt)), at)


func _touching(size: Vector3, at: Transform3D, exclude: Array[RID]) -> Array:
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query, 8)


## Texto vazio significa que pode construir.
func problem() -> String:
	built = built.filter(func(b) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())
	if inventory.materials < int(piece().cost):
		return "Sem materiais"
	if built.size() >= int(config.limit):
		return "Limite de estruturas"
	var size := _size()
	var inner := Vector3(size.x - 0.3, maxf(size.y - 0.6, 0.05), maxf(size.z - 0.8, 0.05))
	for found in _touching(inner, target(), []):
		if not found.collider.is_in_group("terrain"):
			return "Espaço ocupado"
	if _touching(size + Vector3.ONE * 0.6, target(), [player.get_rid()]).is_empty():
		return "Sem apoio"
	return ""


func place() -> bool:
	if problem() != "":
		return false
	var structure := Structure.new()
	structure.setup(_size(), float(piece().health))
	structure.transform = target()
	add_child(structure)
	built.append(structure)
	inventory.materials -= int(piece().cost)
	return true


func update(trigger: bool) -> void:
	_preview.visible = active
	if active:
		var mesh := BoxMesh.new()
		mesh.size = _size()
		_preview.mesh = mesh
		_preview.transform = target()
		_material.albedo_color = Color(0.2, 1.0, 0.4, 0.35) if problem() == "" else Color(1.0, 0.2, 0.2, 0.35)
		if trigger and not _held:
			place()
	_held = trigger
