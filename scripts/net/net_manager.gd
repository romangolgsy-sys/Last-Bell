extends Node
class_name NetManager

## Мультиплеер через WebSocket-релей Render. Комнаты по 6-значному коду.
## Игроки вводят только код. До 4 человек.

signal room_created(code: String)
signal room_joined(code: String)
signal room_failed(reason: String)
signal peer_connected(peer_id: String)
signal peer_disconnected(peer_id: String)
signal remote_state_received(peer_id: String, state: Dictionary)

@export var relay_url: String = "wss://lastbell-rooms.onrender.com"
const SEND_INTERVAL := 0.05
const WORLD_INTERVAL := 0.12

var _ws: WebSocketPeer = null
var _connected: bool = false
var _connecting: bool = false
var _is_host: bool = false
var _room_code: String = ""
var _my_id: String = ""
var _peers: Dictionary = {}
var _pending_create: bool = false
var _pending_join_code: String = ""
var _send_timer: float = 0.0
var _world_timer: float = 0.0
var _local_player: Node3D = null
var _remote_nodes: Dictionary = {}
var _remote_vehicles: Dictionary = {}
var _remote_npcs: Dictionary = {}
var _remote_states: Dictionary = {}
var _retry_timer: float = 0.0
var _want_retry: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)

func set_relay_url(url: String) -> void:
	var u := url.strip_edges()
	if u == "":
		return
	if u.begins_with("https://"):
		u = "wss://" + u.substr(8)
	elif u.begins_with("http://"):
		u = "ws://" + u.substr(7)
	if not u.begins_with("wss://") and not u.begins_with("ws://"):
		u = "wss://" + u
	relay_url = u

func get_relay_url() -> String:
	return relay_url

func get_room_code() -> String:
	return _room_code

func is_host() -> bool:
	return _is_host

func is_active() -> bool:
	return _connected and _room_code != ""

func set_local_player(p: Node3D) -> void:
	_local_player = p

func _connect_to_relay() -> bool:
	if _connecting:
		return true
	_ws = WebSocketPeer.new()
	var err := _ws.connect_to_url(relay_url)
	if err != OK:
		room_failed.emit("Не удалось подключиться к серверу")
		_ws = null
		return false
	_connecting = true
	return true

func host_game() -> void:
	if _room_code != "":
		return
	_is_host = true
	_pending_create = true
	_pending_join_code = ""
	if _connected:
		_ws_send({"type": "create"})
	else:
		_connect_to_relay()

func join_game(code: String) -> void:
	if _room_code != "":
		return
	var c := code.strip_edges()
	if c.length() != 6 or not c.is_valid_int():
		room_failed.emit("Код должен быть 6 цифр")
		return
	_is_host = false
	_pending_create = false
	_pending_join_code = c
	if _connected:
		_ws_send({"type": "join", "code": c})
	else:
		_connect_to_relay()

func leave_game() -> void:
	_ws_send({"type": "leave"})
	if _ws:
		_ws.close()
	_ws = null
	_connected = false
	_connecting = false
	_is_host = false
	_room_code = ""
	_my_id = ""
	_peers.clear()
	_remote_states.clear()
	for n in _remote_nodes.values():
		if is_instance_valid(n):
			n.queue_free()
	_remote_nodes.clear()
	for v in _remote_vehicles.values():
		if is_instance_valid(v):
			v.queue_free()
	_remote_vehicles.clear()
	for n in _remote_npcs.values():
		if is_instance_valid(n):
			n.queue_free()
	_remote_npcs.clear()
	_want_retry = false

func _ws_send(obj: Dictionary) -> void:
	if _ws == null:
		return
	var state := _ws.get_ready_state()
	if state != WebSocketPeer.STATE_OPEN:
		return
	_ws.send_text(JSON.stringify(obj))

func _process(delta: float) -> void:
	if _ws:
		_ws.poll()
		var state := _ws.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			if not _connected:
				_connected = true
				_connecting = false
				if _pending_create:
					_pending_create = false
					_ws_send({"type": "create"})
				elif _pending_join_code != "":
					var c := _pending_join_code
					_pending_join_code = ""
					_ws_send({"type": "join", "code": c})
			while _ws.get_available_packet_count() > 0:
				var raw := _ws.get_packet().get_string_from_utf8()
				var parsed = JSON.parse_string(raw)
				if typeof(parsed) == TYPE_DICTIONARY:
					_handle_message(parsed)
		elif state == WebSocketPeer.STATE_CLOSED:
			var had_room := _room_code != ""
			_ws = null
			_connected = false
			_connecting = false
			if had_room:
				room_failed.emit("Соединение с сервером потеряно")
			_room_code = ""
			_my_id = ""
			_peers.clear()
	if not is_active():
		return
	_send_timer -= delta
	if _send_timer <= 0.0:
		_send_timer = SEND_INTERVAL
		_send_local()
	_world_timer -= delta
	if _world_timer <= 0.0:
		_world_timer = WORLD_INTERVAL
		if _is_host:
			_broadcast_world()

func _handle_message(msg: Dictionary) -> void:
	var t := String(msg.get("type", ""))
	match t:
		"created":
			_room_code = String(msg.get("code", ""))
			_my_id = String(msg.get("id", ""))
			room_created.emit(_room_code)
		"joined":
			_room_code = String(msg.get("code", ""))
			_my_id = String(msg.get("id", ""))
			room_joined.emit(_room_code)
		"error":
			room_failed.emit(String(msg.get("reason", "Ошибка комнаты")))
		"peer_joined":
			var pid := String(msg.get("id", ""))
			_peers[pid] = true
			peer_connected.emit(pid)
		"peer_left":
			var pid2 := String(msg.get("id", ""))
			_peers.erase(pid2)
			_remote_states.erase(pid2)
			if _remote_nodes.has(pid2):
				var n = _remote_nodes[pid2]
				if is_instance_valid(n):
					n.queue_free()
				_remote_nodes.erase(pid2)
			peer_disconnected.emit(pid2)
		"data":
			var from := String(msg.get("from", ""))
			var payload = msg.get("payload", null)
			if typeof(payload) == TYPE_DICTIONARY:
				_handle_payload(from, payload)

func _handle_payload(from: String, p: Dictionary) -> void:
	var t := String(p.get("type", ""))
	if t == "player":
		_remote_states[from] = p
		_apply_remote_player(from, p)
		remote_state_received.emit(from, p)
	elif t == "world":
		_apply_world(p)

func _send_local() -> void:
	if _local_player == null or not is_instance_valid(_local_player):
		return
	var state := {
		"type": "player",
		"pos": [_local_player.global_position.x, _local_player.global_position.y, _local_player.global_position.z],
		"rot": _local_player.rotation.y,
		"health": Game.health
	}
	_ws_send({"type": "data", "payload": state})

func _broadcast_world() -> void:
	var vehicles := []
	var vlist := get_tree().get_nodes_in_group("vehicle")
	for i in vlist.size():
		var v = vlist[i]
		if v is Vehicle and (v as Vehicle).driver == null:
			vehicles.append({"i": i, "pos": [v.global_position.x, v.global_position.y, v.global_position.z], "rot": v.rotation.y})
	var npcs := []
	var nlist := get_tree().get_nodes_in_group("npc")
	for i in nlist.size():
		var n = nlist[i]
		if n is NPC and (n as NPC).state != NPC.State.DEAD:
			npcs.append({"i": i, "pos": [n.global_position.x, n.global_position.y, n.global_position.z], "rot": n.rotation.y})
	_ws_send({"type": "data", "payload": {"type": "world", "vehicles": vehicles, "npcs": npcs}})

func _apply_remote_player(id: String, p: Dictionary) -> void:
	if id == "" or id == _my_id:
		return
	if not _remote_nodes.has(id):
		var scene := get_tree().current_scene
		if scene == null:
			return
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.35
		cm.height = 1.8
		mi.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(randf(), randf(), randf())
		mi.material_override = mat
		scene.add_child(mi)
		_remote_nodes[id] = mi
	var node: Node3D = _remote_nodes[id]
	if node and is_instance_valid(node):
		var pos = p.get("pos", null)
		if pos is Array and pos.size() == 3:
			var target := Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
			node.global_position = node.global_position.lerp(target, 0.35)
		node.rotation.y = lerp_angle(node.rotation.y, float(p.get("rot", 0.0)), 0.35)

func _apply_world(p: Dictionary) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var vehicles = p.get("vehicles", [])
	if typeof(vehicles) == TYPE_ARRAY:
		for vd in vehicles:
			if typeof(vd) != TYPE_DICTIONARY:
				continue
			var idx := int(vd.get("i", 0))
			var key := "v_%d" % idx
			if not _remote_vehicles.has(key):
				var copy := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(1.9, 1.2, 4.2)
				copy.mesh = bm
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.3, 0.3, 0.35)
				copy.material_override = mat
				scene.add_child(copy)
				_remote_vehicles[key] = copy
			var node: Node3D = _remote_vehicles[key]
			if node and is_instance_valid(node):
				var pos = vd.get("pos", null)
				if pos is Array and pos.size() == 3:
					node.global_position = node.global_position.lerp(Vector3(float(pos[0]), float(pos[1]), float(pos[2])), 0.3)
				node.rotation.y = lerp_angle(node.rotation.y, float(vd.get("rot", 0.0)), 0.3)
	var npcs = p.get("npcs", [])
	if typeof(npcs) == TYPE_ARRAY:
		for nd in npcs:
			if typeof(nd) != TYPE_DICTIONARY:
				continue
			var idx := int(nd.get("i", 0))
			var key := "n_%d" % idx
			if not _remote_npcs.has(key):
				var copy := MeshInstance3D.new()
				var cm := CapsuleMesh.new()
				cm.radius = 0.32
				cm.height = 1.7
				copy.mesh = cm
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.55, 0.6, 0.7)
				copy.material_override = mat
				scene.add_child(copy)
				_remote_npcs[key] = copy
			var node: Node3D = _remote_npcs[key]
			if node and is_instance_valid(node):
				var pos = nd.get("pos", null)
				if pos is Array and pos.size() == 3:
					node.global_position = node.global_position.lerp(Vector3(float(pos[0]), float(pos[1]), float(pos[2])), 0.3)
				node.rotation.y = lerp_angle(node.rotation.y, float(nd.get("rot", 0.0)), 0.3)
