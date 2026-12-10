extends Node
## Lê os valores de balanceamento de data/balance.json.

const PATH := "res://data/balance.json"

var data: Dictionary = {}


func _ready() -> void:
	load_file(PATH)


func load_file(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Configuração inválida: %s" % path)
		return false
	data = parsed
	return true


func value_of(section: String, key: String, fallback: Variant = null) -> Variant:
	return data.get(section, {}).get(key, fallback)
