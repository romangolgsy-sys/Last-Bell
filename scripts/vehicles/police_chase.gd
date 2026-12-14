extends Node
class_name PoliceChase

## Слушает розыск и спавнит полицейские машины, которые преследуют игрока.
## Машина-преследователь — Vehicle с data = police preset, водитель — NPC-коп.

@export var police_vehicle_scene: PackedScene
@export var max_chasers: int = 4
@export var spawn_radius: float = 28.0

var _chasers: Array = []
var _police_data: VehicleData

func _ready() -> void:
	if police_vehicle_scene == null:
		police_vehicle_scene = load("res://scenes/vehicles/vehicle.tscn")
	_police_data = VehiclePresets._make_police(0)
	Game.wanted_changed.connect(_on_wanted_changed)

func _on_wanted_changed(level: int) -> void:
	var want := clampi(level, 0, max_chasers)
	while _chasers.size() < want:
		_spawn_chaser()
	if level == 0:
		_clear_all()

func _spawn_chaser() -> void:
	var inst := police_vehicle_scene.instantiate()
	var v := inst as Vehicle
	if v == null:
		return
	v.data = _police_data
	var player := _find_player()
	var center: Vector3 = player.global_position if player else global_position
	var angle := randf() * TAU
	v.position = center + Vector3(cos(angle) * spawn_radius, 0.5, sin(angle) * spawn_radius)
	add_child(v)
	v.add_to_group("vehicle")
	var driver := PoliceOfficer.new()
	driver.max_health = 45.0
	driver.activate()
	v.add_child(driver)
	driver.position = Vector3.ZERO
	v.driver = driver
	v.is_engine_on = true
	_chasers.append(v)

func _clear_all() -> void:
	for v in _chasers:
		if is_instance_valid(v):
			v.queue_free()
	_chasers.clear()

func _find_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null
