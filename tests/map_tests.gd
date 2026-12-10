extends SceneTree
## godot --headless -s res://tests/map_tests.gd

var failures := 0


func _initialize() -> void:
	var island = load("res://scripts/map/island.gd").new()
	root.add_child(island)
	await process_frame
	check(island.ground(-130, -150) > 30.0, "montanha alta")
	check(island.ground(290, 290) < island.WATER, "borda submersa")
	check(absf(island.ground(0, 0) - 2.0) < 0.1, "cidade plana")
	check(island.loot_points.size() >= 25, "pontos de loot")
	check(island.region_at(Vector3(140, 2, 40)) == "Distrito Forja", "nome da região")
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("PASSOU " if ok else "FALHOU ") + name)
	if not ok:
		failures += 1
