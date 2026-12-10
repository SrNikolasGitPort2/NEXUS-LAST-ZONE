extends Control
## Cena inicial: confere os serviços e entra no estado MENU.

@onready var status: Label = $Status


func _ready() -> void:
	var config_ok := not ConfigService.data.is_empty()
	var save_ok := SaveService.save_data(SaveService.load_data())
	var state_ok := GameState.current == GameState.State.MENU or GameState.change_to(GameState.State.MENU)
	status.text = "NEXUS: LAST ZONE\nPartida contra bots\n\nConfiguração: %s\nSalvamento: %s\nEstados: %s" % [
		_mark(config_ok), _mark(save_ok), _mark(state_ok)]
	var play := Button.new()
	play.text = "TREINAR"
	play.add_theme_font_size_override("font_size", 36)
	add_child(play)
	play.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	play.offset_left -= 180
	play.offset_right -= 180
	play.pressed.connect(_start.bind("res://scenes/training.tscn"))
	var explore := Button.new()
	explore.text = "EXPLORAR ILHA"
	explore.add_theme_font_size_override("font_size", 36)
	add_child(explore)
	explore.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	explore.offset_left += 180
	explore.offset_right += 180
	explore.pressed.connect(_start.bind("res://scenes/island.tscn"))
	var options := HBoxContainer.new()
	add_child(options)
	var start := Button.new()
	start.text = "JOGAR PARTIDA"
	start.pressed.connect(_start.bind("res://scenes/match.tscn"))
	var level := Button.new()
	var names := ["Fácil", "Normal", "Difícil"]
	level.text = "Bots: " + names[GameState.difficulty]
	level.pressed.connect(func() -> void:
		GameState.difficulty = (GameState.difficulty + 1) % 3
		level.text = "Bots: " + names[GameState.difficulty])
	var mode := Button.new()
	mode.text = "Solo" if GameState.team_size == 1 else "Dupla"
	mode.pressed.connect(func() -> void:
		GameState.team_size = 3 - GameState.team_size
		mode.text = "Solo" if GameState.team_size == 1 else "Dupla")
	var characters := Button.new()
	characters.text = "PERSONAGENS"
	characters.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/characters.tscn"))
	for button in [start, level, mode, characters]:
		button.add_theme_font_size_override("font_size", 36)
		options.add_child(button)
	options.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 80)
	EventBus.app_booted.emit()


func _start(scene: String) -> void:
	GameState.change_to(GameState.State.LOBBY)
	GameState.change_to(GameState.State.MATCH)
	get_tree().change_scene_to_file(scene)


func _mark(ok: bool) -> String:
	return "OK" if ok else "FALHOU"
