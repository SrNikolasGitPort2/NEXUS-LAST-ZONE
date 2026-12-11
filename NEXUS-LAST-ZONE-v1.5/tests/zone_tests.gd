extends SceneTree
## godot --headless -s res://tests/zone_tests.gd


func _initialize() -> void:
	var zone = load("res://scripts/gameplay/zone.gd").new()
	var inside: bool = zone.next_center.distance_to(zone.center) <= zone.radius - zone.next_radius
	for i in 4000:
		zone.update(0.1)
	var ok: bool = inside and zone.radius == 0.0
	print(("PASSOU " if ok else "FALHOU ") + "zona encolhe até o fim")
	quit(0 if ok else 1)
