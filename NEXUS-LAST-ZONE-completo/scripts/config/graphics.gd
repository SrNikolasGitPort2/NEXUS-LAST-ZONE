extends RefCounted
## Cinco perfis gráficos.

const NAMES := ["Muito baixo", "Baixo", "Médio", "Alto", "Ultra"]
const SCALE := [0.6, 0.75, 0.85, 1.0, 1.0]
const SHADOW := [0.0, 0.0, 30.0, 50.0, 80.0]
const VIEW := [130.0, 190.0, 270.0, 360.0, 450.0]
const MSAA := [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]


static func apply(tree: SceneTree, profile: int) -> void:
	var p := clampi(profile, 0, 4)
	tree.root.scaling_3d_scale = SCALE[p]
	tree.root.msaa_3d = MSAA[p]
	for sun in tree.get_nodes_in_group("sun"):
		sun.shadow_enabled = SHADOW[p] > 0.0
		sun.directional_shadow_max_distance = maxf(SHADOW[p], 1.0)
	for world in tree.get_nodes_in_group("world"):
		# Névoa mais densa esconde o corte quando a visão é curta.
		if world.environment.fog_enabled:
			world.environment.fog_density = 1.3 / VIEW[p]
	var camera := tree.root.get_camera_3d()
	if camera:
		camera.far = VIEW[p]
