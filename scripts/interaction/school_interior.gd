extends Node3D
class_name SchoolInterior

## Сцена школы: генерирует этаж, ставит Entry-маркер и зону выхода в коридоре.

@export var floor_index: int = 0
@export var room_count: int = 4
@export var exit_scene: String = "res://scenes/world/main.tscn"
@export var exit_spawn: String = "spalnya"

func _ready() -> void:
	SchoolInteriorGenerator.build_school_floor(floor_index, Vector3.ZERO, self, room_count)
	_add_entry_and_exit()

func _add_entry_and_exit() -> void:
	var entry := Marker3D.new()
	entry.name = "Entry"
	entry.position = Vector3(0.0, 0.2, 0.0)
	add_child(entry)
	var exit := Interactable.new()
	exit.collision_layer = 4
	exit.collision_mask = 0
	exit.monitoring = false
	exit.monitorable = true
	exit.prompt = "Выйти на улицу"
	exit.set_script(load("res://scripts/interaction/interior_exit.gd"))
	exit.set("return_scene", exit_scene)
	exit.set("return_spawn", exit_spawn)
	exit.set("use_history", true)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.2, 0.6)
	col.shape = shape
	exit.add_child(col)
	exit.position = Vector3(-13.5, 1.1, 0.0)
	add_child(exit)
