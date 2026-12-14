extends WeaponData
class_name PistolData

func _init() -> void:
	super._init()
	weapon_type = WeaponType.PISTOL
	display_name = "Пистолет"
	damage = 18.0
	fire_rate_rps = 4.0
	spread_deg = 0.5
	spread_max_deg = 2.0
	recoil_kick = 0.4
	recoil_pitch_deg = 1.0
	pellets = 1
	magazine_size = 12
	reload_time = 1.4
	auto_fire = false
	weight = 1.0
	mesh_size = Vector3(0.06, 0.16, 0.26)
