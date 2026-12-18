extends Node
class_name NetManager

## Мультиплеер по коду комнаты через GitHub Issues + WebRTC (STUN).
## Хост создаёт issue, клиенты шлют offer/answer/ice комментариями.

signal room_created(code: String)
signal room_joined()
signal room_failed(reason: String)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal remote_state_received(peer_id: int, state: Dictionary)

const STUN_URLS := ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"]
const POLL_INTERVAL := 1.2
const SEND_INTERVAL := 0.05
const WORLD_INTERVAL := 0.12

var signaling: GithubSignaling
var is_host_flag: bool = false
var room_code: String = ""
var _issue_number: int = -1

var _connections: Dictionary = {}
var _channels: Dictionary = {}
var _pending_answers: Dictionary = {}
var _processed_comments: Dictionary = {}
var _remote_states: Dictionary = {}
var _poll_timer: float = 0.0
var _send_timer: float = 0.0
var _world_timer: float = 0.0
var _local_player: Node3D = null
var _remote_nodes: Dictionary = {}
var _remote_vehicles: Dictionary = {}
var _remote_npcs: Dictionary = {}
var _my_client_id: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	signaling = GithubSignaling.new()
	signaling.name = "GithubSignaling"
	add_child(signaling)

func configure(owner_name: String, repo: String, token: String) -> void:
	signaling.setup(owner_name, repo, token)

func _has_active() -> bool:
	return _issue_number > 0

func get_room_code() -> String:
	return room_code

func is_host() -> bool:
	return is_host_flag

func is_active() -> bool:
	return _issue_number > 0

func set_local_player(p: Node3D) -> void:
	_local_player = p

func _make_code() -> String:
	var s := ""
	for i in 6:
		s += str(randi() % 10)
	return s

func _make_client_id() -> String:
	return "c%d_%d" % [randi() % 100000, Time.get_ticks_msec() % 100000]

func host_game() -> void:
	if is_active():
		return
	room_code = _make_code()
	var issue := await signaling.create_room_issue(room_code)
	if issue <= 0:
		room_failed.emit("Не создать комнату (проверь токен и repo)")
		return
	_issue_number = issue
	is_host_flag = true
	room_created.emit(room_code)
	set_process(true)

func join_game(code: String) -> void:
	if is_active():
		return
	room_code = code.strip_edges()
	if room_code.length() != 6:
		room_failed.emit("Код 6 цифр")
		return
	var issue := await signaling.find_issue_by_code(room_code)
	if issue <= 0:
		room_failed.emit("Комната не найдена")
		return
	_issue_number = issue
	is_host_flag = false
	_my_client_id = _make_client_id()
	room_joined.emit()
	_make_client_peer()

func leave_game() -> void:
	for ch in _channels.values():
		if ch is WebRTCDataChannel:
			(ch as WebRTCDataChannel).close()
	for c in _connections.values():
		if c is WebRTCPeerConnection:
			(c as WebRTCPeerConnection).close()
	_channels.clear()
	_connections.clear()
	_pending_answers.clear()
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
	_remote_states.clear()
	_issue_number = -1
	room_code = ""
	is_host_flag = false

func _make_peer() -> WebRTCPeerConnection:
	var pc := WebRTCPeerConnection.new()
	var cfg := {"iceServers": []}
	var servers: Array = []
	for u in STUN_URLS:
		servers.append({"urls": [u]})
	cfg["iceServers"] = servers
	pc.initialize(cfg)
	return pc

func _make_client_peer() -> void:
	var pc := _make_peer()
	var cid := _my_client_id
	pc.session_description_created.connect(_on_client_sdp.bind(cid))
	pc.ice_candidate_created.connect(_on_client_ice.bind(cid))
	_connections[cid] = pc
	var dc := pc.create_data_channel("game", {})
	if dc:
		_channels[cid] = dc
	pc.create_offer()

func _on_client_sdp(type: String, sdp: String, cid: String) -> void:
	if type == "offer":
		var pc: WebRTCPeerConnection = _connections.get(cid)
		if pc:
			pc.set_local_description(type, sdp)
		await signaling.post_comment(_issue_number, {"type": "offer", "from": cid, "sdp": sdp})

func _on_client_ice(media: String, index: int, name: String, cid: String) -> void:
	await signaling.post_comment(_issue_number, {"type": "ice", "from": cid, "media": media, "index": index, "name": name})

func _host_peer_for_client(cid: String, offer_sdp: String) -> void:
	var pc := _make_peer()
	pc.session_description_created.connect(_on_host_sdp.bind(cid))
	pc.ice_candidate_created.connect(_on_host_ice.bind(cid))
	pc.data_channel_received.connect(_on_host_channel.bind(cid))
	_connections[cid] = pc
	pc.set_remote_description("offer", offer_sdp)
	pc.create_answer()

func _on_host_sdp(type: String, sdp: String, cid: String) -> void:
	if type == "answer":
		var pc: WebRTCPeerConnection = _connections.get(cid)
		if pc:
			pc.set_local_description(type, sdp)
		await signaling.post_comment(_issue_number, {"type": "answer", "from": "host", "to": cid, "sdp": sdp})

func _on_host_ice(media: String, index: int, name: String, cid: String) -> void:
	await signaling.post_comment(_issue_number, {"type": "ice", "from": "host", "to": cid, "media": media, "index": index, "name": name})

func _on_host_channel(channel: WebRTCDataChannel, cid: String) -> void:
	_channels[cid] = channel
	peer_connected.emit(hash(cid))

func _process(delta: float) -> void:
	if not is_active():
		return
	for pc in _connections.values():
		if pc is WebRTCPeerConnection:
			(pc as WebRTCPeerConnection).poll()
	_poll_timer -= delta
	if _poll_timer <= 0.0:
		_poll_timer = POLL_INTERVAL
		_poll_signaling()
	_poll_channels()
	_send_timer -= delta
	if _send_timer <= 0.0:
		_send_timer = SEND_INTERVAL
		_send_local()
	_world_timer -= delta
	if _world_timer <= 0.0:
		_world_timer = WORLD_INTERVAL
		if is_host_flag:
			_broadcast_world()

func _poll_signaling() -> void:
	if _issue_number <= 0:
		return
	var comments := await signaling.get_comments(_issue_number)
	if comments.is_empty():
		return
	for c in comments:
		var id := int(c.id)
		if _processed_comments.has(id):
			continue
		_processed_comments[id] = true
		var p: Dictionary = c.packet
		var t := String(p.get("type", ""))
		if is_host_flag:
			if t == "offer":
				var cid := String(p.get("from", ""))
				if cid != "" and not _connections.has(cid):
					_host_peer_for_client(cid, String(p.get("sdp", "")))
			elif t == "ice" and String(p.get("from", "")) != "host":
				var cid := String(p.get("from", ""))
				var pc: WebRTCPeerConnection = _connections.get(cid)
				if pc:
					pc.add_ice_candidate(String(p.get("media", "audio")), int(p.get("index", 0)), String(p.get("name", "")))
		else:
			if t == "answer" and String(p.get("to", "")) == _my_client_id:
				var pc: WebRTCPeerConnection = _connections.get(_my_client_id)
				if pc:
					pc.set_remote_description("answer", String(p.get("sdp", "")))
			elif t == "ice" and String(p.get("to", "")) == _my_client_id:
				var pc: WebRTCPeerConnection = _connections.get(_my_client_id)
				if pc:
					pc.add_ice_candidate(String(p.get("media", "audio")), int(p.get("index", 0)), String(p.get("name", "")))

func _send_on_channel(ch: WebRTCDataChannel, packet: Dictionary) -> void:
	if ch == null:
		return
	if ch.get_ready_state() != WebRTCDataChannel.STATE_OPEN:
		return
	var text := JSON.stringify(packet)
	ch.put_packet(text.to_utf8_buffer())

func _send_local() -> void:
	if _local_player == null or not is_instance_valid(_local_player):
		return
	var state := {
		"type": "player",
		"id": _my_client_id if not is_host_flag else "host",
		"pos": [_local_player.global_position.x, _local_player.global_position.y, _local_player.global_position.z],
		"rot": _local_player.rotation.y,
		"health": Game.health
	}
	if is_host_flag:
		for cid in _channels.keys():
			_send_on_channel(_channels[cid], state)
	else:
		var ch: WebRTCDataChannel = _channels.get(_my_client_id)
		if ch:
			_send_on_channel(ch, state)
		_broadcast_player_to_host(state)

func _broadcast_player_to_host(state: Dictionary) -> void:
	var ch: WebRTCDataChannel = _channels.get(_my_client_id)
	if ch:
		_send_on_channel(ch, state)

func _broadcast_world() -> void:
	if not is_host_flag:
		return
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
	var packet := {"type": "world", "vehicles": vehicles, "npcs": npcs, "states": _remote_states}
	for cid in _channels.keys():
		_send_on_channel(_channels[cid], packet)

func _poll_channels() -> void:
	for cid in _channels.keys():
		var ch: WebRTCDataChannel = _channels[cid]
		if ch == null:
			continue
		while ch.get_available_packet_count() > 0:
			var bytes := ch.get_packet()
			if bytes.size() == 0:
				continue
			var text := bytes.get_string_from_utf8()
			var parsed = JSON.parse_string(text)
			if typeof(parsed) != TYPE_DICTIONARY:
				continue
			_handle_packet(parsed)

func _handle_packet(p: Dictionary) -> void:
	var t := String(p.get("type", ""))
	if t == "player":
		var id := String(p.get("id", ""))
		_remote_states[id] = p
		_apply_remote_player(id, p)
		remote_state_received.emit(hash(id), p)
	elif t == "world":
		_apply_world(p)

func _apply_remote_player(id: String, p: Dictionary) -> void:
	if id == "" or id == "host" and is_host_flag:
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
					node.global_position = node.global_position.lerp(Vector3(float(pos[0]), float(pos
