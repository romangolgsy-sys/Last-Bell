extends Node3D
class_name ApartmentInterior

## Сцена квартиры: интерьер, вход/выход обратно в подъезд.

@export var apartment_index: int = 0
@export var exit_scene: String = "res://scenes/interiors/entrance.tscn"
@export var exit_spawn: String = "Entry"

func _ready() -> void:
	ArchitectureGenerator.build_apartment_interior(apartment_index, Vector3.ZERO, self)
	_add_entry_and_exit()

func _add_entry_and_exit() -> void:
	var entry := Marker3D.new()
	entry.name = "Entry"
	entry.position = Vector3(0.0, 0.2, 2.2)
	add_child(entry)
	var exit := Interactable.new()
	exit.collision_layer = 4
	exit.collision_mask = 0
	exit.monitoring = false
	exit.monitorable = true
	exit.prompt = "Выйти в подъезд"
	exit.set_script(load("res://scripts/interaction/interior_exit.gd"))
	exit.set("return_scene", exit_scene)
	exit.set("return_spawn", exit_spawn)
	exit.set("use_history", true)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.2, 0.5)
	col.shape = shape
	exit.add_child(col)
	exit.position = Vector3(0.0, 1.1, 3.1)
	add_child(exit)
