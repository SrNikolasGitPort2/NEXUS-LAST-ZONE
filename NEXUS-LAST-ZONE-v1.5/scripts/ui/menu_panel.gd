extends PanelContainer
## Telas de perfil, histórico, missões, passe, loja, coleção e ajustes.

const Graphics = preload("res://scripts/config/graphics.gd")
const Progress = preload("res://scripts/progression/progress.gd")
const Appearance = preload("res://scripts/character/appearance.gd")

var section := ""
var list := VBoxContainer.new()
var data: Dictionary


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var solid := StyleBoxFlat.new()
	solid.bg_color = Color(0.07, 0.09, 0.14)
	solid.set_content_margin_all(40)
	add_theme_stylebox_override("panel", solid)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	hide()


func open(what: String) -> void:
	section = what
	data = SaveService.load_data()
	Progress.refresh_now(data)
	show()
	_build()


func _build() -> void:
	for child in list.get_children():
		child.queue_free()
	_button("VOLTAR", hide)
	_text(section.to_upper())
	match section:
		"Perfil":
			_text("Nível %d  |  XP %d  |  Créditos %d" % [data.level, data.xp, data.coins])
			_text("Partidas %d  |  Vitórias %d  |  Abates %d" % [data.matches, data.wins, data.kills])
		"Histórico":
			if data.history.is_empty():
				_text("Nenhuma partida ainda.")
			for game in data.history:
				_text("%s  —  %dº lugar, %d abates" % [game.date, game.place, game.kills])
		"Missões":
			for mission in Progress.MISSIONS:
				var done := mini(int(data.missions.progress.get(mission.id, 0)), mission.goal)
				_text("%s  (%d/%d)  +%d créditos" % [mission.text, done, mission.goal, mission.coins])
		"Passe", "Loja", "Coleção":
			for character in Appearance.catalog().characters:
				var owned := Progress.owns(data, character)
				if section == "Passe" and character.has("level"):
					_text("Nível %d: %s %s" % [character.level, character.name, "(liberado)" if owned else ""])
				elif section == "Loja" and character.has("price"):
					if owned:
						_text("%s (comprado)" % character.name)
					else:
						_button("Comprar %s: %d créditos (você tem %d)" % [character.name, character.price, data.coins], _buy.bind(character))
				elif section == "Coleção" and owned:
					_text(character.name)
		"Configurações":
			_option("Sensibilidade", "sensitivity", [0.5, 0.75, 1.0, 1.5, 2.0])
			_option("Sensibilidade na mira", "aim_sensitivity", [0.5, 0.75, 1.0, 1.5, 2.0])
			_option("Gráficos", "graphics", [0, 1, 2, 3, 4], Graphics.NAMES)
			_option("Mostrar FPS", "show_fps", [true, false], ["Sim", "Não"])
			_option("Resolução automática", "auto_scale", [true, false], ["Sim", "Não"])
			_option("Volume", "volume", [0.0, 0.25, 0.5, 0.75, 1.0])
			_option("Limite de FPS", "fps", [30, 60, 90, 120])


func _buy(character: Dictionary) -> void:
	if Progress.buy(data, character):
		SaveService.save_data(data)
	_build()


func _option(title: String, key: String, values: Array, names: Array = []) -> void:
	var shown := str(data[key])
	for i in names.size():
		if is_equal_approx(float(values[i]), float(data[key])):
			shown = names[i]
	_button("%s: %s" % [title, shown], func() -> void:
		var next := 0
		for i in values.size():
			if is_equal_approx(float(values[i]), float(data[key])):
				next = (i + 1) % values.size()
		data[key] = values[next]
		SaveService.save_data(data)
		Progress.apply_settings(data)
		_build())


func _text(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 30)
	list.add_child(label)


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 70
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	list.add_child(button)
