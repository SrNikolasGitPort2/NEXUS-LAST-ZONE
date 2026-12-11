extends SceneTree
## godot --headless -s res://tests/build_tests.gd

var failures := 0


func _initialize() -> void:
	run()


func run() -> void:
	var floor_body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	var collider := CollisionShape3D.new()
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	var player := CharacterBody3D.new()
	root.add_child(player)
	var builder = load("res://scripts/gameplay/builder.gd").new()
	builder.player = player
	builder.inventory = load("res://scripts/inventory/inventory.gd").new()
	root.add_child(builder)
	await physics_frame
	check(builder.place(), "constrói no chão")
	check(builder.inventory.materials == 80, "consome materiais")
	await physics_frame
	check(builder.problem() == "Espaço ocupado", "não sobrepõe")
	check(builder.built[0].take_hit(500), "destrói")
	builder.inventory.materials = 0
	check(builder.problem() == "Sem materiais", "exige materiais")
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("PASSOU " if ok else "FALHOU ") + name)
	if not ok:
		failures += 1
