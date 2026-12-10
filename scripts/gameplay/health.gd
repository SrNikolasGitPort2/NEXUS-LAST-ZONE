extends RefCounted
## Vida e escudo. O escudo absorve primeiro.

var health := 100.0
var shield := 50.0
var max_shield := 50.0


func heal(life: float, armor: float) -> void:
	health = minf(100.0, health + life)
	shield = minf(max_shield, shield + armor)


## Retorna true se este dano eliminou.
func damage(amount: float) -> bool:
	if health <= 0.0:
		return false
	var absorbed := minf(shield, amount)
	shield -= absorbed
	health = maxf(0.0, health - (amount - absorbed))
	return health <= 0.0
