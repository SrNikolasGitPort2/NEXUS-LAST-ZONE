extends RefCounted
## Experiência, créditos, missões, histórico e desbloqueios. Sem dinheiro real.

const MISSIONS := [
	{"id": "d_kills", "text": "Diária: abata 3", "stat": "kills", "goal": 3, "coins": 100, "daily": true},
	{"id": "d_games", "text": "Diária: jogue 2 partidas", "stat": "matches", "goal": 2, "coins": 80, "daily": true},
	{"id": "w_wins", "text": "Semanal: vença 3", "stat": "wins", "goal": 3, "coins": 300, "daily": false},
	{"id": "w_kills", "text": "Semanal: abata 25", "stat": "kills", "goal": 25, "coins": 300, "daily": false},
]


static func refresh(data: Dictionary, day: String, week: int) -> void:
	var missions: Dictionary = data.get("missions", {})
	var progress: Dictionary = missions.get("progress", {})
	for mission in MISSIONS:
		var expired: bool = missions.get("day", "") != day if mission.daily else int(missions.get("week", -1)) != week
		if expired:
			progress.erase(mission.id)
	data.missions = {"day": day, "week": week, "progress": progress}


static func refresh_now(data: Dictionary) -> void:
	refresh(data, Time.get_date_string_from_system(), int(Time.get_unix_time_from_system() / 604800.0))


static func add_match(data: Dictionary, won: bool, kills: int, place: int) -> void:
	refresh_now(data)
	var gains := {"matches": 1, "wins": int(won), "kills": kills}
	for stat in gains:
		data[stat] = int(data.get(stat, 0)) + gains[stat]
	var xp := 50 + kills * 20 + (200 if won else 0)
	var coins := 20 + kills * 10 + (100 if won else 0)
	var progress: Dictionary = data.missions.progress
	for mission in MISSIONS:
		var before := int(progress.get(mission.id, 0))
		var after := before + int(gains[mission.stat])
		progress[mission.id] = after
		if before < mission.goal and after >= mission.goal:
			coins += mission.coins
			xp += 150
	data.xp = int(data.get("xp", 0)) + xp
	data.coins = int(data.get("coins", 0)) + coins
	data.level = 1 + int(data.xp / 500.0)
	var history: Array = data.get("history", [])
	history.push_front({"date": Time.get_date_string_from_system(), "place": place, "kills": kills})
	data.history = history.slice(0, 10)


static func owns(data: Dictionary, character: Dictionary) -> bool:
	if character.has("price"):
		return data.get("owned", []).has(character.name)
	return int(data.get("level", 1)) >= int(character.get("level", 1))


static func buy(data: Dictionary, character: Dictionary) -> bool:
	if owns(data, character) or not character.has("price") or int(data.get("coins", 0)) < int(character.price):
		return false
	data.coins = int(data.coins) - int(character.price)
	var owned: Array = data.get("owned", [])
	owned.append(character.name)
	data.owned = owned
	return true


static func apply_settings(data: Dictionary) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(data.get("volume", 1.0)), 0.0001)))
	Engine.max_fps = int(data.get("fps", 60))
