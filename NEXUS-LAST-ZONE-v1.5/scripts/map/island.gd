extends Node3D
## Ilha de 600 x 600 m: terreno, regiões, construções, vegetação e pontos de loot.

const Atmosphere = preload("res://scripts/vfx/atmosphere.gd")
const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back;
uniform vec4 deep : source_color = vec4(0.05, 0.25, 0.4, 1.0);
uniform vec4 shallow : source_color = vec4(0.2, 0.6, 0.7, 1.0);
void fragment() {
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float w = sin(p.x * 0.8 + TIME * 1.1) + sin(p.y * 1.1 - TIME * 0.9) + sin((p.x + p.y) * 0.5 + TIME * 0.6);
	vec3 n = normalize(vec3(cos(p.x * 0.8 + TIME * 1.1), 6.0, cos(p.y * 1.1 - TIME * 0.9)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep.rgb, shallow.rgb, clamp(fres * 0.8 + 0.15 + 0.05 * w, 0.0, 1.0));
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	ALPHA = mix(0.7, 0.95, fres);
}
"""
const TREE_SHADER := """
shader_type spatial;
uniform vec3 tint : source_color = vec3(0.14, 0.38, 0.2);
varying float height;
void vertex() {
	height = clamp((VERTEX.y + 2.25) / 4.5, 0.0, 1.0);
	VERTEX.x += sin(TIME * 1.3 + MODEL_MATRIX[3].x * 0.15 + MODEL_MATRIX[3].z * 0.11) * 0.18 * height * height;
}
void fragment() {
	ALBEDO = tint * (0.75 + 0.5 * height);
	ROUGHNESS = 0.95;
}
"""
const HALF := 300.0
const STEP := 5.0
const N := 120
const WATER := -0.6
const LAKE := Vector2(-40, -90)
const MOUNTAIN := Vector2(-130, -150)
const BUNKER := Rect2(110, -75, 20, 30)
# nome: centro, raio, altura
const PLACES := {
	"Cidade Aurora": [Vector2(0, 0), 45.0, 2.0],
	"Vila Brisa": [Vector2(-130, 90), 35.0, 2.0],
	"Distrito Forja": [Vector2(140, 40), 40.0, 2.0],
	"Base Sentinela": [Vector2(60, -140), 40.0, 3.0],
	"Porto Maré": [Vector2(30, 200), 30.0, 1.2],
	"Abrigo Subterrâneo": [Vector2(120, -60), 30.0, 8.0],
}
const ROADS := [
	[Vector2(0, 0), Vector2(-45, 0), Vector2(-130, 90)],
	[Vector2(0, 0), Vector2(45, 0), Vector2(140, 40)],
	[Vector2(0, 0), Vector2(0, -45), Vector2(60, -95), Vector2(60, -140)],
	[Vector2(0, 0), Vector2(0, 45), Vector2(30, 200)],
]

var loot_points: Array[Vector3] = []
var heights := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _materials := {}
var _meshes := {}


func _ready() -> void:
	_noise.seed = 7
	_detail.seed = 11
	_detail.frequency = 0.09
	_noise.frequency = 0.012
	_rng.seed = 7
	_environment()
	_terrain()
	_roads()
	_city()
	_village(Vector2(-130, 90), 8)
	_village(Vector2(30, 200), 5)
	_industry()
	_military()
	_bunker()
	_nature()


func region_at(at: Vector3) -> String:
	var flat := Vector2(at.x, at.z)
	for place in PLACES:
		if flat.distance_to(PLACES[place][0]) < PLACES[place][1] + 10.0:
			return place
	if flat.distance_to(MOUNTAIN) < 100.0:
		return "Serra do Eco"
	if flat.distance_to(LAKE) < 80.0:
		return "Mata do Lago"
	return "Campos Abertos"


func _height(p: Vector2) -> float:
	var h := 2.5 + _noise.get_noise_2d(p.x, p.y) * 5.0
	var peak := maxf(0.0, 1.0 - p.distance_to(MOUNTAIN) / 110.0)
	h += peak * peak * 45.0
	for place in PLACES:
		var data: Array = PLACES[place]
		h = lerpf(h, data[2], smoothstep(data[1] + 25.0, data[1], p.distance_to(data[0])))
	h = lerpf(h, -2.0, smoothstep(40.0, 20.0, p.distance_to(LAKE)))
	var river := Geometry2D.get_closest_point_to_segment(p, LAKE, Vector2(-290, -30))
	h = lerpf(h, -1.4, smoothstep(14.0, 4.0, p.distance_to(river)))
	return lerpf(h, -4.0, smoothstep(0.8, 0.98, p.length() / HALF))


## Altura exata da malha do terreno.
func ground(x: float, z: float) -> float:
	var gx := clampf((x + HALF) / STEP, 0.0, N - 0.001)
	var gz := clampf((z + HALF) / STEP, 0.0, N - 0.001)
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var a := heights[j * (N + 1) + i]
	var b := heights[j * (N + 1) + i + 1]
	var c := heights[(j + 1) * (N + 1) + i]
	var d := heights[(j + 1) * (N + 1) + i + 1]
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


func _terrain() -> void:
	for j in N + 1:
		for i in N + 1:
			heights.append(_height(Vector2(i, j) * STEP - Vector2(HALF, HALF)))
	for cz in 4:
		for cx in 4:
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in range(cz * 30, cz * 30 + 30):
				for i in range(cx * 30, cx * 30 + 30):
					var x := i * STEP - HALF
					var z := j * STEP - HALF
					if BUNKER.has_point(Vector2(x + 2.5, z + 2.5)):
						continue
					for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						var y := heights[int(j + corner.y) * (N + 1) + int(i + corner.x)]
						var color := Color(0.28, 0.5, 0.24)
						if y < 0.4:
							color = Color(0.76, 0.69, 0.48)
						elif y > 28.0:
							color = Color(0.85, 0.87, 0.9)
						elif y > 13.0:
							color = Color(0.45, 0.42, 0.4)
						var n := _detail.get_noise_2d(x + corner.x * STEP, z + corner.y * STEP)
						tool.set_color(color * Color(1.0 + n * 0.22, 1.0 + n * 0.2, 1.0 + n * 0.16))
						tool.add_vertex(Vector3(x + corner.x * STEP, y, z + corner.y * STEP))
			tool.generate_normals()
			var material := StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			material.roughness = 1.0
			tool.set_material(material)
			var mesh := tool.commit()
			var instance := MeshInstance3D.new()
			instance.mesh = mesh
			add_child(instance)
			var body := StaticBody3D.new()
			var collider := CollisionShape3D.new()
			collider.shape = mesh.create_trimesh_shape()
			body.add_child(collider)
			body.add_to_group("terrain")
			add_child(body)


func _environment() -> void:
	Atmosphere.build(self, Vector3(-48, 40, 0), true)
	var sea := PlaneMesh.new()
	sea.size = Vector2(1200, 1200)
	var shader := Shader.new()
	shader.code = WATER_SHADER
	var water := ShaderMaterial.new()
	water.shader = shader
	sea.material = water
	var surface := MeshInstance3D.new()
	surface.mesh = sea
	surface.position.y = WATER
	add_child(surface)


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[color] = material
	return _materials[color]


func _box(size: Vector3, at: Vector3, color: Color, tilt := 0.0) -> void:
	var key := [size, color]
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = _material(color)
		_meshes[key] = mesh
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.x = tilt
	var instance := MeshInstance3D.new()
	instance.mesh = _meshes[key]
	instance.visibility_range_end = 260.0
	body.add_child(instance)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	# Paredes grandes escondem o que está atrás delas (occlusion culling).
	if size.y >= 2.5 and maxf(size.x, size.z) >= 6.0:
		var occluder := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = size
		occluder.occluder = box
		body.add_child(occluder)
	add_child(body)


## Casa com porta voltada para +Z. floors > 1 cria andares fechados acima.
func _house(p: Vector2, width: float, depth: float, color: Color, floors := 1) -> void:
	var y := ground(p.x, p.y)
	var at := Vector3(p.x, y, p.y)
	var wall := (width - 1.8) / 2.0
	_box(Vector3(width, 3, 0.3), at + Vector3(0, 1.5, -depth / 2.0), color)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.3, 3, depth), at + Vector3(side * width / 2.0, 1.5, 0), color)
		_box(Vector3(wall, 3, 0.3), at + Vector3(side * (0.9 + wall / 2.0), 1.5, depth / 2.0), color)
	_box(Vector3(width + 0.4, 0.3, depth + 0.4), at + Vector3(0, 3.15, 0), color.darkened(0.4))
	if floors > 1:
		var extra := (floors - 1) * 3.0
		_box(Vector3(width, extra, depth), at + Vector3(0, 3.3 + extra / 2.0, 0), color.lightened(0.15))
	loot_points.append(at + Vector3(-1.5, 0, -1.5))


func _city() -> void:
	var colors := [Color(0.7, 0.72, 0.75), Color(0.75, 0.5, 0.4), Color(0.4, 0.55, 0.7), Color(0.8, 0.7, 0.45)]
	var n := 0
	for x in [-30.0, -14.0, 14.0, 30.0]:
		for z in [-22.0, 22.0]:
			_house(Vector2(x, z), 10, 10, colors[n % 4], 1 + _rng.randi() % 4)
			n += 1


func _village(center: Vector2, count: int) -> void:
	for i in count:
		var offset := Vector2.from_angle(TAU * i / count + 0.4) * 22.0
		_house(center + offset, 7, 6, Color(0.85, 0.75, 0.6))


func _industry() -> void:
	for offset in [Vector2(-18, -18), Vector2(18, -18), Vector2(-15, 20)]:
		_house(Vector2(140, 40) + offset, 16, 12, Color(0.5, 0.52, 0.55))
	for i in 8:
		var color := Color(0.7, 0.25, 0.15) if i % 2 == 0 else Color(0.15, 0.4, 0.6)
		_box(Vector3(6, 2.6, 2.4), Vector3(158 + (i % 2) * 7, 3.3, 38 + (i >> 1) * 5), color)


func _military() -> void:
	var green := Color(0.3, 0.38, 0.22)
	for side in [-1.0, 1.0]:
		for part in [-18.0, 18.0]:
			_box(Vector3(22, 2.5, 0.6), Vector3(60 + part, 4.25, -140 + side * 30), green)
			_box(Vector3(0.6, 2.5, 22), Vector3(60 + side * 30, 4.25, -140 + part), green)
		_house(Vector2(60 + side * 15, -150), 12, 8, green)
		_box(Vector3(4, 9, 4), Vector3(60 + side * 24, 7.5, -116), green.darkened(0.2))


func _bunker() -> void:
	var gray := Color(0.35, 0.36, 0.4)
	for x in [109.7, 130.3]:
		_box(Vector3(0.6, 5.4, 30), Vector3(x, 5.5, -60), gray)
	_box(Vector3(20, 5.4, 0.6), Vector3(120, 5.5, -75.3), gray)
	_box(Vector3(20, 0.4, 15), Vector3(120, 2.8, -67.5), gray.darkened(0.3))
	_box(Vector3(21, 0.4, 15), Vector3(120, 7.82, -67.5), gray.darkened(0.2))
	_box(Vector3(20, 0.3, 15.9), Vector3(120, 5.35, -52.5), gray, -atan(5.0 / 15.0))
	for x in [114.0, 120.0, 126.0]:
		loot_points.append(Vector3(x, 3.0, -71))


func _roads() -> void:
	var asphalt := _material(Color(0.2, 0.2, 0.23))
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	for road in ROADS:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in road.size() - 1:
			var from: Vector2 = road[k]
			var to: Vector2 = road[k + 1]
			var side := (to - from).normalized().orthogonal() * 3.0
			var pieces := int(from.distance_to(to) / 2.0) + 1
			for i in pieces:
				var a := from.lerp(to, float(i) / pieces)
				var b := from.lerp(to, float(i + 1) / pieces)
				for p in [a - side, a + side, b - side, a + side, b + side, b - side]:
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Vector3(p.x, ground(p.x, p.y) + 0.12, p.y))
		tool.set_material(asphalt)
		var instance := MeshInstance3D.new()
		instance.mesh = tool.commit()
		add_child(instance)


func _blocked(p: Vector2) -> bool:
	var y := ground(p.x, p.y)
	if y < 0.4 or y > 24.0:
		return true
	for place in PLACES:
		if p.distance_to(PLACES[place][0]) < PLACES[place][1] + 6.0:
			return true
	for road in ROADS:
		for k in road.size() - 1:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, road[k], road[k + 1])) < 7.0:
				return true
	return false


func _nature() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.3
	trunk.height = 3.0
	trunk.radial_segments = 6
	trunk.material = _material(Color(0.4, 0.26, 0.15))
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 2.0
	crown.height = 4.5
	crown.radial_segments = 7
	var sway := Shader.new()
	sway.code = TREE_SHADER
	var crown_material := ShaderMaterial.new()
	crown_material.shader = sway
	crown.material = crown_material
	var rock := SphereMesh.new()
	rock.radius = 1.2
	rock.height = 1.8
	rock.radial_segments = 7
	rock.rings = 3
	rock.material = _material(Color(0.48, 0.47, 0.46))

	var cells := {}
	var solids := StaticBody3D.new()
	add_child(solids)
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.3
	trunk_shape.height = 3.0
	var rock_shape := SphereShape3D.new()
	rock_shape.radius = 1.0
	for i in 900:
		var is_rock := i >= 750
		var center := LAKE if i < 350 else Vector2.ZERO
		var spread := 100.0 if i < 350 else 250.0
		if i >= 820:
			center = MOUNTAIN
			spread = 90.0
		var p := center + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * spread
		if _blocked(p):
			continue
		var at := Vector3(p.x, ground(p.x, p.y), p.y)
		var key := Vector3i(floori(p.x / 100.0), floori(p.y / 100.0), int(is_rock))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(at)
		var collider := CollisionShape3D.new()
		collider.shape = rock_shape if is_rock else trunk_shape
		collider.position = at + Vector3.UP * (0.4 if is_rock else 1.5)
		solids.add_child(collider)
	for key in cells:
		if key.z == 1:
			_scatter(rock, cells[key], 0.4)
		else:
			_scatter(trunk, cells[key], 1.5)
			_scatter(crown, cells[key], 4.8)


func _scatter(mesh: Mesh, points: Array, lift: float) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = points.size()
	var middle := Vector3.ZERO
	for p in points:
		middle += p / float(points.size())
	for i in points.size():
		multi.set_instance_transform(i, Transform3D(Basis(), points[i] - middle + Vector3.UP * lift))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.position = middle
	node.visibility_range_end = 240.0
	add_child(node)
