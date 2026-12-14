extends Node3D
class_name NpcSpawner

@export var npc_scene: PackedScene
@export var count: int = 12
@export var spawn_radius: float = 35.0
@export var npc_group_name: String = "npc"
@export var armed_chance: float = 0.15
@export var strong_chance: float = 0.25
@export var patrol_group_size: int = 3

var _npcs: Array[NPC] = []

func _ready() -> void:
	if npc_scene == null:
		npc_scene = load("res://scenes/npc/npc.tscn")
	_spawn_all()

func _spawn_all() -> void:
	var patrol_anchor := global_position
	var idx := 0
	while _npcs.size() < count:
		var inst := npc_scene.instantiate()
		var npc := inst as NPC
		if npc == null:
			continue
		var angle := randf() * TAU
		var r := randf_range(6.0, spawn_radius)
		var pos := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		npc.position = pos
		npc.is_strong = randf() < strong_chance
		npc.armed = randf() < armed_chance
		npc.max_health = 90.0 if npc.is_strong else 50.0
		npc.body_color = Color(randf_range(0.4, 0.8), randf_range(0.4, 0.8), randf_range(0.4, 0.8))
		if idx % patrol_group_size == 0 and idx + patrol_group_size <= count:
			npc.patrol_points = _make_patrol_route(patrol_anchor)
		add_child(npc)
		npc.add_to_group(npc_group_name)
		_npcs.append(npc)
		idx += 1

func _make_patrol_route(anchor: Vector3) -> Array:
	var route: Array = []
	var n := 4
	for i in n:
		var a := float(i) / float(n) * TAU
		var r := randf_range(8.0, 20.0)
		route.append(anchor + Vector3(cos(a) * r, 0.0, sin(a) * r))
	return route

func notify_gunshot(pos: Vector3) -> void:
	for npc in _npcs:
		if is_instance_valid(npc):
			npc.on_gunshot(pos)

func notify_weapon_drawn(drawer: Node3D) -> void:
	for npc in _npcs:
		if is_instance_valid(npc):
			npc.on_weapon_drawn(drawer)

func get_alive_count() -> int:
	var n := 0
	for npc in _npcs:
		if is_instance_valid(npc) and npc.state != NPC.State.DEAD:
			n += 1
	return n
