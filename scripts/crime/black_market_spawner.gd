extends Node3D
class_name BlackMarketSpawner

## Спавнит барыгу в одном из тёмных районов (трущобы/красный квартал/промзона).

@export var npc_scene_path: String = "res://scenes/npc/npc.tscn"
@export var spawn_district: String = "slums"

func _ready() -> void:
	call_deferred("_spawn_dealer")

func _spawn_dealer() -> void:
	if not ResourceLoader.exists(npc_scene_path):
		return
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	var pos := Vector3(-160, 0.2, -160)
	if dm:
		var d := dm.get_district(spawn_district)
		if d:
			pos = d.spawn_point + Vector3(6, 0.2, 6)
	var inst := (load(npc_scene_path) as PackedScene).instantiate()
	var npc := inst as NPC
	if npc == null:
		return
	npc.position = pos
	npc.walk_speed = 0.0
	npc.max_health = 120.0
	npc.body_color = Color(0.18, 0.16, 0.14)
	npc.add_to_group("black_market_dealer")
	npc.set_script(load("res://scripts/crime/black_market_npc.gd"))
	add_child(npc)
