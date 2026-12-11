extends Node3D
## Monta o campo de treino e liga os controles ao personagem.

const Player = preload("res://scripts/character/player.gd")
const Rig = preload("res://scripts/character/camera_rig.gd")
const Level = preload("res://scripts/map/test_level.gd")
const Bag = preload("res://scripts/ui/inventory_ui.gd")
const Builder = preload("res://scripts/gameplay/builder.gd")
const Appearance = preload("res://scripts/character/appearance.gd")
const Feedback = preload("res://scripts/vfx/feedback.gd")
const Graphics = preload("res://scripts/config/graphics.gd")
const Adaptive = preload("res://scripts/config/adaptive.gd")
const Combat = preload("res://scripts/weapons/combat.gd")
const Hud = preload("res://scripts/ui/combat_hud.gd")
const Dummy = preload("res://scripts/gameplay/dummy.gd")
const Touch = preload("res://scripts/ui/touch_controls.gd")

var player := Player.new()
var rig := Rig.new()
var touch := Touch.new()
var combat := Combat.new()
var bag := Bag.new()
var builder := Builder.new()
var spawn := Vector3.ZERO
var _mouse_fire := false
var _key_aim := false


func _ready() -> void:
	add_child(_make_level())
	spawn = _spawn_point()
	player.stats = ConfigService.data.get("player", {})
	player.position = spawn
	var saved := SaveService.load_data()
	player.visual.look = Appearance.look(int(saved.character), int(saved.accessory))
	add_child(player)
	add_child(rig)
	rig.sensitivity = float(SaveService.load_data().sensitivity)
	rig.aim_sensitivity = float(SaveService.load_data().aim_sensitivity)
	rig.arm.add_excluded_object(player.get_rid())
	rig.look(Vector2.ZERO)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(touch)
	touch.apply(SaveService.load_data())
	combat.player = player
	combat.rig = rig
	combat.spawn_point = spawn
	add_child(combat)
	builder.player = player
	builder.inventory = combat.inventory
	add_child(builder)
	var feedback := Feedback.new()
	feedback.player = player
	feedback.combat = combat
	feedback.builder = builder
	feedback.rig = rig
	add_child(feedback)
	var hud := Hud.new()
	hud.builder = builder
	hud.combat = combat
	layer.add_child(hud)
	_spawn_dummies()
	touch.reload_pressed.connect(combat.reload)
	touch.weapon_pressed.connect(_next)
	bag.combat = combat
	layer.add_child(bag)
	touch.action.connect(_action)
	bag.closed.connect(touch.set_enabled.bind(true))
	_spawn_loot()
	Graphics.apply(get_tree(), int(SaveService.load_data().graphics))
	if SaveService.load_data().auto_scale:
		var adaptive := Adaptive.new()
		adaptive.maximum = Graphics.SCALE[int(SaveService.load_data().graphics)]
		adaptive.target = float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
		add_child(adaptive)
	hud.show_fps = SaveService.load_data().show_fps
	touch.looked.connect(rig.look)
	touch.jump_pressed.connect(func() -> void: player.wants_jump = true)
	touch.camera_pressed.connect(rig.cycle_distance)
	touch.exit_pressed.connect(_exit)


func _make_level() -> Node3D:
	return Level.new()


func _spawn_point() -> Vector3:
	return Vector3(0, 0.2, 4)


func _spawn_dummies() -> void:
	for at in [Vector3(0, 0, -12), Vector3(4, 0, -20), Vector3(-4, 0, -26)]:
		_dummy(at, false)
	_dummy(Vector3(16, 0, 8), true)


func _dummy(at: Vector3, hostile: bool) -> void:
	var dummy := Dummy.new()
	dummy.position = at
	if hostile:
		dummy.target = player
		dummy.attacked.connect(combat.hurt)
	add_child(dummy)


func _spawn_loot() -> void:
	var inventory := combat.inventory
	var loot := combat.loot
	for i in inventory.catalog.size():
		var at := Vector3(-9 + i * 3, 0, -3)
		var type: String = inventory.catalog[i].ammo
		loot.spawn(inventory, "weapon", at, inventory.make_weapon(i, i % 5))
		loot.spawn(inventory, "ammo", at + Vector3(0, 0, 1.5), type, int(inventory.config.ammo[type].pack))
	var ids: Array = inventory.config.items.keys()
	for i in ids.size():
		loot.spawn(inventory, "item", Vector3(3 + i * 1.5, 0, 6), ids[i])
	for at in [Vector3(-5, 0, 7), Vector3(10, 0, -14), Vector3(-12, 0, -16)]:
		loot.spawn(inventory, "crate", at)


func _next() -> void:
	if builder.active:
		builder.next_piece()
	else:
		combat.next_weapon()


func _action(label: String) -> void:
	match label:
		"CONSTRUIR": builder.active = not builder.active and combat.is_physics_processing()
		"PEGAR": combat.interact()
		"CURAR": combat.quick_heal()
		"GRANADA": combat.throw_grenade()
		"MOCHILA":
			if bag.visible:
				bag.hide()
				touch.set_enabled(true)
			else:
				touch.set_enabled(false)
				_mouse_fire = false
				bag.open()


func _process(_delta: float) -> void:
	rig.position = player.position + Vector3(0, 1.1 if player.crouched else 1.6, 0)


func _physics_process(_delta: float) -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	player.move_input = touch.move if keys == Vector2.ZERO else keys
	player.look_yaw = rig.yaw
	player.wants_sprint = touch.sprint or Input.is_physical_key_pressed(KEY_SHIFT)
	player.wants_crouch = touch.crouch or Input.is_physical_key_pressed(KEY_CTRL)
	var pressing: bool = touch.firing or _mouse_fire
	builder.inventory = combat.inventory
	builder.yaw = rig.yaw
	if combat.dead or not combat.is_physics_processing():
		builder.active = false
	builder.update(pressing)
	combat.trigger = pressing and not builder.active
	combat.aiming = touch.aim or _key_aim
	if combat.dead:
		player.move_input = Vector2.ZERO
		player.wants_jump = false
		player.wants_sprint = false
	if player.position.y < -10.0:
		player.position = spawn + Vector3.UP


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_fire = event.pressed
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		rig.look(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			player.wants_jump = true
		elif event.physical_keycode == KEY_R:
			combat.reload()
		elif event.physical_keycode == KEY_E:
			_next()
		elif event.physical_keycode == KEY_B:
			_action("CONSTRUIR")
		elif event.physical_keycode == KEY_Q:
			_key_aim = not _key_aim
		elif event.physical_keycode in [KEY_F, KEY_TAB, KEY_H, KEY_G]:
			_action({KEY_F: "PEGAR", KEY_TAB: "MOCHILA", KEY_H: "CURAR", KEY_G: "GRANADA"}[event.physical_keycode])
		elif event.physical_keycode == KEY_ESCAPE:
			_exit()


func _exit() -> void:
	GameState.change_to(GameState.State.RESULTS)
	GameState.change_to(GameState.State.MENU)
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
