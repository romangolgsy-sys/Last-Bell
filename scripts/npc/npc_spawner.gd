extends Node3D
class_name NpcSpawner

## Спавнер NPC. Плодит капсулы в радиусе и слушает выстрелы игрока.

@export var npc_scene: PackedScene
@export var count: int = 12
@export var spawn_radius: float = 35.0
@export var npc_group_name: String = "npc"

var _npcs: Array[NPC] = []

func _ready() -> void:
	if npc_scene == null:
		npc_scene = load("res://scenes/npc/npc.tscn")
	_spawn_all()

func _spawn_all() -> void:
	for i in count:
		var inst := npc_scene.instantiate()
		var npc := inst as NPC
		if npc == null:
			continue
		var angle := randf() * TAU
		var r := randf_range(6.0, spawn_radius)
		var pos := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		npc.position = pos
		npc.is_strong = randf() < 0.25
		npc.max_health = 90.0 if npc.is_strong else 50.0
		npc.body_color = Color(randf_range(0.4, 0.8), randf_range(0.4, 0.8), randf_range(0.4, 0.8))
		add_child(npc)
		npc.add_to_group(npc_group_name)
		_npcs.append(npc)

func notify_gunshot(pos: Vector3) -> void:
	for npc in _npcs:
		if is_instance_valid(npc):
			npc.on_gunshot(pos)
