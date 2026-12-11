extends PanelContainer
## Mochila: equipar, usar e largar.

signal closed

var combat: Node
var list := VBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 220
	offset_right = -220
	offset_top = 40
	offset_bottom = -40
	var scroll := ScrollContainer.new()
	add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	hide()


func open() -> void:
	show()
	refresh()


func _close() -> void:
	hide()
	closed.emit()


func refresh() -> void:
	for child in list.get_children():
		child.queue_free()
	var bag = combat.inventory
	_row("MOCHILA", {"FECHAR": _close})
	for i in bag.weapons.size():
		var weapon = bag.weapons[i]
		_row("%s [%s]" % [weapon.data.name, bag.config.rarities[weapon.data.rarity].name],
			{"EQUIPAR": combat.equip.bind(i), "LARGAR": combat.drop_weapon.bind(i)})
	for id in bag.counts:
		if bag.counts[id] > 0:
			var actions := {"LARGAR": combat.drop_item.bind(id)}
			if id != "vest" and id != "grenade":
				actions["USAR"] = combat.use.bind(id)
			_row("%s x%d" % [bag.config.items[id].name, bag.counts[id]], actions)
	for type in bag.ammo:
		_row("Munição %s: %d" % [type, bag.ammo[type]], {})


func _row(text: String, actions: Dictionary) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 26)
	row.add_child(label)
	for action in actions:
		var button := Button.new()
		button.text = action
		button.custom_minimum_size = Vector2(150, 60)
		var callback: Callable = actions[action]
		button.pressed.connect(func() -> void:
			callback.call()
			if visible:
				refresh())
		row.add_child(button)
	list.add_child(row)
