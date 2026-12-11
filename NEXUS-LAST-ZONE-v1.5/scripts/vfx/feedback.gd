extends Node3D
## Sons, partículas e tremor de câmera. Outros módulos chamam pelo grupo "feedback".

const Synth = preload("res://scripts/audio/synth.gd")
const Effects = preload("res://scripts/vfx/effects.gd")

var player: CharacterBody3D
var combat: Node
var builder: Node
var rig: Node3D
var sounds := {}
var fx := Effects.new()
var _steps := 0.0
var _floor := true
var _shake := 0.0
var _items := 0
var _built := 0
var _health := 100.0
var _chirp := 4.0


func _ready() -> void:
	add_to_group("feedback")
	add_child(fx)
	if AudioServer.get_bus_effect_count(0) == 0:
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.35
		reverb.damping = 0.6
		reverb.wet = 0.12
		AudioServer.add_bus_effect(0, reverb)
		AudioServer.add_bus_effect(0, AudioEffectLimiter.new())
	sounds = {
		"step_soft": Synth.step(false), "step_hard": Synth.step(true), "jump": Synth.make(0.1, 220.0),
		"land": Synth.make(0.12, 0.0), "hurt": Synth.make(0.16, 140.0), "pick": Synth.make(0.09, 1200.0),
		"build": Synth.make(0.12, 180.0), "break": Synth.gunshot(0.8, 0.8, 0.35), "boom": Synth.gunshot(2.6, 0.5, 1.4),
		"heal": Synth.melody([520.0, 780.0]), "alert": Synth.melody([700.0, 500.0, 700.0]),
		"win": Synth.melody([523.0, 659.0, 784.0, 1046.0]), "lose": Synth.melody([392.0, 330.0, 262.0]),
		"chirp": Synth.chirp(),
	}
	var ambient := AudioStreamPlayer.new()
	ambient.stream = Synth.wind()
	ambient.volume_db = -18.0
	add_child(ambient)
	ambient.play()
	_items = _count_items()


func play(id: String, pitch := 1.0, volume := 0.0) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = sounds[id]
	sound.pitch_scale = pitch * randf_range(0.9, 1.1)
	sound.volume_db = volume
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _play_at(id: String, at: Vector3, pitch: float, volume := 0.0) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = sounds[id]
	sound.pitch_scale = pitch * randf_range(0.9, 1.1)
	sound.volume_db = volume
	sound.position = at
	sound.unit_size = 12.0
	sound.max_distance = 120.0
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func muzzle(at: Vector3, power: float) -> void:
	fx.spawn("flash", at)
	fx.flash(at, 2.0 + minf(power, 90.0) / 40.0, Color(1.0, 0.7, 0.3), 0.06)


func impact(at: Vector3, collider: Node = null) -> void:
	if collider and collider.is_in_group("structures"):
		fx.spawn("spark", at)
		fx.spawn("debris", at)
	elif collider and collider.is_in_group("targets"):
		fx.spawn("puff", at)
	elif collider and collider.is_in_group("terrain"):
		fx.spawn("dust", at)
	else:
		fx.spawn("spark", at)
		fx.spawn("dust", at)


func destroyed(at: Vector3) -> void:
	fx.spawn("debris", at)
	fx.spawn("dust", at)
	_play_at("break", at, 0.9)


func explosion(at: Vector3) -> void:
	fx.spawn("fire", at)
	fx.spawn("smoke", at)
	fx.spawn("spark", at)
	fx.spawn("debris", at)
	fx.flash(at + Vector3.UP, 6.0, Color(1.0, 0.6, 0.25), 0.3)
	_play_at("boom", at, 0.6, 3.0)
	_shake = maxf(_shake, 1.0 - at.distance_to(player.position) / 25.0)


func _count_items() -> int:
	var total: int = combat.inventory.weapons.size()
	for key in combat.inventory.counts:
		total += combat.inventory.counts[key]
	return total


func _on_hard_ground() -> bool:
	if player.get_slide_collision_count() == 0:
		return true
	var ground := player.get_last_slide_collision().get_collider()
	return not (ground and ground.is_in_group("terrain"))


func _physics_process(delta: float) -> void:
	var grounded := player.is_on_floor()
	var hard := _on_hard_ground()
	if _floor and not grounded and player.velocity.y > 1.0:
		play("jump", 1.0, -8.0)
	elif grounded and not _floor:
		play("land", 0.5, -4.0)
		if not hard:
			fx.spawn("dust", player.position)
	_floor = grounded
	if grounded and player.velocity.length() > 1.0 and not player.crouched:
		_steps += player.velocity.length() * delta
		if _steps > 2.0:
			_steps = 0.0
			play("step_hard" if hard else "step_soft", 1.0, -10.0)
			if not hard and player.velocity.length() > 6.0:
				fx.spawn("puff", player.position)
	_chirp -= delta
	if _chirp <= 0.0:
		_chirp = randf_range(4.0, 10.0)
		_play_at("chirp", player.position + Vector3(randf_range(-30, 30), 8.0, randf_range(-30, 30)), randf_range(0.8, 1.3), -8.0)
	var items := _count_items()
	if items > _items:
		play("pick")
	_items = items
	var built: int = builder.built.size()
	if built > _built:
		play("build")
	_built = built
	var health: float = combat.health.health + combat.health.shield
	if health < _health:
		play("hurt", 1.0, -3.0)
		_shake = maxf(_shake, 0.4)
	elif health > _health and not combat.dead:
		play("heal")
	_health = health
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	rig.camera.v_offset = randf_range(-0.15, 0.15) * _shake
