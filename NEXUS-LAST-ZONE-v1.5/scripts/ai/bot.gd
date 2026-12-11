extends "res://scripts/character/player.gd"
## Adversário (ou aliado) controlado por IA.

signal died(by_player: bool)

const Health = preload("res://scripts/gameplay/health.gd")
# visão, pontaria, intervalo extra, reação
const SKILLS := [[30.0, 0.25, 0.6, 1.0], [45.0, 0.4, 0.35, 0.6], [60.0, 0.6, 0.15, 0.3]]

var game
var team := 1
var title := "BOT"
var health := Health.new()
var gun: Dictionary
var enemy
var alive := true
var goal := Vector3.ZERO
var _think := 0.0
var _shot := 1.0
var _heals := 1
var _last := Vector3.ZERO
var _sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	visual.look = preload("res://scripts/character/appearance.gd").random_look()
	super()
	add_to_group("targets")
	goal = position
	_think = randf() * 0.3
	_sound.max_distance = 70.0
	add_child(_sound)
	var label := Label3D.new()
	label.text = title
	label.position.y = 2.1
	label.font_size = 40
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color.GREEN if team == 0 else Color.WHITE
	label.visibility_range_end = 40.0
	add_child(label)


func take_hit(amount: float, from_team := 0, by_player := true) -> bool:
	if not alive or from_team == team:
		return false
	if health.damage(amount):
		alive = false
		remove_from_group("targets")
		set_physics_process(false)
		collider.set_deferred("disabled", true)
		visual.rotation.x = PI / 2.0
		died.emit(by_player)
		get_tree().create_timer(2.0).timeout.connect(hide)
		return true
	return false


func _physics_process(delta: float) -> void:
	_think -= delta
	_shot -= delta
	if _think <= 0.0:
		# Bots distantes pensam menos e não animam.
		var far: bool = position.distance_to(game.player.position) > 70.0
		animate_visual = not far
		_think = 0.8 if far else 0.3
		_decide()
	_steer()
	super(delta)
	if enemy != null and _shot <= 0.0 and game.is_alive(enemy):
		_fire()


func _sees(other) -> bool:
	var hit: Dictionary = game.combat_ray(self, position + Vector3.UP * 1.35, other.position + Vector3.UP)
	var found = hit.get("collider")
	return found == other or (found != null and found.is_in_group("structures"))


func _decide() -> void:
	var skill: Array = SKILLS[GameState.difficulty]
	var best: float = skill[0]
	var found = null
	for other in game.fighters:
		if other == self or game.team_of(other) == team or not game.is_alive(other):
			continue
		var d := position.distance_to(other.position)
		if d < best and _sees(other):
			best = d
			found = other
	if found != null and found != enemy:
		_shot = maxf(_shot, skill[3])
	enemy = found

	var zone = game.zone
	var flat := Vector2(position.x, position.z)
	var safe := Vector3(zone.next_center.x, position.y, zone.next_center.y)
	if zone.outside(position) or (zone.shrinking and flat.distance_to(zone.next_center) > zone.next_radius):
		goal = safe
	elif health.health < 45.0 and enemy != null:
		goal = _cover()
	elif health.health < 60.0 and _heals > 0:
		_heals -= 1
		health.heal(50.0, 0.0)
	elif enemy != null:
		var side: Vector3 = (enemy.position - position).cross(Vector3.UP).normalized()
		goal = enemy.position if best > 22.0 else position + side * (4.0 if randf() > 0.5 else -4.0)
	elif team == 0:
		goal = game.player.position
	else:
		_loot()


func _loot() -> void:
	var loot = game.combat.loot
	var closest := 35.0
	var target := {}
	for pickup in loot.pickups:
		if pickup.kind != "weapon" or pickup.id.data.damage * pickup.id.data.rate <= gun.damage * gun.rate:
			continue
		var d: float = position.distance_to(pickup.node.position)
		if d < closest:
			closest = d
			target = pickup
	if target.is_empty():
		if position.distance_to(goal) < 3.0 or randf() < 0.02:
			var next: Vector2 = game.zone.next_center + Vector2.from_angle(randf() * TAU) * minf(game.zone.next_radius, 80.0) * randf()
			goal = Vector3(next.x, game.island.ground(next.x, next.y), next.y)
	elif closest < 1.8:
		gun = target.id.data
		loot._remove(target)
		_heals += 1
	else:
		goal = target.node.position


## Procura um ponto próximo onde o inimigo não tenha linha de visão.
func _cover() -> Vector3:
	for i in 8:
		var point := position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 7.0
		var hit: Dictionary = game.combat_ray(self, point + Vector3.UP, enemy.position + Vector3.UP)
		if not hit.is_empty() and hit.collider != enemy:
			return point
	return position * 2.0 - enemy.position


func _steer() -> void:
	var way := (goal - position) * Vector3(1, 0, 1)
	var move := Vector3.ZERO
	if way.length() > 1.5:
		move = way.normalized()
		var from := position + Vector3.UP * 0.5
		for turn in [0.0, 0.8, -0.8, 1.6, -1.6]:
			var test := move.rotated(Vector3.UP, turn)
			var hit: Dictionary = game.combat_ray(self, from, from + test * 2.0)
			# Rampas e morros não contam como obstáculo.
			if hit.is_empty() or hit.normal.y > 0.7:
				move = test
				break
		if is_on_floor() and position.distance_to(_last) < 0.01:
			wants_jump = true
	_last = position
	combat_focus = enemy != null
	visual.aiming = combat_focus
	wants_sprint = not combat_focus
	var face: Vector3 = enemy.position - position if enemy != null else move
	if face.length() > 0.1:
		look_yaw = atan2(-face.x, -face.z)
	var local := move.rotated(Vector3.UP, -look_yaw)
	move_input = Vector2(local.x, local.z)


func _fire() -> void:
	var skill: Array = SKILLS[GameState.difficulty]
	var d := position.distance_to(enemy.position)
	if d > float(gun.range) or not _sees(enemy):
		return
	_shot = 1.0 / float(gun.rate) + float(skill[2])
	# Uma construção no caminho recebe o tiro.
	var block: Dictionary = game.combat_ray(self, position + Vector3.UP * 1.35, enemy.position + Vector3.UP)
	if not block.is_empty() and block.collider.is_in_group("structures"):
		game.combat._tracer(position + Vector3.UP * 1.35, block.position)
		_sound.stream = game.combat.shot_stream(gun)
		_sound.play()
		block.collider.take_hit(float(gun.damage) * float(gun.pellets))
		return
	var from := position + Vector3.UP * 1.35
	var end: Vector3 = enemy.position + Vector3.UP
	var hit: bool = randf() < float(skill[1]) * (1.0 - 0.6 * d / float(gun.range))
	if not hit:
		end += Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1))
	game.combat._tracer(from, end)
	_sound.stream = game.combat.shot_stream(gun)
	_sound.play()
	get_tree().call_group("feedback", "muzzle", position + Vector3.UP * 1.35, float(gun.damage))
	if hit:
		var amount := float(gun.damage) * float(gun.pellets) * 0.6
		if enemy == game.player:
			game.combat.hurt(amount, position)
		else:
			enemy.take_hit(amount, team, false)
