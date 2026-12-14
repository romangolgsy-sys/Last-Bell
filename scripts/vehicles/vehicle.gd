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
@export var engine_sound_path: String = "res://assets/audio/sfx/engine_idle.wav"
@export var crash_sound_path: String = "res://assets/audio/sfx/car_crash.wav"
@export var model_scenes: Dictionary = {
	VehicleData.Kind.SEDAN: "res://assets/models/vehicles/sedan.glb",
	VehicleData.Kind.SPORT: "res://assets/models/vehicles/sport.glb",
	VehicleData.Kind.TRUCK: "res://assets/models/vehicles/truck.glb",
	VehicleData.Kind.POLICE: "res://assets/models/vehicles/police.glb"
}
@export var wheel_spin_mult: float = 3.0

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
var _mesh: Node3D = null
var _engine_player: AudioStreamPlayer3D
var _crash_player: AudioStreamPlayer3D

func _ready() -> void:
	_apply_data()
	fuel = fuel_max
	temperature = temp_idle
	health = max_health
	_build_body()
	_collect_wheels()
	_build_seat_zone()
	_build_audio()
	_build_dust()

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
		if data and model_scenes.has(data.kind):
			var mp: String = model_scenes[data.kind]
			if ResourceLoader.exists(mp):
				var s := load(mp) as PackedScene
				if s:
					var inst := s.instantiate()
					var node := inst as Node3D
					if node:
						add_child(node)
						_mesh = node
	if _mesh == null:
		var mi := MeshInstance3D.new()
		mi.name = "BodyMesh"
		var mesh := BoxMesh.new()
		mesh.size = bsize
		mi.mesh = mesh
		mi.position.y = bsize.y * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = bcol
		mi.material_override = mat
		add_child(mi)
		_mesh = mi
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

func _build_audio() -> void:
	if _engine_player == null:
		_engine_player = AudioStreamPlayer3D.new()
		_engine_player.name = "EnginePlayer"
		_engine_player.bus = "SFX"
		_engine_player.unit_size = 8.0
		_engine_player.max_distance = 40.0
		if ResourceLoader.exists(engine_sound_path):
			var s := load(engine_sound_path) as AudioStream
			if s:
				if s is AudioStreamWAV:
					(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				_engine_player.stream = s
		add_child(_engine_player)
	if _crash_player == null:
		_crash_player = AudioStreamPlayer3D.new()
		_crash_player.name = "CrashPlayer"
		_crash_player.bus = "SFX"
		_crash_player.unit_size = 8.0
		_crash_player.max_distance = 50.0
		if ResourceLoader.exists(crash_sound_path):
			var cs := load(crash_sound_path) as AudioStream
			if cs:
				_crash_player.stream = cs
		add_child(_crash_player)

func _build_dust() -> void:
	if get_node_or_null("VehicleDust") != null:
		return
	var d := Node3D.new()
	d.name = "VehicleDust"
	d.set_script(load("res://scripts/fx/vehicle_dust.gd"))
	add_child(d)

func _physics_process(delta: float) -> void:
	_update_engine(delta)
	_update_crash_detection(delta)
	_update_wheel_visuals(delta)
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
	if _engine_player:
		if is_engine_on and not is_overheated and _engine_player.stream:
			if not _engine_player.playing:
				_engine_player.play()
			_engine_player.pitch_scale = clampf(0.8 + get_speed_kmh() / 120.0, 0.8, 2.0)
		else:
			if _engine_player.playing:
				_engine_player.stop()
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
		if _crash_player and _crash_player.stream:
			_crash_player.pitch_scale = randf_range(0.9, 1.1)
			_crash_player.play()
		if health <= 0.0:
			is_engine_on = false
			engine_force = 0.0
		var pl := get_tree().get_first_node_in_group("player")
		if pl and pl.has_method("add_camera_shake"):
			pl.add_camera_shake(clampf(dv / 20.0, 0.2, 1.2))

func _update_wheel_visuals(delta: float) -> void:
	var speed := linear_velocity.length()
	for w in _wheels:
		if w == null:
			continue
		var radius: float = w.wheel_radius if w.wheel_radius > 0.01 else 0.32
		var spin := -speed / radius * delta * wheel_spin_mult
		w.rotation.x += spin
		if w.use_as_steering:
			w.rotation.y = steering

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
