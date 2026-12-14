extends WeaponData
class_name ShotgunData

func _init() -> void:
	super._init()
	weapon_type = WeaponType.SHOTGUN
	display_name = "Дробовик"
	damage = 8.0
	headshot_mult = 1.5
	fire_rate_rps = 1.2
	spread_deg = 4.5
	spread_growing_per_shot = 0.0
	spread_max_deg = 4.5
	recoil_kick = 1.1
	recoil_pitch_deg = 2.4
	pellets = 8
	magazine_size = 6
	reload_time = 2.6
	auto_fire = false
	weight = 4.2
	mesh_size = Vector3(0.07, 0.18, 0.7)
	tracer_color = Color(1.0, 0.75, 0.4)
