extends "res://scripts/gameplay/island_match.gd"
## Partida: salto, zona, bots, vitória e resultados.

const Bot = preload("res://scripts/ai/bot.gd")
const Zone = preload("res://scripts/gameplay/zone.gd")
const MatchHud = preload("res://scripts/ui/match_hud.gd")

var zone := Zone.new()
var fighters: Array = []
var kills := 0
var in_ship := true
var over := false
var _ring := MeshInstance3D.new()
var _course := Vector3.ZERO
var _tick := 0.0


func _spawn_dummies() -> void:
	pass


func _ready() -> void:
	super()
	combat.can_respawn = false
	combat.set_physics_process(false)
	player.set_physics_process(false)
	player.visible = false
	_course = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	player.position = -_course * 220.0 + Vector3.UP * 90.0
	rig.yaw = atan2(-_course.x, -_course.z)
	rig.look(Vector2.ZERO)
	touch.jump_pressed.connect(_jump)
	var wall := CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 120.0
	wall.cap_top = false
	wall.cap_bottom = false
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.5, 1.0, 0.25)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material = material
	_ring.mesh = wall
	add_child(_ring)
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := MatchHud.new()
	hud.game = self
	layer.add_child(hud)
	fighters = [player]
	_spawn_bots.call_deferred()


func _spawn_bots() -> void:
	await get_tree().physics_frame
	var total := int(ConfigService.value_of("match", "max_players", 16))
	var places: Array = island.PLACES.values()
	for i in total - 1:
		var bot := Bot.new()
		bot.game = self
		bot.stats = player.stats
		bot.team = 0 if i < GameState.team_size - 1 else 1 + int((i - GameState.team_size + 1) / float(GameState.team_size))
		bot.title = "ALIADO (BOT)" if bot.team == 0 else "BOT %d" % (i + 1)
		bot.gun = combat.inventory.catalog[0]
		var p := Vector2.ZERO
		for attempt in 10:
			p = places[i % 5][0] + Vector2.from_angle(randf() * TAU) * randf_range(18.0, 38.0)
			var y: float = island.ground(p.x, p.y)
			var hit := combat.cast(Vector3(p.x, 80, p.y), Vector3(p.x, -5, p.y))
			if y > 0.0 and not hit.is_empty() and hit.position.y < y + 0.5:
				break
		bot.position = Vector3(p.x, island.ground(p.x, p.y) + 0.5, p.y)
		bot.died.connect(_on_bot_died.bind(bot))
		add_child(bot)
		fighters.append(bot)


func combat_ray(from_who: CollisionObject3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, [from_who.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)


func team_of(who) -> int:
	return 0 if who == player else who.team


func is_alive(who) -> bool:
	if who == player:
		return not combat.dead and not in_ship
	return who.alive


func alive_count() -> int:
	var count := 0 if combat.dead else 1
	for i in range(1, fighters.size()):
		if fighters[i].alive:
			count += 1
	return count


func _jump() -> void:
	if not in_ship:
		return
	in_ship = false
	player.visible = true
	player.glide = true
	player.set_physics_process(true)


func _on_bot_died(by_player: bool, bot) -> void:
	if by_player:
		kills += 1
		combat.inventory.materials += 30
	combat.loot.spawn(combat.inventory, "weapon", bot.position, combat.inventory.make_weapon(randi() % 7, randi() % 3))


func _physics_process(delta: float) -> void:
	if over:
		return
	super(delta)
	if in_ship:
		player.position += _course * 28.0 * delta
		if Input.is_physical_key_pressed(KEY_SPACE) or player.position.dot(_course) > 220.0:
			_jump()
	elif player.glide and player.is_on_floor():
		player.glide = false
		combat.set_physics_process(true)
	var closing := zone.shrinking
	zone.update(delta)
	if zone.shrinking and not closing:
		get_tree().call_group("feedback", "play", "alert")
	_ring.position = Vector3(zone.center.x, 20, zone.center.y)
	_ring.scale = Vector3(maxf(zone.radius, 0.1), 1, maxf(zone.radius, 0.1))
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		if not in_ship and zone.outside(player.position):
			combat.hurt(zone.damage_per_second())
		for i in range(1, fighters.size()):
			if zone.outside(fighters[i].position):
				fighters[i].take_hit(zone.damage_per_second(), -1, false)
	if fighters.size() > 1:
		var enemies := fighters.slice(1).filter(func(b) -> bool: return b.alive and b.team != 0)
		if combat.dead or enemies.is_empty():
			_finish(not combat.dead)


func _finish(won: bool) -> void:
	over = true
	get_tree().call_group("feedback", "play", "win" if won else "lose")
	touch.set_enabled(false)
	combat.set_physics_process(false)
	player.set_physics_process(false)
	for i in range(1, fighters.size()):
		fighters[i].set_physics_process(false)
	GameState.change_to(GameState.State.RESULTS)
	var data := SaveService.load_data()
	data.matches = int(data.matches) + 1
	data.wins = int(data.wins) + int(won)
	data.xp = int(data.xp) + 50 + kills * 20 + (200 if won else 0)
	data.level = 1 + int(data.xp / 500.0)
	SaveService.save_data(data)

	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var box := VBoxContainer.new()
	layer.add_child(box)
	var label := Label.new()
	label.text = "%s\nAbates: %d\nNível %d | Vitórias %d/%d" % ["VITÓRIA!" if won else "ELIMINADO", kills, data.level, data.wins, data.matches]
	label.add_theme_font_size_override("font_size", 40)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	for option in ["JOGAR DE NOVO", "MENU"]:
		var button := Button.new()
		button.text = option
		button.custom_minimum_size = Vector2(360, 80)
		button.pressed.connect(_again if option == "JOGAR DE NOVO" else _exit)
		box.add_child(button)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _again() -> void:
	GameState.change_to(GameState.State.LOBBY)
	GameState.change_to(GameState.State.MATCH)
	get_tree().reload_current_scene()
