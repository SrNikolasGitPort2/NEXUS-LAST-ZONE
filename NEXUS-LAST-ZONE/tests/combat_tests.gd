extends SceneTree
## godot --headless -s res://tests/combat_tests.gd

var failures := 0


func _initialize() -> void:
	var Weapon: GDScript = load("res://scripts/weapons/weapon.gd")
	var gun = Weapon.new({"mag": 2, "reserve": 3, "rate": 10, "reload": 1.0, "auto": false})
	check(gun.update(0.1, true), "dispara")
	check(not gun.update(0.2, true), "semiautomática exige soltar")
	gun.update(0.2, false)
	check(gun.update(0.2, true) and gun.ammo == 0, "gasta munição")
	check(gun.reload(), "inicia recarga")
	gun.update(1.1, false)
	check(gun.ammo == 2 and gun.reserve == 1, "recarrega da reserva")
	var health = load("res://scripts/gameplay/health.gd").new()
	check(not health.damage(60) and health.shield == 0 and health.health == 90, "escudo absorve")
	check(health.damage(200), "elimina")
	check(not health.damage(10), "não elimina duas vezes")
	var bag = load("res://scripts/inventory/inventory.gd").new()
	check(bag.add_item("medkit", 3) == 1, "respeita limite de itens")
	for i in 3:
		check(bag.add_weapon(bag.make_weapon(i, 0), 0) == null, "ocupa espaço %d" % i)
	var old = bag.add_weapon(bag.make_weapon(3, 4), 0)
	check(old != null and bag.weapons.size() == 3, "troca com mochila cheia")
	check(bag.weapons[0].data.damage > bag.catalog[3].damage, "raridade aumenta dano")
	bag.remove_weapon(0)
	bag.remove_weapon(0)
	check(bag.remove_weapon(0) == null, "não larga a última arma")
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("PASSOU " if ok else "FALHOU ") + name)
	if not ok:
		failures += 1
