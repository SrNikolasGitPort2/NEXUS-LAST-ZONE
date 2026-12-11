extends Node3D
## Partículas macias reaproveitadas (fogo, fumaça, faíscas, poeira) e luz de clarão.

const Graphics = preload("res://scripts/config/graphics.gd")
const POOL := 6
const KINDS := {
	"flash": {"add": true, "colors": [Color(1, 0.9, 0.6, 1), Color(1, 0.5, 0.1, 0.7), Color(1, 0.3, 0, 0)], "amount": 1, "life": 0.07, "speed": 0.0, "size": [0.5, 0.8], "gravity": 0.0, "spread": 0.0, "grow": 0.3},
	"fire": {"add": true, "colors": [Color(1, 0.85, 0.4, 1), Color(1, 0.4, 0.08, 0.8), Color(0.2, 0.1, 0.05, 0)], "amount": 14, "life": 0.5, "speed": 6.0, "size": [1.2, 2.4], "gravity": 2.5, "spread": 180.0, "grow": 0.6},
	"smoke": {"add": false, "colors": [Color(0.3, 0.3, 0.3, 0.65), Color(0.35, 0.35, 0.35, 0.4), Color(0.4, 0.4, 0.4, 0)], "amount": 12, "life": 2.2, "speed": 2.5, "size": [1.5, 3.2], "gravity": 1.2, "spread": 180.0, "grow": 1.2},
	"spark": {"add": true, "colors": [Color(1, 0.95, 0.6, 1), Color(1, 0.5, 0.1, 0.8), Color(1, 0.2, 0, 0)], "amount": 8, "life": 0.35, "speed": 8.0, "size": [0.06, 0.12], "gravity": -12.0, "spread": 70.0, "grow": 0.0},
	"dust": {"add": false, "colors": [Color(0.6, 0.52, 0.38, 0.55), Color(0.6, 0.52, 0.38, 0.3), Color(0.6, 0.52, 0.38, 0)], "amount": 6, "life": 0.9, "speed": 1.6, "size": [0.4, 0.9], "gravity": 0.4, "spread": 120.0, "grow": 0.8},
	"puff": {"add": false, "colors": [Color(0.55, 0.55, 0.55, 0.5), Color(0.55, 0.55, 0.55, 0.25), Color(0.55, 0.55, 0.55, 0)], "amount": 4, "life": 0.5, "speed": 1.2, "size": [0.2, 0.4], "gravity": 0.2, "spread": 120.0, "grow": 0.5},
	"debris": {"box": true, "colors": [Color(0.3, 0.3, 0.32, 1), Color(0.3, 0.3, 0.32, 1), Color(0.3, 0.3, 0.32, 0)], "amount": 10, "life": 0.8, "speed": 7.0, "size": [0.8, 1.4], "gravity": -12.0, "spread": 90.0, "grow": 0.0},
}

var light := OmniLight3D.new()
var _soft := _soft_texture()
var _pools := {}
var _turn := 0
var _light_time := 0.0
var _light_energy := 0.0


func _ready() -> void:
	light.omni_range = 10.0
	light.shadow_enabled = false
	light.visible = false
	add_child(light)


func _soft_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 64
	texture.height = 64
	return texture


func _emitter(kind: String) -> CPUParticles3D:
	var spec: Dictionary = KINDS[kind]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.disable_receive_shadows = true
	var mesh: Mesh
	if spec.get("box", false):
		var box := BoxMesh.new()
		box.size = Vector3.ONE * 0.12
		box.material = material
		mesh = box
	else:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_texture = _soft
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		if spec.add:
			material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var quad := QuadMesh.new()
		quad.material = material
		mesh = quad
	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = maxi(1, int(round(float(spec.amount) * Graphics.detail)))
	particles.lifetime = spec.life
	particles.direction = Vector3.UP
	particles.spread = spec.spread
	particles.initial_velocity_min = float(spec.speed) * 0.5
	particles.initial_velocity_max = spec.speed
	particles.gravity = Vector3(0, spec.gravity, 0)
	particles.scale_amount_min = spec.size[0]
	particles.scale_amount_max = spec.size[1]
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray(spec.colors)
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	particles.color_ramp = ramp
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(1.0, 1.0 + float(spec.grow)))
	particles.scale_amount_curve = curve
	return particles


func spawn(kind: String, at: Vector3) -> void:
	var pool: Array = _pools.get(kind, [])
	var particles: CPUParticles3D
	if pool.size() < POOL:
		particles = _emitter(kind)
		add_child(particles)
		pool.append(particles)
		_pools[kind] = pool
	else:
		particles = pool[_turn % POOL]
		_turn += 1
	particles.position = at
	particles.restart()


func flash(at: Vector3, energy: float, color: Color, time: float) -> void:
	light.position = at
	light.light_color = color
	_light_energy = energy
	_light_time = time
	light.light_energy = energy
	light.visible = true


func _process(delta: float) -> void:
	if light.visible:
		_light_time -= delta
		light.light_energy = _light_energy * clampf(_light_time * 12.0, 0.0, 1.0)
		light.visible = _light_time > 0.0
