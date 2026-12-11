extends SceneTree
## godot --headless -s res://tests/controls_tests.gd


func _initialize() -> void:
	var touch = load("res://scripts/ui/touch_controls.gd").new()
	touch.size = Vector2(1280, 720)
	var before: Vector2 = touch.position_of("PULAR")
	touch.apply({"layout": {"PULAR": [-100.0, 0.0, 1.0]}, "opacity": 0.5})
	touch.selected = "PULAR"
	touch.resize_selected(5.0)
	var ok: bool = touch.position_of("PULAR").x == before.x - 100.0 and is_equal_approx(touch.scale_of("PULAR"), 1.6)
	print(("PASSOU " if ok else "FALHOU ") + "layout dos controles")
	touch.free()
	quit(0 if ok else 1)
