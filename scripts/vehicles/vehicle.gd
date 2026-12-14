extends VehicleBody3D
class_name Vehicle

## Машина-куб. 4 колеса, бензин, температура, перегрев.
## Вход/выход — через Interactable-зону. Управление WASD в _physics_process.

signal entered(player: Node3D)
signal exited(player: Node3D)
signal engine_overheated()

@export var engine_force_max: float = 380.0
@export var brake_force_max: float = 12.0
@export var steer_max_deg: float = 28.0
@export var steer_speed: float = 2.4
@export var fuel_max: float = 40.0
@export var fuel_burn_per_sec: float = 0.08
@export var temp_max: float = 110.0
@export var temp_idle: float = 70.0
@export var temp_rise_per_sec: float = 0.6
@export var temp_cool_per_sec: float = 0.9
@export var driver_seat_offset: Vector3 = Vector3(0.0, 0.3, 0.2)

var fuel: float = 40.0
var temperature: float = 70.0
var is_engine_on: bool = false
var is_overheated: bool = false
var driver: Node3D = null
var _steer_input: float = 0.0
var _throttle_input: float = 0.0
var _brake_input: float = 0.0
var _wheels: Array[VehicleWheel3D] = []
var _wheel_rear_left: VehicleWheel3D
var _wheel_rear_right: VehicleWheel3D
var _wheel_front_left: VehicleWheel3D
var _wheel_front_right: VehicleWheel3D

func _ready() -> void:
	fuel = fuel_max
	temperature = temp_idle
	mass = 900.0
	_build_body()
	_collect_wheels()
	_build_seat_zone()

func _build_body() -> void:
	if get_node_or_null("BodyMesh") == null:
		var mi := MeshInstance3D.new()
		mi.name = "BodyMesh"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.9, 1.2, 4.2)
		mi.mesh = mesh
		mi.position.y = 0.75
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.22, 0.32)
		mi.material_override = mat
		add_child(mi)
	var col := get_node_or_null("BodyCol") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "BodyCol"
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.9, 1.2, 4.2)
		col.shape = shape
		col.position.y = 0.75
		add_child(col)

func _collect_wheels() -> void:
	_wheels.clear()
	for c in get_children():
		if c is VehicleWheel3D:
			_wheels.append(c)
			var w := c as VehicleWheel3D
			if w.position.z > 0.0 and w.position.x < 0.0:
				_wheel_front_left = w
			elif w.position.z > 0.0 and w.position.x > 0.0:
				_wheel_front_right = w
			elif w.position.z < 0.0 and w.position.x < 0.0:
				_wheel_rear_left = w
			elif w.position.z < 0.0 and w.position.x > 0.0:
				_wheel_rear_right = w

func _build_seat_zone() -> void:
	if get_node_or_null("SeatZone") != null:
		return
	var zone := Area3D.new()
	zone.name = "SeatZone"
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.set_script(load("res://scripts/vehicles/vehicle_seat.gd"))
	zone.set("vehicle", self)
	var zcol := CollisionShape3D.new()
	var zshape := BoxShape3D.new()
	zshape.size = Vector3(1.4, 1.6, 1.4)
	zcol.shape = zshape
	zcol.position = Vector3(0.0, 1.2, 0.0)
	zone.add_child(zcol)
	add_child(zone)

func _physics_process(delta: float) -> void:
	_update_engine(delta)
	if driver == null:
		engine_force = 0.0
		brake = brake_force_max
		steering = move_toward(steering, 0.0, steer_speed * delta)
		return
	_read_input()
	_apply_drive(delta)

func _update_engine(delta: float) -> void:
	if is_overheated:
		engine_force = 0.0
		throttle = 0.0
		temperature = maxf(temp_idle, temperature - temp_cool_per_sec * delta)
		if temperature <= temp_idle + 2.0:
			is_overheated = false
		return
	if not is_engine_on:
		temperature = maxf(temp_idle, temperature - temp_cool_per_sec * delta)
		return
	if absf(engine_force) > 1.0:
		fuel = maxf(0.0, fuel - fuel_burn_per_sec * delta)
		temperature += temp_rise_per_sec * delta
		if fuel <= 0.0:
			is_engine_on = false
			engine_force = 0.0
		if temperature >= temp_max:
			is_overheated = true
			engine_overheated.emit()
	else:
		temperature = maxf(temp_idle, temperature - temp_cool_per_sec * delta)

func _read_input() -> void:
	_throttle_input = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	_steer_input = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	_brake_input = Input.get_action_strength("jump")

func _apply_drive(delta: float) -> void:
	if is_overheated:
		return
	engine_force = _throttle_input * engine_force_max
	brake = _brake_input * brake_force_max
	var target_steer := _steer_input * deg_to_rad(steer_max_deg)
	steering = move_toward(steering, target_steer, steer_speed * delta)
	throttle = _throttle_input

func enter(player: Node3D) -> void:
	if driver != null:
		return
	driver = player
	is_engine_on = true
	entered.emit(player)

func exit_vehicle() -> void:
	if driver == null:
		return
	var p := driver
	driver = null
	is_engine_on = false
	exited.emit(p)

func get_speed_kmh() -> float:
	return linear_velocity.length() * 3.6

func refuel(amount: float) -> void:
	fuel = clampf(fuel + amount, 0.0, fuel_max)
