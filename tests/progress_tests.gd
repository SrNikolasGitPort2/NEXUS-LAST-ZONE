extends SceneTree
## godot --headless -s res://tests/progress_tests.gd

var failures := 0


func _initialize() -> void:
	var progress: GDScript = load("res://scripts/progression/progress.gd")
	var data := {}
	progress.add_match(data, true, 3, 1)
	check(data.matches == 1 and data.wins == 1 and data.kills == 3, "soma estatísticas")
	check(data.coins == 250, "paga missão concluída")
	check(data.history.size() == 1, "registra histórico")
	var skin := {"name": "Aurora", "price": 200}
	check(progress.buy(data, skin) and data.coins == 50, "compra")
	check(not progress.buy(data, skin), "não compra duas vezes")
	progress.refresh(data, "2000-01-01", 0)
	check(data.missions.progress.is_empty(), "renova missões")
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("PASSOU " if ok else "FALHOU ") + name)
	if not ok:
		failures += 1
