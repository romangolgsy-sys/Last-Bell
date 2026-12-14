extends VehicleBody3D
class_name Vehicle

signal entered(player: Node3D)
signal exited(player: Node3D)
signal engine_overheated()
signal damaged_vehicle(health_left: float)

@export var data: VehicleData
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
@export var max_health: float = 100.0

var fuel: float = 40.0
var temperature: float = 70.0
var health: float = 100.0
var is_engine_on: bool = false
var is_overheated: bool = false
var driver: Node3D = null
var _steer_input: float = 0.0
var _throttle_input: float = 0.0
var _brake_input: float = 0.0
var _wheels: Array[VehicleWheel3D] = []
var _last_velocity: Vector3 = Vector3.ZERO
var _crash_cooldown: float = 0.0
var _mesh: MeshInstance3D

func _ready() -> void:
	_apply_data()
	fuel = fuel_max
	temperature = temp_idle
	health = max_health
	_build_body()
	_collect_wheels()
	_build_seat_zone()

func _apply_data() -> void:
	if data == null:
		return
	engine_force_max = data.engine_force_max
	brake_force_max = data.brake_force_max
	steer_max_deg = data.steer_max_deg
	mass = data.mass
	fuel_max = data.fuel_max
	fuel_burn_per_sec = data.fuel_burn_per_sec
	temp_max = data.temp_max
	max_health = data.max_health

func _build_body() -> void:
	var bsize: Vector3 = data.body_size if data else Vector3(1.9, 1.2, 4.2)
	var bcol: Color = data.body_color if data else Color(0.18, 0.22, 0.32)
	_mesh = get_node_or_null("BodyMesh") as MeshInstance3D
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.name = "BodyMesh"
		var mesh := BoxMesh.new()
		mesh.size = bsize
		_mesh.mesh = mesh
		_mesh.position.y = bsize.y * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = bcol
		_mesh.material_override = mat
		add_child(_mesh)
	var col := get_node_or_null("BodyCol") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "BodyCol"
		var shape := BoxShape3D.new()
		shape.size = bsize
		col.shape = shape
		col.position.y = bsize.y * 0.5
		add_child(col)

func _collect_wheels() -> void:
	_wheels.clear()
	for c in get_children():
		if c is VehicleWheel3D:
			_wheels.append(c)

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
	var bsize: Vector3 = data.body_size if data else Vector3(1.9, 1.2, 4.2)
	zshape.size = Vector3(bsize.x * 0.8, bsize.y * 1.4, bsize.z * 0.4)
	zcol.shape = zshape
	zcol.position = Vector3(0.0, bsize.y * 0.9, 0.0)
	zone.add_child(zcol)
	add_child(zone)

func _physics_process(delta: float) -> void:
	_update_engine(delta)
	_update_crash_detection(delta)
	if driver == null:
		engine_force = 0.0
		brake = brake_force_max
		steering = move_toward(steering, 0.0, steer_speed * delta)
		_last_velocity = linear_velocity
		return
	_read_input()
	_apply_drive(delta)
	_last_velocity = linear_velocity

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

func _update_crash_detection(delta: float) -> void:
	_crash_cooldown = maxf(0.0, _crash_cooldown - delta)
	var dv := (linear_velocity - _last_velocity).length()
	if dv > 8.0 and _crash_cooldown <= 0.0:
		var dmg := clampf(dv * 1.5, 5.0, 40.0)
		health = maxf(0.0, health - dmg)
		damaged_vehicle.emit(health)
		_crash_cooldown = 0.6
		if health <= 0.0:
			is_engine_on = false
			engine_force = 0.0
		var pl := get_tree().get_first_node_in_group("player")
		if pl and pl.has_method("add_camera_shake"):
			pl.add_camera_shake(clampf(dv / 20.0, 0.2, 1.2))

func _read_input() -> void:
	_throttle_input = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	_steer_input = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	_brake_input = Input.get_action_strength("jump")

func _apply_drive(delta: float) -> void:
	if is_overheated or health <= 0.0:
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

func repair(amount: float) -> void:
	health = clampf(health + amount, 0.0, max_health)

func apply_damage(amount: float, _dir: Vector3 = Vector3.ZERO, _hit_pos: Vector3 = Vector3.ZERO, _is_head: bool = false) -> void:
	health = maxf(0.0, health - amount)
	damaged_vehicle.emit(health)
	if health <= 0.0:
		is_engine_on = false
