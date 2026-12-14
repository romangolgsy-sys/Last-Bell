extends Node3D
class_name WorldRoot

signal player_spawned(player: Node3D)

const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"

var player: Node3D = null
var detector: InteractDetector = null
var inventory: Inventory = null

func _ready() -> void:
	_spawn_player()
	_bind_hud()

func _spawn_player() -> void:
	var packed: PackedScene = load(PLAYER_SCENE_PATH)
	if packed == null:
		push_error("WorldRoot: не найден player.tscn")
		return
	var inst := packed.instantiate()
	player = inst as Node3D
	if player == null:
		push_error("WorldRoot: player.tscn не Node3D")
		return
	add_child(player)
	detector = player.get_node_or_null("InteractDetector") as InteractDetector
	inventory = player.get_node_or_null("Inventory") as Inventory
	var spawn := _find_spawn_marker(SceneRouter.spawn_point_name)
	if spawn:
		player.global_transform = spawn.global_transform
	player_spawned.emit(player)

func _bind_hud() -> void:
	if detector:
		var hud_interact := get_node_or_null("HUD/InteractBox") as Control
		if hud_interact and hud_interact.has_method("bind_detector"):
			hud_interact.bind_detector(detector)
	if inventory:
		var hud_inv := get_node_or_null("HUD/InventoryPanel") as Control
		if hud_inv and hud_inv.has_method("bind_inventory"):
			hud_inv.bind_inventory(inventory)

func _find_spawn_marker(spawn_name: String) -> Marker3D:
	if spawn_name != "":
		var named := find_child(spawn_name, true, false) as Marker3D
		if named:
			return named
	return find_child("StartSpawn", true, false) as Marker3D
