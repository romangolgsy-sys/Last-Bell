extends Resource
class_name VehicleData

enum Kind { SEDAN, SPORT, TRUCK, VAN, MOTORCYCLE, PICKUP, BUS, TAXI, POLICE, MILITARY }

@export var id: String = "sedan"
@export var display_name: String = "Седан"
@export var kind: Kind = Kind.SEDAN
@export var engine_force_max: float = 380.0
@export var brake_force_max: float = 12.0
@export var steer_max_deg: float = 28.0
@export var mass: float = 900.0
@export var max_speed_kmh: float = 140.0
@export var fuel_max: float = 40.0
@export var fuel_burn_per_sec: float = 0.08
@export var temp_max: float = 110.0
@export var body_size: Vector3 = Vector3(1.9, 1.2, 4.2)
@export var wheel_radius: float = 0.32
@export var body_color: Color = Color(0.18, 0.22, 0.32)
@export var max_health: float = 100.0
@export var seat_offset: Vector3 = Vector3(0.0, 0.3, 0.2)

func _init() -> void:
	pass
