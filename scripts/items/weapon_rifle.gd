extends WeaponData
class_name RifleData

func _init() -> void:
	super._init()
	weapon_type = WeaponType.RIFLE
	display_name = "Автомат"
	damage = 14.0
	fire_rate_rps = 9.0
	spread_deg = 1.2
	spread_growing_per_shot = 0.35
	spread_max_deg = 4.5
	recoil_kick = 0.55
	recoil_pitch_deg = 1.0
	pellets = 1
	magazine_size = 30
	reload_time = 2.1
	auto_fire = true
	weight = 3.6
	mesh_size = Vector3(0.07, 0.18, 0.75)
	tracer_color = Color(1.0, 0.65, 0.35)
