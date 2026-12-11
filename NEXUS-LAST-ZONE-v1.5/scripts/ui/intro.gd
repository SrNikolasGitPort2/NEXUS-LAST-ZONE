extends Control
## Abertura: marca do Sr Naiko e título do jogo. Toque para pular.

const Synth = preload("res://scripts/audio/synth.gd")
const NAME := "SR NAIKO"
const TITLE := "NEXUS: LAST ZONE"
const CYAN := Color(0.18, 0.61, 1.0)
const ORANGE := Color(1.0, 0.55, 0.1)
const END := 6.2

var t := 0.0
var _played := false
var _done := false
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sound.stream = Synth.sting()
	add_child(_sound)


func _process(delta: float) -> void:
	t += minf(delta, 0.05)
	if not _played and t >= 0.3:
		_played = true
		_sound.play()
	if t >= END:
		_finish()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


## Linha poligonal desenhada só até a fração dada do caminho.
func _partial(points: Array, fraction: float) -> PackedVector2Array:
	var result := PackedVector2Array([points[0]])
	var edges := fraction * (points.size() - 1)
	for i in points.size() - 1:
		var part := clampf(edges - i, 0.0, 1.0)
		if part <= 0.0:
			break
		result.append(points[i].lerp(points[i + 1], part))
	return result


func _glow(line: PackedVector2Array, color: Color, alpha: float) -> void:
	if line.size() < 2:
		return
	for pair in [[16.0, 0.08], [9.0, 0.16], [3.0, 1.0]]:
		draw_polyline(line, Color(color, float(pair[1]) * alpha), pair[0], true)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var center := size / 2.0
	var mark := center + Vector2(0, -80)
	var fade := 1.0 - clampf((t - 3.2) / 0.4, 0.0, 1.0)

	if fade > 0.0:
		var hexagon: Array = []
		for i in 7:
			hexagon.append(mark + Vector2.from_angle(TAU * i / 6.0 - PI / 2.0) * 86.0)
		_glow(_partial(hexagon, _ease((t - 0.5) / 0.9)), CYAN, fade)
		var letter: Array = [mark + Vector2(-28, 32), mark + Vector2(-28, -32), mark + Vector2(28, 32), mark + Vector2(28, -32)]
		_glow(_partial(letter, _ease((t - 1.0) / 0.5)), ORANGE, fade)
		if t > 1.4:
			var spread := _ease((t - 1.4) / 0.9)
			for i in 16:
				var way := Vector2.from_angle(TAU * i / 16.0)
				draw_line(mark + way * (90.0 + spread * 140.0), mark + way * (100.0 + spread * 260.0), Color(CYAN, (1.0 - spread) * 0.6 * fade), 2.0)
		var total := 0.0
		var spacing := lerpf(48.0, 14.0, _ease((t - 1.5) / 1.8))
		for ch in NAME:
			total += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x + spacing
		var x := center.x - total / 2.0
		for i in NAME.length():
			var alpha := clampf((t - 1.5 - i * 0.07) / 0.25, 0.0, 1.0) * fade
			var at := Vector2(x, center.y + 90.0 + 12.0 * (1.0 - alpha))
			var color := Color(1, 1, 1, alpha)
			draw_string(font, at, NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64, color)
			draw_string(font, at + Vector2(1.5, 0), NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64, color)
			x += font.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x + spacing
		draw_string(font, Vector2(0, center.y + 140.0), "APRESENTA", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(0.7, 0.75, 0.85, clampf((t - 2.7) / 0.4, 0.0, 1.0) * fade))

	var title := clampf((t - 3.8) / 0.6, 0.0, 1.0)
	if title > 0.0:
		draw_string(font, Vector2(0, center.y + 20.0), TITLE, HORIZONTAL_ALIGNMENT_CENTER, size.x, 58, Color(1, 1, 1, title))
		var wide := _ease((t - 4.0) / 0.6) * 360.0
		draw_line(center + Vector2(-wide / 2.0, 50), center + Vector2(wide / 2.0, 50), Color(ORANGE, title), 4.0)
	if t >= 1.4:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(1.0 - (t - 1.4) * 3.0, 0.0, 1.0) * 0.5))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf((t - 5.7) / 0.5, 0.0, 1.0)))
