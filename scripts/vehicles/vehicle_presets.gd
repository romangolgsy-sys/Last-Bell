extends Resource
class_name VehiclePresets

## 25 легковых, 25 грузовиков, 30 мотоциклов. Каждый уникален по цвету/массе/скорости.

static func build_all() -> Array:
	var arr: Array = []
	for i in 25:
		arr.append(_make_car(i))
	for i in 25:
		arr.append(_make_truck(i))
	for i in 30:
		arr.append(_make_moto(i))
	return arr

static func _palette(i: int) -> Color:
	var cols := [
		Color(0.65, 0.18, 0.18), Color(0.18, 0.32, 0.58), Color(0.2, 0.45, 0.28),
		Color(0.52, 0.52, 0.56), Color(0.78, 0.68, 0.25), Color(0.14, 0.14, 0.16),
		Color(0.85, 0.85, 0.88), Color(0.36, 0.2, 0.45), Color(0.1, 0.35, 0.38),
		Color(0.6, 0.32, 0.12)
	]
	return cols[i % cols.size()]

static func _make_car(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "car_%d" % i
	d.display_name = "Легковая #%d" % (i + 1)
	d.kind = VehicleData.Kind.SEDAN if i < 15 else VehicleData.Kind.SPORT
	d.body_size = Vector3(1.85, 1.15, 4.2 + (i % 4) * 0.1)
	d.mass = 900.0 + i * 12.0
	d.engine_force_max = 340.0 + i * 14.0
	d.max_speed_kmh = 130.0 + i * 3.2
	d.steer_max_deg = 28.0 if i < 15 else 25.0
	d.body_color = _palette(i)
	d.fuel_max = 42.0 + (i % 5) * 3.0
	return d

static func _make_truck(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "truck_%d" % i
	d.display_name = "Грузовик #%d" % (i + 1)
	d.kind = VehicleData.Kind.TRUCK if i < 15 else VehicleData.Kind.VAN
	var scale_i := 1.0 + (i % 5) * 0.1
	d.body_size = Vector3(2.4 * scale_i, 2.6 * scale_i, 6.5 + (i % 6) * 0.5)
	d.mass = 2800.0 + i * 90.0
	d.engine_force_max = 820.0 + i * 35.0
	d.max_speed_kmh = 85.0 + i * 2.0
	d.steer_max_deg = 22.0
	d.body_color = _palette(i + 3)
	d.fuel_max = 110.0 + (i % 4) * 15.0
	d.fuel_burn_per_sec = 0.16
	d.wheel_radius = 0.48
	d.seat_offset = Vector3(0.0, 1.3, 0.5)
	return d

static func _make_moto(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "moto_%d" % i
	d.display_name = "Мотоцикл #%d" % (i + 1)
	d.kind = VehicleData.Kind.MOTORCYCLE
	d.body_size = Vector3(0.7, 1.0, 2.0 + (i % 3) * 0.1)
	d.mass = 150.0 + i * 6.0
	d.engine_force_max = 240.0 + i * 10.0
	d.max_speed_kmh = 150.0 + i * 4.0
	d.steer_max_deg = 34.0
	d.body_color = _palette(i + 5)
	d.fuel_max = 16.0 + (i % 4) * 2.0
	d.fuel_burn_per_sec = 0.045
	d.wheel_radius = 0.3
	return d
