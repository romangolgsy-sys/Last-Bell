extends ItemData
class_name WeaponData

## Данные оружия. Расширяет ItemData.
## hitscan-выстрел: рейкаст из камеры, урон по первому попаданию.

@export var damage: float = 18.0
@export var fire_rate_rps: float = 4.0
@export var spread_deg: float = 0.6
@export var recoil_kick: float = 0.5
@export var recoil_pitch_deg: float = 1.2
@export var tracer_color: Color = Color(1.0, 0.85, 0.45)
@export var tracer_width: float = 0.04
@export var tracer_life: float = 0.07
@export var range_m: float = 120.0

func _init() -> void:
	kind = Kind.WEAPON
	can_use = true
	display_name = "Пистолет"
	stackable = false
	max_stack = 1
	weight = 1.2
	hold_offset = Vector3(0.32, -0.22, -0.5)
	hold_rotation_deg = Vector3(0.0, 0.0, 0.0)
	mesh_size = Vector3(0.06, 0.18, 0.28)
	mesh_color = Color(0.15, 0.15, 0.17)
