extends Node3D
class_name WorldRoot

## Корень мира. Спавнит игрока в точке с именем из SceneRouter.spawn_point_name.
## Держит ссылку на игрока и служебные маркеры.

signal player_spawned(player: Node3D)

const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"

var player: Node3D = null

func _ready() -> void:
	_spawn_player()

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
	var spawn := _find_spawn_marker(SceneRouter.spawn_point_name)
	if spawn:
		player.global_transform = spawn.global_transform
		player_spawned.emit(player)

func _find_spawn_marker(spawn_name: String) -> Marker3D:
	if spawn_name != "":
		var named := find_child(spawn_name, true, false) as Marker3D
		if named:
			return named
	return find_child("StartSpawn", true, false) as Marker3D
