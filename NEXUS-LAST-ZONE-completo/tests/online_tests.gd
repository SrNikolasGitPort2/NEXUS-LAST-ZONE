extends SceneTree
## godot --headless -s res://tests/online_tests.gd


func _initialize() -> void:
	run()


func run() -> void:
	var game = load("res://scripts/multiplayer/online.gd").new()
	root.add_child(game)
	await process_frame
	var ok: bool = game.host(24999) == OK
	game.local_input = false
	var other: Dictionary = game.add_fighter(2)
	game.players[1].node.position = Vector3(0, 0.1, 4)
	other.node.position = Vector3(0, 0.1, -2)
	for i in 30:
		await physics_frame
	game.players[1].input = {"fire": true, "aim": Vector3(0, -0.05, -1)}
	for i in 30:
		await physics_frame
	ok = ok and other.health.shield < 50.0
	print(("PASSOU " if ok else "FALHOU ") + "anfitrião valida o dano")
	quit(0 if ok else 1)
