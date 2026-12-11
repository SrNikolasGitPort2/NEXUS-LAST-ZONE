extends Node
## Ajusta a resolução 3D para manter o FPS alvo.

var target := 60.0
var minimum := 0.55
var maximum := 1.0
var _time := 0.0
var _good := 0


func _process(delta: float) -> void:
	_time += delta
	if _time < 1.0:
		return
	_time = 0.0
	var fps := Engine.get_frames_per_second()
	var root := get_tree().root
	if fps < target * 0.85:
		root.scaling_3d_scale = maxf(minimum, root.scaling_3d_scale - 0.05)
		_good = 0
	elif fps >= target - 3.0:
		_good += 1
		if _good >= 4:
			root.scaling_3d_scale = minf(maximum, root.scaling_3d_scale + 0.05)
			_good = 0
