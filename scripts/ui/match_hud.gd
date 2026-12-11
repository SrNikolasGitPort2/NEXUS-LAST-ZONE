extends Control
## Mini-mapa, zona, vivos e abates.

var game


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _map(p: Vector2) -> Vector2:
	return Vector2(100, 240) + p.clamp(Vector2(-300, -300), Vector2(300, 300)) * (80.0 / 300.0)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var zone = game.zone
	draw_rect(Rect2(20, 160, 160, 160), Color(0.1, 0.3, 0.2, 0.6))
	draw_arc(_map(zone.center), zone.radius * 80.0 / 300.0, 0, TAU, 48, Color(0.3, 0.6, 1), 2.0)
	draw_arc(_map(zone.next_center), zone.next_radius * 80.0 / 300.0, 0, TAU, 48, Color.WHITE, 1.0)
	var at := _map(Vector2(game.player.position.x, game.player.position.z))
	draw_circle(at, 4.0, Color.YELLOW)
	draw_line(at, at + Vector2.UP.rotated(-game.rig.yaw) * 12.0, Color.YELLOW, 2.0)
	var state := "Zona fechando" if zone.shrinking else "Zona fecha em %d s" % ceili(zone.time)
	if zone.outside(game.player.position):
		state = "VOCÊ ESTÁ FORA DA ZONA!"
	if game.in_ship:
		state = "Toque em PULAR para saltar"
	draw_string(font, Vector2(size.x / 2.0 - 250, 68), "Vivos: %d | Abates: %d | %s" % [game.alive_count(), game.kills, state], HORIZONTAL_ALIGNMENT_CENTER, 500, 20)
