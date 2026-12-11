extends Node3D
## Sons, partículas e tremor de câmera. Outros módulos chamam pelo grupo "feedback".

const Synth = preload("res://scripts/audio/synth.gd")

var player: CharacterBody3D
var combat: Node
var builder: Node
var rig: Node3D
var sounds := {}
var _steps := 0.0
var _floor := true
var _shake := 0.0
var _items := 0
var _built := 0
var _health := 100.0


func _ready() -> void:
	add_to_group("feedback")
	sounds = {
		"step": Synth.make(0.06, 0.0), "jump": Synth.make(0.1, 220.0), "land": Synth.make(0.12, 0.0),
		"hurt": Synth.make(0.16, 140.0), "pick": Synth.make(0.09, 1200.0), "build": Synth.make(0.12, 180.0),
		"break": Synth.make(0.35, 0.0), "boom": Synth.make(0.8, 0.0),
		"heal": Synth.melody([520.0, 780.0]), "alert": Synth.melody([700.0, 500.0, 700.0]),
		"win": Synth.melody([523.0, 659.0, 784.0, 1046.0]), "lose": Synth.melody([392.0, 330.0, 262.0]),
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


func _play_at(id: String, at: Vector3, pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = sounds[id]
	sound.pitch_scale = pitch * randf_range(0.9, 1.1)
	sound.position = at
	sound.unit_size = 12.0
	sound.max_distance = 90.0
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _burst(at: Vector3, color: Color, amount: int, speed: float, size: float, life: float, gravity: float) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.position = at
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = amount
	particles.lifetime = life
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0, gravity, 0)
	add_child(particles)
	particles.emitting = true
	get_tree().create_timer(life + 0.2).timeout.connect(particles.queue_free)


func impact(at: Vector3) -> void:
	_burst(at, Color(1.0, 0.8, 0.35), 6, 4.0, 0.05, 0.25, -9.0)


func destroyed(at: Vector3) -> void:
	_burst(at, Color(0.35, 0.75, 0.85), 20, 5.0, 0.2, 0.7, -10.0)
	_play_at("break", at, 0.7)


func explosion(at: Vector3) -> void:
	_burst(at, Color(1.0, 0.5, 0.1), 30, 9.0, 0.25, 0.4, -4.0)
	_burst(at, Color(0.3, 0.3, 0.3), 16, 2.5, 0.6, 1.4, 1.5)
	_play_at("boom", at, 0.45)
	_shake = maxf(_shake, 1.0 - at.distance_to(player.position) / 25.0)


func _count_items() -> int:
	var total: int = combat.inventory.weapons.size()
	for key in combat.inventory.counts:
		total += combat.inventory.counts[key]
	return total


func _physics_process(delta: float) -> void:
	var grounded := player.is_on_floor()
	if _floor and not grounded and player.velocity.y > 1.0:
		play("jump", 1.0, -8.0)
	elif grounded and not _floor:
		play("land", 0.5, -4.0)
		_burst(player.position, Color(0.7, 0.65, 0.5), 8, 2.0, 0.1, 0.4, -3.0)
	_floor = grounded
	if grounded and player.velocity.length() > 1.0 and not player.crouched:
		_steps += player.velocity.length() * delta
		if _steps > 2.0:
			_steps = 0.0
			play("step", 0.6, -12.0)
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
