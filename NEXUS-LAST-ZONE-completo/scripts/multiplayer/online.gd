extends Node3D
## Arena em rede local. O anfitrião simula tudo; os clientes só enviam comandos.

const Player = preload("res://scripts/character/player.gd")
const Rig = preload("res://scripts/character/camera_rig.gd")
const Level = preload("res://scripts/map/test_level.gd")
const Touch = preload("res://scripts/ui/touch_controls.gd")
const Weapon = preload("res://scripts/weapons/weapon.gd")
const Health = preload("res://scripts/gameplay/health.gd")
const Save = preload("res://scripts/save/save_service.gd")
const PORT := 24545
const MAX_CLIENTS := 7

var players := {}  # id -> {node, health, gun, input, kills, jumps, wait, target}
var local_input := true
var rig := Rig.new()
var touch := Touch.new()
var info := Label.new()
var menu := VBoxContainer.new()
var address := LineEdit.new()
var playing := false
var _jumps := 0
var _tick := 0


func _ready() -> void:
	add_child(Level.new())
	add_child(rig)
	rig.look(Vector2.ZERO)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(touch)
	var saver := Save.new()
	touch.apply(saver.load_data())
	saver.free()
	touch.set_enabled(false)
	touch.looked.connect(rig.look)
	touch.camera_pressed.connect(rig.cycle_distance)
	touch.jump_pressed.connect(func() -> void: _jumps += 1)
	touch.exit_pressed.connect(leave)
	info.position = Vector2(20, 140)
	info.add_theme_font_size_override("font_size", 24)
	layer.add_child(info)
	layer.add_child(menu)
	_button("CRIAR SALA", func() -> void: host(PORT))
	address.placeholder_text = "IP do anfitrião"
	address.custom_minimum_size = Vector2(420, 70)
	menu.add_child(address)
	_button("ENTRAR", func() -> void: join(address.text.strip_edges()))
	_button("VOLTAR", leave)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	multiplayer.connected_to_server.connect(_start)
	multiplayer.connection_failed.connect(_fail.bind("Não foi possível conectar."))
	multiplayer.server_disconnected.connect(_fail.bind("O anfitrião saiu."))
	multiplayer.peer_connected.connect(func(id: int) -> void:
		if multiplayer.is_server():
			add_fighter(id))
	multiplayer.peer_disconnected.connect(_remove)


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(420, 70)
	button.pressed.connect(action)
	menu.add_child(button)


func host(port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_CLIENTS)
	if error != OK:
		info.text = "Não foi possível criar a sala."
		return error
	multiplayer.multiplayer_peer = peer
	add_fighter(1)
	_start()
	return OK


func join(ip: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	if not ip.is_valid_ip_address() or peer.create_client(ip, PORT) != OK:
		info.text = "IP inválido."
		return
	multiplayer.multiplayer_peer = peer
	info.text = "Conectando..."


func leave() -> void:
	playing = false
	multiplayer.multiplayer_peer = null
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _fail(reason: String) -> void:
	multiplayer.multiplayer_peer = null
	for id in players.keys():
		_remove(id)
	playing = false
	touch.set_enabled(false)
	menu.show()
	info.text = reason


func _start() -> void:
	playing = true
	menu.hide()
	touch.set_enabled(true)


func add_fighter(id: int) -> Dictionary:
	var node := Player.new()
	node.position = Vector3(8, 0.3, 0).rotated(Vector3.UP, players.size() * TAU / 8.0)
	add_child(node)
	var gun := Weapon.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/weapons.json"))[2])
	players[id] = {"node": node, "health": Health.new(), "gun": gun, "input": {}, "kills": 0, "jumps": 0, "wait": 0.0, "target": node.position, "state": []}
	return players[id]


func _remove(id: int) -> void:
	if players.has(id):
		players[id].node.queue_free()
		players.erase(id)


func _read_input() -> Dictionary:
	var camera: Camera3D = rig.camera
	var forward := -camera.global_transform.basis.z
	return {"move": touch.move, "yaw": rig.yaw, "sprint": touch.sprint, "crouch": touch.crouch,
		"fire": touch.firing, "aim": forward, "jumps": _jumps}


@rpc("any_peer", "call_remote", "unreliable_ordered")
func send_input(input: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and players.has(id):
		players[id].input = input


func _physics_process(delta: float) -> void:
	if not playing:
		return
	if local_input and multiplayer.is_server():
		players[1].input = _read_input()
	elif local_input:
		send_input.rpc_id(1, _read_input())
	if not multiplayer.is_server():
		return
	for id in players:
		_simulate(id, delta)
	_tick += 1
	if _tick % 3 == 0:
		var states := {}
		for id in players:
			var p: Dictionary = players[id]
			var node: CharacterBody3D = p.node
			p.state = [node.position, node.visual.rotation.y, node.velocity, node.crouched, p.health.health, p.health.shield, p.gun.ammo, p.kills]
			states[id] = p.state
		snapshot.rpc(states)


## Só o anfitrião chega aqui. Nada do cliente é aceito sem verificação.
func _simulate(id: int, delta: float) -> void:
	var p: Dictionary = players[id]
	var node: CharacterBody3D = p.node
	var input: Dictionary = p.input
	if p.wait > 0.0:
		p.wait -= delta
		node.move_input = Vector2.ZERO
		if p.wait <= 0.0:
			p.health = Health.new()
			p.gun = Weapon.new(p.gun.data)
			node.position = Vector3(0, 0.5, 8)
			node.visual.rotation.x = 0.0
		return
	var move = input.get("move")
	var yaw = input.get("yaw")
	node.move_input = move.limit_length(1.0) if move is Vector2 and move.is_finite() else Vector2.ZERO
	if yaw is float and is_finite(yaw):
		node.look_yaw = yaw
	node.wants_sprint = is_same(input.get("sprint"), true)
	node.wants_crouch = is_same(input.get("crouch"), true)
	var jumps = input.get("jumps", 0)
	if jumps is int and jumps != p.jumps:
		p.jumps = jumps
		node.wants_jump = true
	var firing := is_same(input.get("fire"), true)
	node.combat_focus = firing
	var gun = p.gun
	if gun.ammo == 0:
		gun.reload()
	var aim = input.get("aim")
	if gun.update(delta, firing) and aim is Vector3 and aim.is_finite() and aim.length() > 0.5:
		# A origem é definida pelo anfitrião, nunca pelo cliente.
		var from := node.position + Vector3(0, 1.35, 0)
		var end: Vector3 = from + aim.normalized() * float(gun.data.range)
		var query := PhysicsRayQueryParameters3D.create(from, end, 0xFFFFFFFF, [node.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit:
			end = hit.position
			for other in players:
				var victim: Dictionary = players[other]
				if victim.node == hit.collider and victim.wait <= 0.0 and victim.health.damage(float(gun.data.damage)):
					victim.wait = 3.0
					victim.node.visual.rotation.x = PI / 2.0
					p.kills += 1
		shot.rpc(from, end)


@rpc("authority", "call_remote", "unreliable_ordered")
func snapshot(states: Dictionary) -> void:
	for id in players.keys():
		if not states.has(id):
			_remove(id)
	for id in states:
		var p: Dictionary = players[id] if players.has(id) else add_fighter(id)
		p.node.set_physics_process(false)
		p.state = states[id]


@rpc("authority", "call_local", "unreliable")
func shot(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.5:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.03, from.distance_to(to))
	var line := MeshInstance3D.new()
	line.mesh = mesh
	add_child(line)
	line.position = (from + to) / 2.0
	line.look_at(to)
	get_tree().create_timer(0.06).timeout.connect(line.queue_free)


func _process(delta: float) -> void:
	var me := multiplayer.get_unique_id() if playing else 0
	if not players.has(me):
		return
	if not multiplayer.is_server():
		for id in players:
			var p: Dictionary = players[id]
			if p.state.is_empty():
				continue
			var node: CharacterBody3D = p.node
			node.position = node.position.lerp(p.state[0], minf(delta * 15.0, 1.0))
			node.visual.rotation.y = lerp_angle(node.visual.rotation.y, p.state[1], minf(delta * 15.0, 1.0))
			node.visual.rotation.x = PI / 2.0 if p.state[4] <= 0.0 else 0.0
			node.visual.animate(delta, p.state[2].rotated(Vector3.UP, -p.state[1]), true, p.state[3])
	rig.position = players[me].node.position + Vector3(0, 1.6, 0)
	var state: Array = players[me].state
	if not state.is_empty():
		info.text = "Vida %d  Escudo %d  Munição %d  Abates %d  Jogadores %d" % [state[4], state[5], state[6], state[7], players.size()]
	if multiplayer.is_server():
		info.text += "\nSeu IP: " + local_ip()


func local_ip() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return "veja nas configurações do Wi-Fi"
