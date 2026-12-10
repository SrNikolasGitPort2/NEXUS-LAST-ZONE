extends Node3D
## Itens no chão e caixas de suprimentos.

var pickups: Array = []


## kind: weapon, item, ammo ou crate.
func spawn(inventory, kind: String, at: Vector3, id = null, amount := 1) -> void:
	var text := "Caixa de suprimentos"
	var color := Color(0.9, 0.5, 0.1)
	var size := Vector3(0.9, 0.7, 0.7)
	if kind != "crate":
		size = Vector3(0.35, 0.25, 0.35)
		color = Color(0.9, 0.9, 0.9)
	if kind == "weapon":
		var rarity: Dictionary = inventory.config.rarities[id.data.rarity]
		text = "%s [%s]" % [id.data.name, rarity.name]
		color = Color(rarity.color)
		size = Vector3(0.7, 0.15, 0.2)
	elif kind == "item":
		text = inventory.config.items[id].name
	elif kind == "ammo":
		text = "Munição %s x%d" % [id, amount]
		color = Color(0.8, 0.7, 0.2)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 80.0
	node.position = at + Vector3.UP * size.y / 2.0
	var label := Label3D.new()
	label.text = text
	label.position.y = 0.6
	label.font_size = 36
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 12.0
	node.add_child(label)
	add_child(node)
	pickups.append({"node": node, "kind": kind, "id": id, "amount": amount, "text": text})


func nearest(from: Vector3) -> Dictionary:
	var best := {}
	var distance := 2.0
	for pickup in pickups:
		var d: float = from.distance_to(pickup.node.position)
		if d < distance:
			best = pickup
			distance = d
	return best


func _remove(pickup: Dictionary) -> void:
	pickup.node.queue_free()
	pickups.erase(pickup)


func collect_ammo(inventory, from: Vector3) -> void:
	for pickup in pickups.duplicate():
		if pickup.kind == "ammo" and from.distance_to(pickup.node.position) < 1.5:
			var left: int = inventory.add_ammo(pickup.id, pickup.amount)
			if left == 0:
				_remove(pickup)
			else:
				pickup.amount = left


func interact(inventory, from: Vector3, current: int) -> void:
	var pickup := nearest(from)
	if pickup.is_empty() or pickup.kind == "ammo":
		return
	var at: Vector3 = pickup.node.position - Vector3.UP * (pickup.node.mesh.size.y / 2.0)
	if pickup.kind == "item":
		if inventory.add_item(pickup.id, 1) == 0:
			_remove(pickup)
		return
	_remove(pickup)
	if pickup.kind == "weapon":
		var old = inventory.add_weapon(pickup.id, current)
		if old:
			spawn(inventory, "weapon", at, old)
		return
	inventory.materials += 50
	var weapon = inventory.make_weapon(randi() % inventory.catalog.size(), _rarity())
	spawn(inventory, "weapon", at, weapon)
	var type: String = weapon.data.ammo
	spawn(inventory, "ammo", at + Vector3(1, 0, 0), type, int(inventory.config.ammo[type].pack))
	var items: Array = inventory.config.items.keys()
	spawn(inventory, "item", at + Vector3(-1, 0, 0), items.pick_random())


func _rarity() -> int:
	var roll := randf() * 100.0
	for i in 5:
		roll -= [45.0, 28.0, 16.0, 8.0, 3.0][i]
		if roll <= 0.0:
			return i
	return 0
