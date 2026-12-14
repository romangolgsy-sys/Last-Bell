extends Node3D
class_name VehicleSpawner

## Спавнит машины по районам. Пресеты из VehiclePresets.build_all().
## Спавн у дорог: смещения по сетке, случайный пресет.

@export var count_per_district: int = 4
@export var vehicle_scene: PackedScene
@export var radius: float = 30.0

var _data_list: Array = []

func _ready() -> void:
	if vehicle_scene == null:
		vehicle_scene = load("res://scenes/vehicles/vehicle.tscn")
	_data_list = VehiclePresets.build_all()
	_spawn_all()

func _spawn_all() -> void:
	for i in count_per_district:
		var d: VehicleData = _data_list[randi() % _data_list.size()]
		_spawn_vehicle(d)

func _spawn_vehicle(d: VehicleData) -> void:
	var inst := vehicle_scene.instantiate()
	var v := inst as Vehicle
	if v == null:
		return
	v.data = d
	var angle := randf() * TAU
	var r := randf_range(8.0, radius)
	v.position = global_position + Vector3(cos(angle) * r, 0.5, sin(angle) * r)
	add_child(v)
	v.add_to_group("vehicle")
