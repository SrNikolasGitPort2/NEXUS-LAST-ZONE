extends SceneTree
## godot --headless -s res://tests/character_tests.gd


func _initialize() -> void:
	var appearance: GDScript = load("res://scripts/character/appearance.gd")
	var look: Dictionary = appearance.look(11, 6)
	var visual = load("res://scripts/character/character_visual.gd").new()
	visual.look = look
	root.add_child(visual)
	var ok: bool = look.name == "Rocha" and look.accessory == "Capacete"
	print(("PASSOU " if ok else "FALHOU ") + "catálogo de personagens")
	quit(0 if ok else 1)
