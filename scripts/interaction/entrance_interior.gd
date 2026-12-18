extends Node3D
class_name EntranceInterior

## Сцена подъезда: лестница, лифт, двери квартир, выход на улицу.

@export var floor_count: int = 5
@export var exit_scene: String = "res://scenes/world/main.tscn"
@export var exit_spawn: String = "spalnya"
@export var apartment_scene: String = "res://scenes/interiors/apartment.tscn"

func _ready() -> void:
	SchoolInteriorGenerator.build_entrance(floor_count, Vector3.ZERO, self)
	_add_entry_and_exit()
	_add_apartment_doors()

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
	exit.position = Vector3(0.0, 1.1, 1.6)
	add_child(exit)

func _add_apartment_doors() -> void:
	for f in floor_count:
		for i in 2:
			var dx := -1.2 + i * 2.4
			var zone := Interactable.new()
			zone.collision_layer = 4
			zone.collision_mask = 0
			zone.monitoring = false
			zone.monitorable = true
			zone.prompt = "Войти в квартиру"
			zone.set_script(load("res://scripts/interaction/interior_portal.gd"))
			zone.set("target_scene", apartment_scene)
			zone.set("target_spawn", "Entry")
			var zcol := CollisionShape3D.new()
			var zshape := BoxShape3D.new()
			zshape.size = Vector3(1.1, 2.1, 0.4)
			zcol.shape = zshape
			zone.add_child(zcol)
			zone.position = Vector3(dx, f * 3.0 + 1.1, 1.85)
			add_child(zone)
