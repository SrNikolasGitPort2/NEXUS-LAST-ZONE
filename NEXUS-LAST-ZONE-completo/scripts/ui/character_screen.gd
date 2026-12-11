extends Node3D
## Escolha de personagem e acessório, com prévia 3D.

const Progress = preload("res://scripts/progression/progress.gd")
const Appearance = preload("res://scripts/character/appearance.gd")
const Visual = preload("res://scripts/character/character_visual.gd")

var data: Dictionary
var preview: Node3D
var _character := Button.new()
var _accessory := Button.new()
var _turn := PI


func _ready() -> void:
	data = SaveService.load_data()
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.1, 3.0)
	add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 20, 0)
	add_child(light)
	var layer := CanvasLayer.new()
	add_child(layer)
	var row := HBoxContainer.new()
	layer.add_child(row)
	var back := Button.new()
	back.text = "VOLTAR"
	for button in [_character, _accessory, back]:
		button.custom_minimum_size = Vector2(280, 80)
		button.add_theme_font_size_override("font_size", 30)
		row.add_child(button)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	_character.pressed.connect(_cycle.bind("character"))
	_accessory.pressed.connect(_cycle.bind("accessory"))
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn"))
	_rebuild()


func _cycle(key: String) -> void:
	var list: Array = Appearance.catalog()["characters" if key == "character" else "accessories"]
	data[key] = (int(data[key]) + 1) % list.size()
	while key == "character" and not Progress.owns(data, list[data[key]]):
		data[key] = (data[key] + 1) % list.size()
	SaveService.save_data(data)
	_rebuild()


func _rebuild() -> void:
	if preview:
		preview.queue_free()
	var look := Appearance.look(int(data.character), int(data.accessory))
	var visual := Visual.new()
	visual.look = look
	add_child(visual)
	preview = visual
	_character.text = look.name
	_accessory.text = look.accessory


func _process(delta: float) -> void:
	_turn += delta * 0.7
	preview.rotation.y = _turn
	preview.animate(delta, Vector3.ZERO, true, false)
