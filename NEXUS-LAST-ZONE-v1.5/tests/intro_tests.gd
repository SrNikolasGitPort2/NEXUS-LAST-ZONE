extends SceneTree
## godot --headless -s res://tests/intro_tests.gd


func _initialize() -> void:
	run()


func run() -> void:
	var intro = load("res://scripts/ui/intro.gd").new()
	intro.size = Vector2(1280, 720)
	root.add_child(intro)
	for i in 5:
		await process_frame
	intro.t = 3.0
	intro.queue_redraw()
	await process_frame
	intro.t = 4.5
	await process_frame
	var ok: bool = intro.t > 4.5 and not intro._done
	print(("PASSOU " if ok else "FALHOU ") + "abertura desenha sem erros")
	quit(0 if ok else 1)
