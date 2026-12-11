extends Node
## Salvamento local com versão e cópia de segurança.

const VERSION := 1

var path := "user://save.json"


func defaults() -> Dictionary:
	return {"version": VERSION, "level": 1, "xp": 0, "matches": 0, "wins": 0, "character": 0, "accessory": 0,
		"kills": 0, "coins": 0, "history": [], "owned": [], "missions": {}, "sensitivity": 1.0, "volume": 1.0, "fps": 60,
		"aim_sensitivity": 1.0, "layout": {}, "opacity": 1.0,
		"graphics": 2, "show_fps": true, "auto_scale": true}


func save_data(data: Dictionary) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	# Só vira backup um arquivo que ainda é válido.
	if not _read(path).is_empty():
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


func load_data() -> Dictionary:
	var result := defaults()
	var stored := _read(path)
	if stored.is_empty():
		stored = _read(path + ".bak")
	result.merge(stored, true)
	return result


func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
		return {}
	return json.data if json.data is Dictionary else {}
