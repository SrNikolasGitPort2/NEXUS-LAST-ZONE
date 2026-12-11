extends Control
## Arraste os controles; ajuste tamanho e opacidade.

const Touch = preload("res://scripts/ui/touch_controls.gd")

var touch := Touch.new()
var data: Dictionary


func _ready() -> void:
	data = SaveService.load_data()
	touch.editing = true
	add_child(touch)
	touch.apply(data)
	var bar := HBoxContainer.new()
	add_child(bar)
	_button(bar, "Menor", func() -> void: touch.resize_selected(-0.1))
	_button(bar, "Maior", func() -> void: touch.resize_selected(0.1))
	_button(bar, "Opacidade", func() -> void:
		touch.opacity = 0.3 if touch.opacity >= 1.0 else minf(touch.opacity + 0.175, 1.0)
		touch.queue_redraw())
	_button(bar, "Padrão", func() -> void:
		touch.layout = {}
		touch.opacity = 1.0
		touch.queue_redraw())
	_button(bar, "Salvar e sair", _save)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 80)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(action)
	parent.add_child(button)


func _save() -> void:
	data.layout = touch.layout
	data.opacity = touch.opacity
	SaveService.save_data(data)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
