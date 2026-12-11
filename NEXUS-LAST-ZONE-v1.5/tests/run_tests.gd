extends SceneTree
## godot --headless -s res://tests/run_tests.gd

var failures := 0


func _initialize() -> void:
	run()


func run() -> void:
	var state: Node = load("res://scripts/core/game_state.gd").new()
	check(not state.change_to(state.State.MATCH), "bloqueia BOOT -> MATCH")
	check(state.change_to(state.State.MENU), "permite BOOT -> MENU")

	var config: Node = load("res://scripts/config/config_service.gd").new()
	check(config.load_file("res://data/balance.json"), "carrega balance.json")
	check(config.value_of("player", "max_health") == 100.0, "lê max_health")

	var save: Node = load("res://scripts/save/save_service.gd").new()
	save.path = "user://test_save.json"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save.path + suffix)
	check(save.load_data().level == 1, "usa padrões sem arquivo")
	var data: Dictionary = save.defaults()
	data.level = 7
	check(save.save_data(data) and save.save_data(data), "salva duas vezes")
	check(save.load_data().level == 7, "recupera o que salvou")
	FileAccess.open(save.path, FileAccess.WRITE).store_string("{quebrado")
	check(save.load_data().level == 7, "usa o backup se o save corromper")

	for node in [state, config, save]:
		node.free()
	await test_movement()
	print("FALHAS: %d" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("PASSOU " if ok else "FALHOU ") + name)
	if not ok:
		failures += 1


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func test_movement() -> void:
	var floor_body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 1, 50)
	var collider := CollisionShape3D.new()
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	var player: CharacterBody3D = load("res://scripts/character/player.gd").new()
	player.position.y = 0.5
	root.add_child(player)
	await frames(60)
	check(player.is_on_floor(), "personagem aterrissa")
	player.move_input = Vector2(0, -1)
	await frames(60)
	check(player.position.z < -3.0, "anda para a frente")
	player.move_input = Vector2.ZERO
	await frames(30)
	player.wants_jump = true
	await frames(10)
	check(player.position.y > 0.3, "pula")
	await frames(90)
	player.wants_crouch = true
	await frames(5)
	check(player.crouched, "agacha")
	var roof := floor_body.duplicate()
	roof.position = player.position + Vector3(0, 1.9, 0)
	root.add_child(roof)
	await frames(5)
	player.wants_crouch = false
	await frames(5)
	check(player.crouched, "não levanta sob teto baixo")
	roof.free()
	await frames(5)
	check(not player.crouched, "levanta com espaço livre")
	player.free()
	floor_body.free()
