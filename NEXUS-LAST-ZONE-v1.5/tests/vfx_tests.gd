extends SceneTree
## godot --headless -s res://tests/vfx_tests.gd


func _initialize() -> void:
	run()


func run() -> void:
	var fx = load("res://scripts/vfx/effects.gd").new()
	root.add_child(fx)
	await process_frame
	for kind in fx.KINDS:
		for i in 8:
			fx.spawn(kind, Vector3.ZERO)
	fx.flash(Vector3.ZERO, 3.0, Color.ORANGE, 0.1)
	for i in 10:
		await process_frame
	var synth: GDScript = load("res://scripts/audio/synth.gd")
	var ok: bool = fx.get_child_count() > 7 and synth.gunshot(1.0, 1.0, 0.3).data.size() > 1000
	ok = ok and synth.step(true).data.size() > 100 and synth.chirp().data.size() > 100
	print(("PASSOU " if ok else "FALHOU ") + "efeitos e sons")
	quit(0 if ok else 1)
