extends Control
## Mira, vida, escudo, munição e avisos.

var combat: Node
var builder: Node
var show_fps := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var middle := size / 2.0
	var color := Color(1, 0.2, 0.2) if combat.hit_time > 0.0 else Color.WHITE
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(middle + way * 6.0, middle + way * 18.0, color, 2.0)
	if combat.hurt_time > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0, 0, 0.2))
		if combat.hurt_from != Vector3.INF:
			var way: Vector3 = (combat.hurt_from - combat.player.position).rotated(Vector3.UP, -combat.rig.yaw)
			var angle := Vector2(way.x, way.z).angle()
			draw_arc(middle, 120.0, angle - 0.35, angle + 0.35, 12, Color(1, 0.2, 0.1), 10.0)
	var left := Vector2(middle.x - 150, size.y - 80)
	draw_rect(Rect2(left, Vector2(combat.health.shield * 3.0, 14)), Color(0.3, 0.6, 1))
	draw_rect(Rect2(left + Vector2(0, 20), Vector2(combat.health.health * 3.0, 20)), Color(0.3, 0.85, 0.35))
	var weapon = combat.current()
	var text := "%s  %d / %d" % [weapon.data.name, weapon.ammo, weapon.reserve]
	if weapon.reloading > 0.0:
		text = "RECARREGANDO..."
	if combat.dead:
		text = "ELIMINADO! Voltando..."
	var bag = combat.inventory
	var near: Dictionary = combat.loot.nearest(combat.player.position)
	if not near.is_empty():
		draw_string(font, middle + Vector2(-300, 80), "PEGAR: " + near.text, HORIZONTAL_ALIGNMENT_CENTER, 600, 24)
	if combat.using != "":
		text = "Usando %s... %.1f s" % [bag.config.items[combat.using].name, combat.use_time]
	var extra := "Arma %d/%d | Bandagem %d | Kit %d | Escudo %d | Granada %d" % [combat.index + 1, bag.weapons.size(),
		bag.counts.get("bandage", 0), bag.counts.get("medkit", 0), bag.counts.get("potion", 0), bag.counts.get("grenade", 0)]
	draw_string(font, Vector2(middle.x - 300, size.y - 14), extra, HORIZONTAL_ALIGNMENT_CENTER, 600, 18)
	draw_string(font, Vector2(middle.x - 250, size.y - 100), text, HORIZONTAL_ALIGNMENT_CENTER, 500, 24,
		Color(bag.config.rarities[weapon.data.rarity].color))
	var status := "Materiais: %d" % bag.materials
	if builder.active:
		var reason: String = builder.problem()
		status = "CONSTRUÇÃO: %s (%d) | %s | %s" % [builder.piece().name, builder.piece().cost, status, reason if reason != "" else "ATIRAR constrói, ARMA troca"]
	draw_string(font, Vector2(middle.x - 350, 110), status, HORIZONTAL_ALIGNMENT_CENTER, 700, 20)
	if show_fps:
		draw_string(font, Vector2(20, 350), "FPS: %d" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
