extends RefCounted
## Sol, céu procedural, tom de cor e brilho. Compartilhado pelos mapas.


static func build(parent: Node3D, sun_rotation: Vector3, fog: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rotation
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.add_to_group("sun")
	parent.add_child(sun)
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color(0.25, 0.46, 0.8)
	material.sky_horizon_color = Color(0.7, 0.8, 0.9)
	material.ground_horizon_color = Color(0.7, 0.78, 0.82)
	material.ground_bottom_color = Color(0.3, 0.35, 0.3)
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	if fog:
		env.fog_enabled = true
		env.fog_light_color = Color(0.7, 0.8, 0.9)
		env.fog_sun_scatter = 0.25
		env.fog_density = 0.0035
	var world := WorldEnvironment.new()
	world.environment = env
	world.add_to_group("world")
	parent.add_child(world)
