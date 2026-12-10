extends RefCounted
## Armas, itens e munição, com limites.

const Weapon = preload("res://scripts/weapons/weapon.gd")
const MAX_WEAPONS := 3

var config: Dictionary
var catalog: Array
var weapons: Array = []
var counts := {}
var ammo := {}
var materials := 100


func _init() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/weapons.json"))


func make_weapon(index: int, rarity: int) -> Weapon:
	var data: Dictionary = catalog[index].duplicate()
	data.damage = float(data.damage) * float(config.rarities[rarity].mult)
	data.rarity = rarity
	return Weapon.new(data)


## Com os espaços cheios, troca pela arma da posição atual e devolve a antiga.
func add_weapon(weapon: Weapon, current: int) -> Weapon:
	if weapons.size() < MAX_WEAPONS:
		weapons.append(weapon)
		return null
	var old: Weapon = weapons[current]
	weapons[current] = weapon
	return old


func remove_weapon(index: int) -> Weapon:
	return weapons.pop_at(index) if weapons.size() > 1 else null


## Retorna o que não coube.
func add_item(id: String, amount: int) -> int:
	var have: int = counts.get(id, 0)
	var moved := mini(amount, int(config.items[id].max) - have)
	counts[id] = have + moved
	return amount - moved


func add_ammo(type: String, amount: int) -> int:
	var have: int = ammo.get(type, 0)
	var moved := mini(amount, int(config.ammo[type].max) - have)
	ammo[type] = have + moved
	return amount - moved


func take_item(id: String) -> bool:
	if counts.get(id, 0) <= 0:
		return false
	counts[id] -= 1
	return true
