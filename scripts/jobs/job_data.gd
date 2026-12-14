extends Resource
class_name JobData

enum Kind { COURIER, LOADER, TAXI, PROGRAMMER, PIZZERIA, CAFE, SHOP }

@export var id: String = "courier"
@export var display_name: String = "Курьер"
@export var kind: Kind = Kind.COURIER
@export var pay_per_task: int = 50
@export var task_time_min: float = 3.0
@export var requires_license: bool = false
@export var requires_skill: String = ""
@export var workplace_position: Vector3 = Vector3.ZERO
@export var work_zone_radius: float = 6.0

func _init() -> void:
	pass
