extends Control
class_name HudVehicle

@export var speed_label_path: NodePath = ^"SpeedLabel"
@export var fuel_bar_path: NodePath = ^"FuelBar"
@export var temp_bar_path: NodePath = ^"TempBar"
@export var health_bar_path: NodePath = ^"HealthBar"

var _speed_label: Label
var _fuel_bar: ProgressBar
var _temp_bar: ProgressBar
var _health_bar: ProgressBar
var _vehicle: Vehicle = null

func _ready() -> void:
	_speed_label = get_node_or_null(speed_label_path) as Label
	_fuel_bar = get_node_or_null(fuel_bar_path) as ProgressBar
	_temp_bar = get_node_or_null(temp_bar_path) as ProgressBar
	_health_bar = get_node_or_null(health_bar_path) as ProgressBar
	visible = false

func bind_vehicle(v: Vehicle) -> void:
	if _vehicle and _vehicle.entered.is_connected(_on_entered):
		_vehicle.entered.disconnect(_on_entered)
	if _vehicle and _vehicle.exited.is_connected(_on_exited):
		_vehicle.exited.disconnect(_on_exited)
	_vehicle = v
	if _vehicle:
		_vehicle.entered.connect(_on_entered)
		_vehicle.exited.connect(_on_exited)

func _on_entered(_p: Node3D) -> void:
	visible = true

func _on_exited(_p: Node3D) -> void:
	visible = false

func _process(_delta: float) -> void:
	if _vehicle == null or not visible:
		return
	if _speed_label:
		_speed_label.text = "%d км/ч" % int(round(_vehicle.get_speed_kmh()))
	if _fuel_bar:
		_fuel_bar.value = (_vehicle.fuel / _vehicle.fuel_max) * 100.0
	if _temp_bar:
		_temp_bar.value = (_vehicle.temperature / _vehicle.temp_max) * 100.0
	if _health_bar:
		_health_bar.value = (_vehicle.health / _vehicle.max_health) * 100.0
