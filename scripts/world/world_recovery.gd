extends Node
class_name WorldRecovery

## Восстановление окружения. Трупы, кровь, разбитое стекло убираются/восстанавливаются
## через 60 секунд, но таймер запускается только когда игрок отошёл на 100+ метров.

signal corpse_removed(npc: NPC)
signal glass_restored(position: Vector3)
signal blood_cleaned(position: Vector3)

const RECOVERY_TIME := 60.0
const AWAY_DISTANCE := 100.0

var _pending: Array = []
var _glass_originals: Dictionary = {}
var _player: Node3D = null

func _ready() -> void:
	call_deferred("_hook_all")

func _hook_all() -> void:
	for n in get_tree().get_nodes_in_group("npc"):
		if n is NPC and not (n as NPC).died.is_connected(_on_npc_died):
			(n as NPC).died.connect(_on_npc_died)
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is NPC:
		var npc := node as NPC
		if not npc.died.is_connected(_on_npc_died):
			npc.died.connect(_on_npc_died)

func _on_npc_died(npc: NPC) -> void:
	_pending.append({"type": "corpse", "node": npc, "pos": npc.global_position, "timer": RECOVERY_TIME, "armed": false})

func register_blood(pos: Vector3) -> void:
	_pending.append({"type": "blood", "pos": pos, "timer": RECOVERY_TIME, "armed": false})

func register_glass(node: Node3D, original_visible: bool = true) -> void:
	if node == null:
		return
	_glass_originals[node] = original_visible
	_pending.append({"type": "glass", "node": node, "pos": node.global_position, "timer": RECOVERY_TIME, "armed": false})

func _get_player() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	return _player

func _process(delta: float) -> void:
	if _pending.is_empty():
		return
	var player := _get_player()
	for entry in _pending.duplicate():
		var pos: Vector3 = entry.get("pos", Vector3.ZERO)
		if not entry.get("armed", false):
			if player == null:
				continue
			if player.global_position.distance_to(pos) >= AWAY_DISTANCE:
				entry["armed"] = true
			else:
				continue
		entry["timer"] = float(entry["timer"]) - delta
		if entry["timer"] > 0.0:
			continue
		match entry.type:
			"corpse":
				var npc: NPC = entry.node
				if npc and is_instance_valid(npc):
					corpse_removed.emit(npc)
					npc.queue_free()
			"blood":
				blood_cleaned.emit(pos)
			"glass":
				var node: Node3D = entry.node
				if node and is_instance_valid(node):
					node.visible = _glass_originals.get(node, true)
					glass_restored.emit(node.global_position)
					_glass_originals.erase(node)
		_pending.erase(entry)
