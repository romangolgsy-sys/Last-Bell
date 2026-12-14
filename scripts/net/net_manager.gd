extends Node
class_name NetManager

signal room_created(code: String)
signal room_joined()
signal room_failed(reason: String)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal remote_state_received(peer_id: int, state: Dictionary)

const MAX_PLAYERS := 4
const DEFAULT_PORT := 24565
const PORT_RANGE_MIN := 24565
const PORT_RANGE_MAX := 24595
const TICK_RATE := 20.0
const STATE_SEND_INTERVAL := 1.0 / TICK_RATE

var _peer: ENetMultiplayerPeer = null
var _is_host: bool = false
var _room_code: String = ""
var _room_port: int = 0
var _send_timer: float = 0.0
var _local_player: Node3D = null
var _remote_players: Dictionary = {}

func _ready() -> void:
	if multiplayer:
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		multiplayer.server_disconnected.connect(_on_server_disconnected)

func _has_net_peer() -> bool:
	if multiplayer == null:
		return false
	var p := multiplayer.multiplayer_peer
	if p == null:
		return false
	if p is OfflineMultiplayerPeer:
		return false
	return true

func host_game() -> void:
	if _peer != null:
		return
	_room_port = randi_range(PORT_RANGE_MIN, PORT_RANGE_MAX)
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(_room_port, MAX_PLAYERS)
	if err != OK:
		room_failed.emit("Не удалось создать комнату")
		_peer = null
		return
	multiplayer.multiplayer_peer = _peer
	_is_host = true
	_room_code = _generate_room_code()
	room_created.emit(_room_code)

func join_game(code: String) -> void:
	if _peer != null:
		return
	if code.length() != 6:
		room_failed.emit("Код должен быть 6 цифр")
		return
	var port := _port_from_code(code)
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client("127.0.0.1", port)
	if err != OK:
		room_failed.emit("Не удалось подключиться")
		_peer = null
		return
	multiplayer.multiplayer_peer = _peer
	_is_host = false
	_room_code = code
	room_joined.emit()

func leave_game() -> void:
	if _peer == null:
		return
	_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = null
	_is_host = false
	_room_code = ""
	for p in _remote_players.values():
		if is_instance_valid(p):
			p.queue_free()
	_remote_players.clear()

func _generate_room_code() -> String:
	var port := _room_port
	return "1%05d" % (port % 100000)

func _port_from_code(code: String) -> int:
	var n := int(code) - 100000
	if n < 0:
		n = 0
	return PORT_RANGE_MIN + (n % (PORT_RANGE_MAX - PORT_RANGE_MIN + 1))

func get_room_code() -> String:
	return _room_code

func is_host() -> bool:
	return _is_host

func is_active() -> bool:
	return _peer != null

func _process(delta: float) -> void:
	if _peer == null or not _has_net_peer():
		return
	_send_timer -= delta
	if _send_timer <= 0.0:
		_send_timer = STATE_SEND_INTERVAL
		_send_local_state()

func set_local_player(p: Node3D) -> void:
	_local_player = p

func _send_local_state() -> void:
	if _local_player == null or not is_instance_valid(_local_player):
		return
	var state := {
		"pos": _local_player.global_position,
		"vel": _local_player.get("velocity") if _local_player is CharacterBody3D else Vector3.ZERO,
		"health": Game.health
	}
	if _is_host:
		rpc("_receive_state", 0, state)
	else:
		rpc_id(1, "_receive_state", multiplayer.get_unique_id(), state)

@rpc("any_peer", "unreliable")
func _receive_state(sender_id: int, state: Dictionary) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if peer_id == 0:
		peer_id = sender_id
	remote_state_received.emit(peer_id, state)
	_apply_remote_state(peer_id, state)

func _apply_remote_state(peer_id: int, state: Dictionary) -> void:
	if not _remote_players.has(peer_id):
		_spawn_remote_player(peer_id)
	var p: Node3D = _remote_players[peer_id]
	if p and is_instance_valid(p):
		var pos = state.get("pos", null)
		if pos is Vector3:
			p.global_position = p.global_position.lerp(pos, 0.35)

func _spawn_remote_player(peer_id: int) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.8
	mesh.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(randf(), randf(), randf())
	mesh.material_override = mat
	scene.add_child(mesh)
	_remote_players[peer_id] = mesh

func _on_peer_connected(peer_id: int) -> void:
	peer_connected.emit(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	peer_disconnected.emit(peer_id)
	if _remote_players.has(peer_id):
		var p = _remote_players[peer_id]
		if is_instance_valid(p):
			p.queue_free()
		_remote_players.erase(peer_id)

func _on_server_disconnected() -> void:
	leave_game()
	room_failed.emit("Сервер отключился")
