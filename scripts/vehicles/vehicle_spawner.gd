extends Node3D
class_name VehicleSpawner

## Спавнит машины вдоль дорог каждого района по рандому (припаркованные),
## плюс немного на улицах. 25 легковых, 25 грузовиков, 30 мотоциклов в пуле пресетов.

@export var vehicle_scene: PackedScene
@export var parked_per_district: int = 8
@export var roadside_offset: float = 3.6
@export var park_angle_spread_deg: float = 8.0

var _car_presets: Array = []
var _truck_presets: Array = []
var _moto_presets: Array = []
var _all_presets: Array = []

func _ready() -> void:
	if vehicle_scene == null:
		vehicle_scene = load("res://scenes/vehicles/vehicle.tscn")
	_build_pools()
	_spawn_along_roads()

func _build_pools() -> void:
	var all := VehiclePresets.build_all()
	for d in all:
		_all_presets.append(d)
		if d.kind == VehicleData.Kind.SEDAN or d.kind == VehicleData.Kind.SPORT:
			_car_presets.append(d)
		elif d.kind == VehicleData.Kind.TRUCK or d.kind == VehicleData.Kind.VAN:
			_truck_presets.append(d)
		elif d.kind == VehicleData.Kind.MOTORCYCLE:
			_moto_presets.append(d)

func _spawn_along_roads() -> void:
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vehicles_parked")
	for d in dm.districts:
		if d.kind == DistrictData.Kind.PARK or d.kind == DistrictData.Kind.FOREST:
			continue
		var cell := d.block_size
		var half := d.grid_size * cell * 0.5
		var grid := d.grid_size
		for i in parked_per_district:
			var idx := rng.randi_range(1, max(1, grid - 1))
			var coord := -half + idx * cell
			var t := rng.randf_range(-half * 0.8, half * 0.8)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var pos: Vector3
			var yaw: float
			var horizontal := rng.randf() < 0.5
			if horizontal:
				pos = d.spawn_point + Vector3(t, 0.5, coord + side * roadside_offset)
				yaw = deg_to_rad(0.0 if side < 0.0 else 180.0)
			else:
				pos = d.spawn_point + Vector3(coord + side * roadside_offset, 0.5, t)
				yaw = deg_to_rad(90.0 if side < 0.0 else -90.0)
			yaw += deg_to_rad(rng.randf_range(-park_angle_spread_deg, park_angle_spread_deg))
			var preset: VehicleData = _pick_random_preset(rng)
			_spawn_parked(preset, pos, yaw)

func _pick_random_preset(rng: RandomNumberGenerator) -> VehicleData:
	var roll := rng.randf()
	if roll < 0.5 and _car_presets.size() > 0:
		return _car_presets[rng.randi() % _car_presets.size()]
	elif roll < 0.78 and _truck_presets.size() > 0:
		return _truck_presets[rng.randi() % _truck_presets.size()]
	elif _moto_presets.size() > 0:
		return _moto_presets[rng.randi() % _moto_presets.size()]
	return _all_presets[rng.randi() % _all_presets.size()]

func _spawn_parked(preset: VehicleData, pos: Vector3, yaw: float) -> void:
	var inst := vehicle_scene.instantiate()
	var v := inst as Vehicle
	if v == null:
		return
	v.data = preset
	v.position = pos
	v.rotation.y = yaw
	v.is_engine_on = false
	add_child(v)
	v.add_to_group("vehicle")
