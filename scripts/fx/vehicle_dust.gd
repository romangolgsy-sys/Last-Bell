extends Node3D
class_name VehicleDust

## Пыль из-под колёс. Прицепляется к машине, пускает партиклы при скорости.

@export var emit_speed_threshold: float = 15.0
@export var dust_interval: float = 0.08

var _vehicle: Vehicle
var _timer: float = 0.0

func _ready() -> void:
	_vehicle = get_parent() as Vehicle

func _process(delta: float) -> void:
	if _vehicle == null:
		return
	if _vehicle.get_speed_kmh() < emit_speed_threshold:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = dust_interval
		var pos := _vehicle.global_position + _vehicle.global_transform.basis * Vector3(0, -0.3, -1.2)
		ParticleFX.spawn(get_tree().current_scene, "dust", pos, Vector3.UP)
