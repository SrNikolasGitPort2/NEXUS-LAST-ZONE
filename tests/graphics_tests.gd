extends SceneTree
## godot --headless -s res://tests/graphics_tests.gd


func _initialize() -> void:
	run()


func run() -> void:
	var sun := DirectionalLight3D.new()
	sun.add_to_group("sun")
	root.add_child(sun)
	await process_frame
	var graphics: GDScript = load("res://scripts/config/graphics.gd")
	graphics.apply(self, 0)
	var low: bool = not sun.shadow_enabled and is_equal_approx(root.scaling_3d_scale, 0.6)
	graphics.apply(self, 3)
	var ok: bool = low and sun.shadow_enabled
	print(("PASSOU " if ok else "FALHOU ") + "perfis gráficos")
	quit(0 if ok else 1)
