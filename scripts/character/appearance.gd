extends RefCounted
## Catálogo cosmético. Não altera vida, velocidade nem tamanho de acerto.


static func catalog() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))


static func look(character: int, accessory: int) -> Dictionary:
	var data := catalog()
	var result: Dictionary = data.characters[posmod(character, data.characters.size())].duplicate()
	result.accessory = data.accessories[posmod(accessory, data.accessories.size())]
	return result


static func random_look() -> Dictionary:
	return look(randi() % 64, randi() % 64)
