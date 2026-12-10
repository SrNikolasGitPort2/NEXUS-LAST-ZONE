extends "res://scripts/gameplay/training.gd"
## Exploração livre da ilha.

const Island = preload("res://scripts/map/island.gd")

var island := Island.new()
var _safe := Vector3.ZERO
var _region := Label.new()


func _ready() -> void:
	super()
	rig.camera.far = 450.0
	var layer := CanvasLayer.new()
	add_child(layer)
	_region.add_theme_font_size_override("font_size", 28)
	layer.add_child(_region)
	_safe = spawn


func _make_level() -> Node3D:
	return island


func _spawn_point() -> Vector3:
	return Vector3(0, island.ground(0, 56) + 0.3, 56)


func _spawn_dummies() -> void:
	for p in [Vector2(52, -132), Vector2(68, -132), Vector2(145, 60), Vector2(-120, 85)]:
		_dummy(Vector3(p.x, island.ground(p.x, p.y), p.y), p.y < 0.0)


func _spawn_loot() -> void:
	var inventory := combat.inventory
	for i in island.loot_points.size():
		var at: Vector3 = island.loot_points[i]
		if i % 5 == 4:
			combat.loot.spawn(inventory, "crate", at)
			continue
		var weapon := inventory.make_weapon(randi() % inventory.catalog.size(), randi() % 3)
		var type: String = weapon.data.ammo
		combat.loot.spawn(inventory, "weapon", at, weapon)
		combat.loot.spawn(inventory, "ammo", at + Vector3(1.2, 0, 0), type, int(inventory.config.ammo[type].pack))
		combat.loot.spawn(inventory, "item", at + Vector3(0, 0, 1.2), inventory.config.items.keys().pick_random())


func _physics_process(delta: float) -> void:
	super(delta)
	if player.is_on_floor() and player.position.y > -1.2:
		_safe = player.position
	elif player.position.y < -2.4:
		player.position = _safe
		player.velocity = Vector3.ZERO
	_region.text = island.region_at(player.position)
	_region.position = Vector2((get_viewport().get_visible_rect().size.x - _region.size.x) / 2.0, 24)
