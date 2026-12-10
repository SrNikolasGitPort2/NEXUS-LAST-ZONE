extends Control
## Analógico à esquerda, câmera arrastando à direita, botões de ação.

signal jump_pressed
signal camera_pressed
signal exit_pressed
signal reload_pressed
signal weapon_pressed
signal action(what: String)
signal looked(delta: Vector2)

const RADIUS := 110.0

var move := Vector2.ZERO
var sprint := false
var crouch := false
var aim := false
var firing := false
var _fire_id := -1
var _stick_id := -1
var _look_id := -1
var _origin := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_enabled(on: bool) -> void:
	visible = on
	set_process_input(on)
	move = Vector2.ZERO
	firing = false
	_stick_id = -1
	_look_id = -1
	_fire_id = -1
	queue_redraw()


func _buttons() -> Dictionary:
	return {
		"ATIRAR": Vector2(size.x - 310, size.y - 250),
		"MIRAR": Vector2(size.x - 120, size.y - 480),
		"RECARGA": Vector2(size.x - 480, size.y - 110),
		"ARMA": Vector2(size.x - 270, 80),
		"PEGAR": Vector2(size.x - 480, size.y - 290),
		"MOCHILA": Vector2(size.x - 450, 80),
		"CURAR": Vector2(270, 80),
		"GRANADA": Vector2(450, 80),
		"CONSTRUIR": Vector2(size.x - 300, size.y - 440),
		"PULAR": Vector2(size.x - 140, size.y - 150),
		"AGACHAR": Vector2(size.x - 300, size.y - 90),
		"CORRER": Vector2(size.x - 120, size.y - 320),
		"CÂMERA": Vector2(size.x - 90, 80),
		"SAIR": Vector2(90, 80),
	}


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			if event.index == _stick_id:
				_stick_id = -1
				move = Vector2.ZERO
			if event.index == _fire_id:
				_fire_id = -1
				firing = false
			if event.index == _look_id:
				_look_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			move = ((event.position - _origin) / RADIUS).limit_length(1.0)
			queue_redraw()
		elif event.index == _look_id or event.index == _fire_id:
			looked.emit(event.relative)


func _press(index: int, at: Vector2) -> void:
	var buttons := _buttons()
	for label in buttons:
		if at.distance_to(buttons[label]) < 75.0:
			match label:
				"ATIRAR":
					_fire_id = index
					firing = true
				"MIRAR": aim = not aim
				"RECARGA": reload_pressed.emit()
				"ARMA": weapon_pressed.emit()
				"PEGAR", "MOCHILA", "CURAR", "GRANADA", "CONSTRUIR": action.emit(label)
				"PULAR": jump_pressed.emit()
				"AGACHAR": crouch = not crouch
				"CORRER": sprint = not sprint
				"CÂMERA": camera_pressed.emit()
				"SAIR": exit_pressed.emit()
			return
	if at.x < size.x * 0.45:
		_stick_id = index
		_origin = at
	else:
		_look_id = index


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var buttons := _buttons()
	for label in buttons:
		var active: bool = (label == "CORRER" and sprint) or (label == "AGACHAR" and crouch) or (label == "MIRAR" and aim) or (label == "ATIRAR" and firing)
		draw_circle(buttons[label], 65.0, Color(1, 0.55, 0.1, 0.7) if active else Color(0, 0, 0, 0.35))
		draw_string(font, buttons[label] + Vector2(-65, 7), label, HORIZONTAL_ALIGNMENT_CENTER, 130, 20)
	var center := _origin if _stick_id >= 0 else Vector2(190, size.y - 190)
	draw_circle(center, RADIUS, Color(0, 0, 0, 0.25))
	draw_circle(center + move * RADIUS, 45.0, Color(1, 1, 1, 0.5))
