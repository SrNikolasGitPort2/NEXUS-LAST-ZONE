extends RefCounted
## Zona segura: espera, encolhe e passa de fase.

# espera, encolhimento, raio final, dano por segundo
const PHASES := [[45.0, 40.0, 180.0, 2.0], [35.0, 30.0, 90.0, 4.0], [25.0, 25.0, 40.0, 7.0], [20.0, 20.0, 10.0, 10.0], [15.0, 20.0, 0.0, 15.0]]

var center := Vector2.ZERO
var radius := 330.0
var next_center := Vector2.ZERO
var next_radius := 330.0
var phase := 0
var time := 0.0
var shrinking := false
var _from := Vector2.ZERO
var _from_radius := 330.0


func _init() -> void:
	_plan()


func _plan() -> void:
	if phase >= PHASES.size():
		return
	next_radius = PHASES[phase][2]
	var room := minf(radius - next_radius, 150.0)
	next_center = center + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * room
	time = PHASES[phase][0]
	shrinking = false


func damage_per_second() -> float:
	return PHASES[mini(phase, PHASES.size() - 1)][3]


func outside(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(center) > radius


func update(delta: float) -> void:
	if phase >= PHASES.size():
		return
	time -= delta
	if shrinking:
		var t := clampf(1.0 - time / float(PHASES[phase][1]), 0.0, 1.0)
		center = _from.lerp(next_center, t)
		radius = lerpf(_from_radius, next_radius, t)
		if time <= 0.0:
			phase += 1
			shrinking = false
			time = 0.0
			_plan()
	elif time <= 0.0:
		shrinking = true
		time = PHASES[phase][1]
		_from = center
		_from_radius = radius
