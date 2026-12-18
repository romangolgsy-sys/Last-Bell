extends Node
class_name EmergencyDispatch

## Диспетчер экстренных служб: при пожаре выезжают пожарные, при тяжёлом
## ранении — скорая. Спавнит машины, ведёт их к точке, тушит/лечит, убирает.

signal fire_started(pos: Vector3)
signal fire_extinguished(pos: Vector3)
signal ambulance_called(pos: Vector3, patient: Node)

@export var fire_truck_scene: PackedScene
@export var ambulance_scene: PackedScene
@export var max_units: int = 3
@export var travel_time: float = 6.0

var _active_fires: Array = []
var _active_units: Array = []
var _player: Node3D

func _ready() -> void:
	if fire_truck_scene == null:
		fire_truck_scene = load("res://scenes/vehicles/vehicle.tscn")
	if ambulance_scene == null:
		ambulance_scene = load("res://scenes/vehicles/vehicle.tscn")

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")

func report_fire(pos: Vector3) -> void:
	fire_started.emit(pos)
	_active_fires.append({"pos": pos, "timer": travel_time})
	_spawn_fire_truck(pos)

func report_injury(pos: Vector3, patient: Node) -> void:
	ambulance_called.emit(pos, patient)
	_spawn_ambulance(pos, patient)

func _spawn_fire_truck(target_pos: Vector3) -> void:
	if _active_units.size() >= max_units:
		return
	var inst := fire_truck_scene.instantiate()
	var v := inst as Vehicle
	if v == null:
		return
	var d := VehicleData.new()
	d.id = "fire_truck"
	d.display_name = "Пожарная"
	d.kind = VehicleData.Kind.TRUCK
	d.body_size = Vector3(2.5, 2.8, 7.0)
	d.mass = 4200.0
	d.engine_force_max = 950.0
	d.max_speed_kmh = 100.0
	d.body_color = Color(0.75, 0.15, 0.12)
	d.fuel_max = 140.0
	d.seat_offset = Vector3(0.0, 1.5, 0.5)
	v.data = d
	var center: Vector3 = _player.global_position if _player else target_pos
	var angle := randf() * TAU
	v.position = center + Vector3(cos(angle) * 30.0, 0.5, sin(angle) * 30.0)
	add_child(v)
	v.add_to_group("vehicle")
	var unit := _make_unit_node(v, target_pos, "fire")
	_active_units.append(unit)

func _spawn_ambulance(target_pos: Vector3, patient: Node) -> void:
	if _active_units.size() >= max_units:
		return
	var inst := ambulance_scene.instantiate()
	var v := inst as Vehicle
	if v == null:
		return
	var d := VehicleData.new()
	d.id = "ambulance"
	d.display_name = "Скорая"
	d.kind = VehicleData.Kind.VAN
	d.body_size = Vector3(2.1, 2.2, 5.0)
	d.mass = 2000.0
	d.engine_force_max = 560.0
	d.max_speed_kmh = 125.0
	d.body_color = Color(0.92, 0.92, 0.95)
	d.fuel_max = 80.0
	d.seat_offset = Vector3(0.0, 1.0, 0.4)
	v.data = d
	var center: Vector3 = _player.global_position if _player else target_pos
	var angle := randf() * TAU
	v.position = center + Vector3(cos(angle) * 28.0, 0.5, sin(angle) * 28.0)
	add_child(v)
	v.add_to_group("vehicle")
	var unit := _make_unit_node(v, target_pos, "ambulance")
	unit["patient"] = patient
	_active_units.append(unit)

func _make_unit_node(vehicle: Vehicle, target: Vector3, kind: String) -> Dictionary:
	return {
		"vehicle": vehicle,
		"kind": kind,
		"target": target,
		"phase": "travel",
		"timer": travel_time
	}

func _physics_process(delta: float) -> void:
	for u in _active_units.duplicate():
		var v: Vehicle = u.vehicle
		if v == null or not is_instance_valid(v):
			_active_units.erase(u)
			continue
		var to: Vector3 = u.target - v.global_position
		to.y = 0.0
		var dist := to.length()
		if u.phase == "travel":
			if dist > 4.0:
				var dir := to.normalized()
				v.linear_velocity = Vector3(dir.x * 12.0, v.linear_velocity.y, dir.z * 12.0)
				v.look_at(v.global_position + dir, Vector3.UP)
			else:
				v.linear_velocity = Vector3.ZERO
				u.phase = "work"
				u.timer = 4.0
		elif u.phase == "work":
			u.timer -= delta
			if u.timer <= 0.0:
				if u.kind == "fire":
					_extinguish_fire(u.target)
				else:
					_heal_patient(u)
				u.phase = "leave"
				u.timer = 2.0
		elif u.phase == "leave":
			u.timer -= delta
			if u.timer <= 0.0:
				v.queue_free()
				_active_units.erase(u)

func _extinguish_fire(pos: Vector3) -> void:
	fire_extinguished.emit(pos)
	if _player and _player.global_position.distance_to(pos) < 20.0:
		Game.add_reputation("civilians", 3)

func _heal_patient(u: Dictionary) -> void:
	var patient: Node = u.get("patient")
	if patient == null or not is_instance_valid(patient):
		return
	if patient == _player:
		Game.set_stat("health", 60.0)
	elif patient is NPC:
		(patient as NPC).health = (patient as NPC).max_health
		(patient as NPC)._set_state(NPC.State.IDLE)
	Game.add_reputation("civilians", 2)
