extends Control
## Menu principal.

const Progress = preload("res://scripts/progression/progress.gd")
const Panel_ = preload("res://scripts/ui/menu_panel.gd")

@onready var status: Label = $Status

var grid := GridContainer.new()
var panel := Panel_.new()


func _ready() -> void:
	if GameState.current != GameState.State.MENU:
		GameState.change_to(GameState.State.MENU)
	Progress.apply_settings(SaveService.load_data())
	status.text = "NEXUS: LAST ZONE  v1.5"
	status.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	status.offset_top = 60
	status.add_theme_font_size_override("font_size", 56)
	grid.columns = 4
	add_child(grid)
	_button("JOGAR PARTIDA", _start.bind("res://scenes/match.tscn"))
	_button("EXPLORAR ILHA", _start.bind("res://scenes/island.tscn"))
	_button("ONLINE (WI-FI)", func() -> void: get_tree().change_scene_to_file("res://scenes/online.tscn"))
	_button("TREINAR", _start.bind("res://scenes/training.tscn"))
	_button("PERSONAGENS", func() -> void: get_tree().change_scene_to_file("res://scenes/characters.tscn"))
	_button("CONTROLES", func() -> void: get_tree().change_scene_to_file("res://scenes/controls.tscn"))
	var names := ["Fácil", "Normal", "Difícil"]
	var level := _button("Bots: " + names[GameState.difficulty], Callable())
	level.pressed.connect(func() -> void:
		GameState.difficulty = (GameState.difficulty + 1) % 3
		level.text = "Bots: " + names[GameState.difficulty])
	var mode := _button("Solo" if GameState.team_size == 1 else "Dupla", Callable())
	mode.pressed.connect(func() -> void:
		GameState.team_size = 3 - GameState.team_size
		mode.text = "Solo" if GameState.team_size == 1 else "Dupla")
	for section in ["Perfil", "Histórico", "Missões", "Passe", "Loja", "Coleção", "Configurações"]:
		_button(section, panel.open.bind(section))
	grid.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	add_child(panel)
	EventBus.app_booted.emit()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(290, 80)
	button.add_theme_font_size_override("font_size", 30)
	if action.is_valid():
		button.pressed.connect(action)
	grid.add_child(button)
	return button


func _start(scene: String) -> void:
	GameState.change_to(GameState.State.LOBBY)
	GameState.change_to(GameState.State.MATCH)
	get_tree().change_scene_to_file(scene)
