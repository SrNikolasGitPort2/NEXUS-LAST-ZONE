extends RefCounted
## Regras de uma arma (munição, cadência, recarga), sem visual.

var data: Dictionary
var ammo: int
var reserve: int
var cooldown := 0.0
var reloading := 0.0
var _held := false


func _init(config: Dictionary) -> void:
	data = config
	ammo = int(data.mag)
	reserve = int(data.reserve)


## Retorna true quando um disparo sai.
func update(delta: float, trigger: bool) -> bool:
	cooldown = maxf(0.0, cooldown - delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			var moved := mini(int(data.mag) - ammo, reserve)
			ammo += moved
			reserve -= moved
	var pressed: bool = trigger and (data.auto or not _held)
	_held = trigger
	if not pressed or cooldown > 0.0 or reloading > 0.0:
		return false
	if ammo == 0:
		reload()
		return false
	ammo -= 1
	cooldown = 1.0 / float(data.rate)
	return true


func reload() -> bool:
	if reloading > 0.0 or reserve == 0 or ammo == int(data.mag):
		return false
	reloading = data.reload
	return true


func reload_progress() -> float:
	return 1.0 - reloading / float(data.reload) if reloading > 0.0 else 0.0
