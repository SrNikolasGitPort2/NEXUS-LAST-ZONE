extends Control
## Controles de toque, com posição, tamanho e opacidade ajustáveis.

signal jump_pressed
signal camera_pressed
signal exit_pressed
signal reload_pressed
signal weapon_pressed
signal action(what: String)
signal looked(delta: Vector2)

const RADIUS := 110.0
const STICK := "ANALÓGICO"

var move := Vector2.ZERO
var sprint := false
var crouch := false
var aim := false
var firing := false
var layout := {}  # nome: [desvio x, desvio y, escala]
var opacity := 1.0
var editing := false
var selected := ""
var _dragging := false
var _fire_id := -1
var _stick_id := -1
var _look_id := -1
var _origin := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func apply(data: Dictionary) -> void:
	layout = data.get("layout", {}).duplicate(true)
	opacity = float(data.get("opacity", 1.0))
	queue_redraw()


func set_enabled(on: bool) -> void:
	visible = on
	set_process_input(on)
	move = Vector2.ZERO
	firing = false
	_stick_id = -1
	_look_id = -1
	_fire_id = -1
	queue_redraw()


## Posições padrão presas às bordas, para servir a qualquer proporção de tela.
func _defaults() -> Dictionary:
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
		STICK: Vector2(190, size.y - 190),
	}


func scale_of(label: String) -> float:
	return float(layout[label][2]) if layout.has(label) else 1.0


func position_of(label: String) -> Vector2:
	var at: Vector2 = _defaults()[label]
	if layout.has(label):
		at += Vector2(layout[label][0], layout[label][1])
	return at.clamp(Vector2.ZERO, size)


func _change(label: String, offset: Vector2, grow: float) -> void:
	var item: Array = layout.get(label, [0.0, 0.0, 1.0])
	layout[label] = [item[0] + offset.x, item[1] + offset.y, clampf(item[2] + grow, 0.6, 1.6)]
	queue_redraw()


func resize_selected(grow: float) -> void:
	if selected != "":
		_change(selected, Vector2.ZERO, grow)


func _button_at(at: Vector2) -> String:
	for label in _defaults():
		if label != STICK and at.distance_to(position_of(label)) < 75.0 * scale_of(label):
			return label
	return ""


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
		if editing:
			if _dragging:
				_change(selected, event.relative, 0.0)
		elif event.index == _stick_id:
			move = ((event.position - _origin) / (RADIUS * scale_of(STICK))).limit_length(1.0)
			queue_redraw()
		elif event.index == _look_id or event.index == _fire_id:
			looked.emit(event.relative)


func _press(index: int, at: Vector2) -> void:
	var label := _button_at(at)
	var on_stick := at.distance_to(position_of(STICK)) < RADIUS * scale_of(STICK) * 1.3
	if editing:
		# Só arrasta se o dedo começou sobre o controle.
		_dragging = label != "" or on_stick
		# Toques no meio da tela pertencem à barra de edição e mantêm a seleção.
		if label != "":
			selected = label
		elif on_stick:
			selected = STICK
		elif Rect2(size * 0.2, size * 0.6).has_point(at) == false:
			selected = ""
		return
	match label:
		"":
			if on_stick or at.x < size.x * 0.45:
				_stick_id = index
				_origin = at
			else:
				_look_id = index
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


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for label in _defaults():
		if label == STICK:
			continue
		var at := position_of(label)
		var size_factor := scale_of(label)
		var active: bool = (label == "CORRER" and sprint) or (label == "AGACHAR" and crouch) or (label == "MIRAR" and aim) or (label == "ATIRAR" and firing) or (editing and label == selected)
		var color := Color(1, 0.55, 0.1, 0.7) if active else Color(0, 0, 0, 0.35)
		color.a *= opacity
		draw_circle(at, 65.0 * size_factor, color)
		draw_string(font, at + Vector2(-65, 7), label, HORIZONTAL_ALIGNMENT_CENTER, 130, int(20 * size_factor), Color(1, 1, 1, maxf(opacity, 0.4)))
	var radius := RADIUS * scale_of(STICK)
	var center := _origin if _stick_id >= 0 else position_of(STICK)
	var base := Color(1, 0.55, 0.1, 0.5) if editing and selected == STICK else Color(0, 0, 0, 0.25)
	base.a *= opacity
	draw_circle(center, radius, base)
	draw_circle(center + move * radius, 45.0 * scale_of(STICK), Color(1, 1, 1, 0.5 * opacity))
