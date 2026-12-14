extends ItemData
class_name WeaponData

enum WeaponType { PISTOL, RIFLE, SHOTGUN }

@export var weapon_type: WeaponType = WeaponType.PISTOL
@export var damage: float = 18.0
@export var headshot_mult: float = 2.2
@export var fire_rate_rps: float = 4.0
@export var spread_deg: float = 0.6
@export var spread_growing_per_shot: float = 0.3
@export var spread_max_deg: float = 2.5
@export var recoil_kick: float = 0.5
@export var recoil_pitch_deg: float = 1.2
@export var tracer_color: Color = Color(1.0, 0.85, 0.45)
@export var tracer_width: float = 0.04
@export var tracer_life: float = 0.07
@export var range_m: float = 120.0
@export var pellets: int = 1
@export var magazine_size: int = 12
@export var reload_time: float = 1.4
@export var auto_fire: bool = false
@export var shell_eject: bool = true

func _init() -> void:
	kind = Kind.WEAPON
	can_use = true
	stackable = false
	max_stack = 1
	weight = 1.2
	hold_offset = Vector3(0.32, -0.22, -0.5)
	mesh_size = Vector3(0.06, 0.18, 0.28)
	mesh_color = Color(0.15, 0.15, 0.17)
