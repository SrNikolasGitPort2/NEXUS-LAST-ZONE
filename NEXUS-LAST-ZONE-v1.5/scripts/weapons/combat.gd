extends Node3D
## Disparo, acerto, dano, efeitos e eliminação do jogador.

const Weapon = preload("res://scripts/weapons/weapon.gd")
const Inventory = preload("res://scripts/inventory/inventory.gd")
const Loot = preload("res://scripts/loot/loot.gd")
const Health = preload("res://scripts/gameplay/health.gd")
const Synth = preload("res://scripts/audio/synth.gd")

var player: CharacterBody3D
var rig: Node3D
var inventory := Inventory.new()
var loot := Loot.new()
var index := 0
var spawn_point := Vector3(0, 0.2, 4)
var using := ""
var use_time := 0.0
var health := Health.new()
var trigger := false
var aiming := false
var hit_time := 0.0
var hurt_time := 0.0
var hurt_from := Vector3.INF
var dead := false
var can_respawn := true
var _orbs: Array = []
var _pool: Array = []
var _meshes := {}
var _materials := {}
var _line := BoxMesh.new()
var _grenades: Array = []
var _shot := AudioStreamPlayer.new()
var _click := AudioStreamPlayer.new()
var _ping := AudioStreamPlayer.new()
var _noise := Synth.make(0.18, 0.0)
var _light := Synth.gunshot(0.8, 1.0, 0.25)
var _medium := Synth.gunshot(1.0, 1.0, 0.45)
var _heavy := Synth.gunshot(1.7, 1.2, 0.8)
var _zap := Synth.make(0.3, 320.0)


func _ready() -> void:
	add_child(loot)
	_start_inventory()
	_click.stream = Synth.make(0.08, 900.0)
	_ping.stream = Synth.make(0.1, 1600.0)
	for sound in [_shot, _click, _ping]:
		add_child(sound)
	_equip()


func _start_inventory() -> void:
	inventory = Inventory.new()
	inventory.add_weapon(inventory.make_weapon(0, 0), 0)
	inventory.add_ammo("leve", 60)
	index = 0
	using = ""


func current() -> Weapon:
	return inventory.weapons[index]


func equip(slot: int) -> void:
	current().reloading = 0.0
	index = slot % inventory.weapons.size()
	player.visual.swap = 1.0
	current().cooldown = maxf(current().cooldown, 0.35)
	_equip()


func next_weapon() -> void:
	equip(index + 1)


func interact() -> void:
	if dead:
		return
	loot.interact(inventory, player.position, index)
	if inventory.counts.get("vest", 0) > 0:
		health.max_shield = 100.0
	_equip()


func _front() -> Vector3:
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, rig.yaw) * 2.2
	var at := player.position + ahead
	return cast(at + Vector3.UP * 2.0, at + Vector3.DOWN * 6.0).get("position", player.position)


func drop_weapon(slot: int) -> void:
	var weapon = inventory.remove_weapon(slot)
	if weapon:
		weapon.reloading = 0.0
		loot.spawn(inventory, "weapon", _front(), weapon)
		index = mini(index, inventory.weapons.size() - 1)
		_equip()


func drop_item(id: String) -> void:
	if inventory.take_item(id):
		loot.spawn(inventory, "item", _front(), id)
		if id == "vest":
			health.max_shield = 50.0
			health.shield = minf(health.shield, 50.0)


func use(id: String) -> void:
	if not dead and inventory.counts.get(id, 0) > 0:
		using = id
		use_time = inventory.config.items[id].time


func quick_heal() -> void:
	var order := ["potion"] if health.health >= 100.0 else ["bandage", "medkit", "core"]
	for id in order:
		if inventory.counts.get(id, 0) > 0:
			use(id)
			return


func throw_grenade() -> void:
	if dead or not inventory.take_item("grenade"):
		return
	var way: Vector3 = -rig.camera.global_transform.basis.z
	var node := _spark(player.position + Vector3.UP * 1.5, 0.14, Color(0.2, 0.9, 0.3), 0.0)
	_grenades.append({"node": node, "velocity": way * 14.0 + Vector3.UP * 4.0, "fuse": 2.0})


func _update_items(delta: float) -> void:
	loot.collect_ammo(inventory, player.position)
	if using != "":
		use_time -= delta
		if trigger or dead:
			using = ""
		elif use_time <= 0.0:
			var item: Dictionary = inventory.config.items[using]
			if inventory.take_item(using):
				health.heal(item.health, item.shield)
			using = ""
	for grenade in _grenades.duplicate():
		grenade.fuse -= delta
		grenade.velocity += Vector3.DOWN * 12.0 * delta
		var next: Vector3 = grenade.node.position + grenade.velocity * delta
		if cast(grenade.node.position, next):
			grenade.velocity = Vector3.ZERO
		else:
			grenade.node.position = next
		if grenade.fuse <= 0.0:
			_explode(grenade.node.position)
			grenade.node.queue_free()
			_grenades.erase(grenade)


func _explode(at: Vector3) -> void:
	get_tree().call_group("feedback", "explosion", at)
	for target in get_tree().get_nodes_in_group("targets"):
		var distance: float = at.distance_to(target.position + Vector3.UP)
		if target.visible and distance < 5.0:
			target.take_hit(90.0 * (1.0 - distance / 8.0))
	if at.distance_to(player.position + Vector3.UP) < 5.0:
		hurt(50.0)


func _equip() -> void:
	player.visual.set_gun(current().data.length)
	_click.play()


func reload() -> void:
	current().reserve = inventory.ammo.get(current().data.ammo, 0)
	if not dead and current().reload():
		_click.play()


func _physics_process(delta: float) -> void:
	hit_time -= delta
	hurt_time -= delta
	_update_items(delta)
	var weapon := current()
	weapon.reserve = inventory.ammo.get(weapon.data.ammo, 0)
	if weapon.update(delta, trigger and not dead):
		_fire(weapon.data)
	inventory.ammo[weapon.data.ammo] = weapon.reserve
	player.visual.reload = weapon.reload_progress()
	player.visual.aiming = aiming
	player.combat_focus = aiming or trigger
	var zoom := 25.0 if weapon.data.range > 100 else 50.0
	rig.aim_fov = zoom if aiming and not dead else 0.0
	for orb in _orbs.duplicate():
		var next: Vector3 = orb.node.position + orb.direction * float(orb.data.speed) * delta
		var hit := cast(orb.node.position, next)
		orb.left -= orb.node.position.distance_to(next)
		orb.node.position = next
		if hit or orb.left <= 0.0:
			if hit:
				_impact(hit, orb.data, 1.0)
			orb.node.queue_free()
			_orbs.erase(orb)


func cast(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)


func _fire(data: Dictionary) -> void:
	var camera: Camera3D = rig.camera
	var center := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(center)
	var far := from + camera.project_ray_normal(center) * float(data.range)
	var point: Vector3 = cast(from, far).get("position", far)
	var muzzle := player.position + Vector3(0, 0.9 if player.crouched else 1.35, 0)
	var spread := deg_to_rad(data.spread) * (0.4 if aiming else 1.0)
	if player.velocity.length() > 1.0:
		spread *= 1.5
	for i in int(data.pellets):
		var direction := (point - muzzle).normalized()
		var side := direction.cross(Vector3.UP).normalized()
		if side != Vector3.ZERO:
			direction = direction.rotated(side.rotated(direction, randf() * TAU).normalized(), randf() * spread)
		if data.speed > 0:
			var orb := _spark(muzzle + direction * 0.8, 0.18, Color(0.3, 1.0, 0.9), 0.0)
			_orbs.append({"node": orb, "direction": direction, "left": float(data.range), "data": data})
		else:
			var end := muzzle + direction * float(data.range)
			var hit := cast(muzzle, end)
			if hit:
				end = hit.position
				_impact(hit, data, 1.0 if muzzle.distance_to(end) < data.range * 0.5 else 0.6)
			_tracer(muzzle + direction * 0.8, end)
	get_tree().call_group("feedback", "muzzle", muzzle + (point - muzzle).normalized() * 0.9, float(data.damage))
	_shot.stream = shot_stream(data)
	_shot.pitch_scale = randf_range(0.95, 1.05)
	_shot.play()
	player.visual.kick = 1.0
	rig.recoil(data.recoil)


func shot_stream(data: Dictionary) -> AudioStream:
	if float(data.speed) > 0.0:
		return _zap
	if int(data.pellets) > 1 or float(data.damage) >= 60.0:
		return _heavy
	return _medium if float(data.damage) >= 20.0 else _light


func _impact(hit: Dictionary, data: Dictionary, falloff: float) -> void:
	get_tree().call_group("feedback", "impact", hit.position, hit.collider)
	var body: Object = hit.collider
	if body.has_method("take_hit"):
		var head: float = 1.5 if hit.position.y - body.global_position.y > 1.45 else 1.0
		body.take_hit(float(data.damage) * falloff * head)
		hit_time = 0.15
		_ping.play()


func _spark(at: Vector3, radius: float, color: Color, life: float) -> MeshInstance3D:
	if not _meshes.has(radius):
		var sphere := SphereMesh.new()
		sphere.radius = radius
		sphere.height = radius * 2.0
		sphere.radial_segments = 8
		sphere.rings = 4
		_meshes[radius] = sphere
	var node: MeshInstance3D
	if life > 0.0:
		node = _reuse(life)
	else:
		node = MeshInstance3D.new()
		add_child(node)
	node.mesh = _meshes[radius]
	node.material_override = _material(color)
	node.transform = Transform3D(Basis(), at)
	return node


func _tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var node := _reuse(0.05)
	node.mesh = _line
	node.material_override = _material(Color(1, 0.85, 0.4))
	node.transform = Transform3D(Basis(), (from + to) / 2.0)
	node.look_at(to)
	node.scale = Vector3(0.02, 0.02, length)


## Reaproveita efeitos já escondidos em vez de criar um novo a cada tiro.
func _reuse(life: float) -> MeshInstance3D:
	var node: MeshInstance3D = null
	for item in _pool:
		if not item.visible:
			node = item
			break
	if node == null:
		node = MeshInstance3D.new()
		add_child(node)
		_pool.append(node)
	node.visible = true
	get_tree().create_timer(life).timeout.connect(node.hide)
	return node


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
		_materials[color] = material
	return _materials[color]


func hurt(amount: float, from := Vector3.INF) -> void:
	if dead:
		return
	hurt_from = from
	dead = health.damage(amount)
	hurt_time = 0.3
	player.visual.flinch = 1.0
	player.visual.dead = dead
	if dead and can_respawn:
		get_tree().create_timer(3.0).timeout.connect(_respawn)


func _respawn() -> void:
	dead = false
	player.visual.dead = false
	player.position = spawn_point
	health = Health.new()
	_start_inventory()
	_equip()
