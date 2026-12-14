extends Resource
class_name VehiclePresets

## Генератор пресетов 50+ машин. Возвращает массив VehicleData.

static func build_all() -> Array:
	var arr: Array = []
	for i in 12:
		arr.append(_make_sedan(i))
	for i in 10:
		arr.append(_make_sport(i))
	for i in 6:
		arr.append(_make_truck(i))
	for i in 6:
		arr.append(_make_van(i))
	for i in 5:
		arr.append(_make_moto(i))
	for i in 5:
		arr.append(_make_pickup(i))
	for i in 2:
		arr.append(_make_bus(i))
	for i in 3:
		arr.append(_make_taxi(i))
	for i in 4:
		arr.append(_make_police(i))
	for i in 2:
		arr.append(_make_military(i))
	return arr

static func _palette(i: int) -> Color:
	var cols := [Color(0.6, 0.2, 0.2), Color(0.2, 0.35, 0.55), Color(0.2, 0.45, 0.3), Color(0.5, 0.5, 0.55), Color(0.75, 0.65, 0.3), Color(0.15, 0.15, 0.18), Color(0.85, 0.85, 0.88), Color(0.35, 0.2, 0.45)]
	return cols[i % cols.size()]

static func _make_sedan(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "sedan_%d" % i
	d.display_name = "Седан #%d" % (i + 1)
	d.kind = VehicleData.Kind.SEDAN
	d.body_size = Vector3(1.85, 1.15, 4.3)
	d.mass = 950.0 + i * 15.0
	d.engine_force_max = 360.0 + i * 8.0
	d.max_speed_kmh = 135.0 + i * 2.0
	d.body_color = _palette(i)
	d.fuel_max = 42.0
	return d

static func _make_sport(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "sport_%d" % i
	d.display_name = "Спорткар #%d" % (i + 1)
	d.kind = VehicleData.Kind.SPORT
	d.body_size = Vector3(1.9, 1.05, 4.4)
	d.mass = 820.0 + i * 12.0
	d.engine_force_max = 620.0 + i * 15.0
	d.max_speed_kmh = 210.0 + i * 4.0
	d.steer_max_deg = 26.0
	d.body_color = _palette(i + 3)
	d.fuel_max = 55.0
	d.fuel_burn_per_sec = 0.12
	return d

static func _make_truck(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "truck_%d" % i
	d.display_name = "Грузовик #%d" % (i + 1)
	d.kind = VehicleData.Kind.TRUCK
	d.body_size = Vector3(2.4, 2.6, 7.0)
	d.mass = 3200.0 + i * 80.0
	d.engine_force_max = 900.0 + i * 40.0
	d.max_speed_kmh = 90.0 + i * 2.0
	d.steer_max_deg = 22.0
	d.body_color = _palette(i + 5)
	d.fuel_max = 120.0
	d.fuel_burn_per_sec = 0.18
	d.wheel_radius = 0.5
	d.seat_offset = Vector3(0.0, 1.4, 0.5)
	return d

static func _make_van(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "van_%d" % i
	d.display_name = "Фургон #%d" % (i + 1)
	d.kind = VehicleData.Kind.VAN
	d.body_size = Vector3(2.1, 2.1, 5.2)
	d.mass = 1800.0 + i * 40.0
	d.engine_force_max = 520.0 + i * 15.0
	d.max_speed_kmh = 110.0 + i * 2.0
	d.body_color = Color(0.85, 0.85, 0.85) if i % 2 == 0 else _palette(i + 2)
	d.fuel_max = 80.0
	d.wheel_radius = 0.4
	d.seat_offset = Vector3(0.0, 1.0, 0.4)
	return d

static func _make_moto(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "moto_%d" % i
	d.display_name = "Мотоцикл #%d" % (i + 1)
	d.kind = VehicleData.Kind.MOTORCYCLE
	d.body_size = Vector3(0.7, 1.0, 2.1)
	d.mass = 180.0 + i * 8.0
	d.engine_force_max = 280.0 + i * 10.0
	d.max_speed_kmh = 175.0 + i * 4.0
	d.steer_max_deg = 34.0
	d.body_color = _palette(i + 6)
	d.fuel_max = 18.0
	d.fuel_burn_per_sec = 0.05
	d.wheel_radius = 0.3
	return d

static func _make_pickup(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "pickup_%d" % i
	d.display_name = "Пикап #%d" % (i + 1)
	d.kind = VehicleData.Kind.PICKUP
	d.body_size = Vector3(2.0, 1.4, 4.9)
	d.mass = 1500.0 + i * 35.0
	d.engine_force_max = 560.0 + i * 18.0
	d.max_speed_kmh = 130.0 + i * 3.0
	d.body_color = _palette(i + 1)
	d.fuel_max = 65.0
	d.wheel_radius = 0.42
	d.seat_offset = Vector3(0.0, 0.7, 0.3)
	return d

static func _make_bus(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "bus_%d" % i
	d.display_name = "Автобус #%d" % (i + 1)
	d.kind = VehicleData.Kind.BUS
	d.body_size = Vector3(2.5, 3.0, 9.0)
	d.mass = 5500.0 + i * 200.0
	d.engine_force_max = 1100.0 + i * 100.0
	d.max_speed_kmh = 85.0
	d.steer_max_deg = 20.0
	d.body_color = Color(0.85, 0.7, 0.15)
	d.fuel_max = 180.0
	d.fuel_burn_per_sec = 0.24
	d.wheel_radius = 0.55
	d.seat_offset = Vector3(0.0, 1.6, 0.5)
	return d

static func _make_taxi(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "taxi_%d" % i
	d.display_name = "Такси #%d" % (i + 1)
	d.kind = VehicleData.Kind.TAXI
	d.body_size = Vector3(1.85, 1.2, 4.3)
	d.mass = 980.0
	d.engine_force_max = 400.0
	d.max_speed_kmh = 140.0
	d.body_color = Color(0.95, 0.82, 0.15)
	d.fuel_max = 45.0
	return d

static func _make_police(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "police_%d" % i
	d.display_name = "Полицейская #%d" % (i + 1)
	d.kind = VehicleData.Kind.POLICE
	d.body_size = Vector3(1.9, 1.2, 4.4)
	d.mass = 1050.0
	d.engine_force_max = 520.0 + i * 30.0
	d.max_speed_kmh = 170.0 + i * 5.0
	d.body_color = Color(0.12, 0.2, 0.45)
	d.fuel_max = 50.0
	return d

static func _make_military(i: int) -> VehicleData:
	var d := VehicleData.new()
	d.id = "military_%d" % i
	d.display_name = "Военный #%d" % (i + 1)
	d.kind = VehicleData.Kind.MILITARY
	d.body_size = Vector3(2.2, 1.6, 4.8)
	d.mass = 2400.0 + i * 150.0
	d.engine_force_max = 820.0 + i * 50.0
	d.max_speed_kmh = 120.0
	d.body_color = Color(0.25, 0.3, 0.22)
	d.fuel_max = 90.0
	d.max_health = 180.0
	d.wheel_radius = 0.45
	d.seat_offset = Vector3(0.0, 0.9, 0.3)
	return d
