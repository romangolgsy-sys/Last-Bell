extends Node3D
class_name SchoolInteriorGenerator

## Процедурный интерьер школы и подъезда.
## Школа: коридор, классы (доска, парты, стулья, окна, шкафы).
## Подъезд: лестница, лифтовая шахта, почтовые ящики, двери квартир.

enum Mode { SCHOOL, ENTRANCE }

const WALL := Color(0.76, 0.74, 0.68)
const FLOOR := Color(0.38, 0.3, 0.22)
const CEIL := Color(0.82, 0.82, 0.8)
const DOOR := Color(0.28, 0.2, 0.14)
const BOARD := Color(0.12, 0.3, 0.2)
const DESK := Color(0.56, 0.4, 0.24)

static func build_school_floor(floor_index: int, origin: Vector3, parent: Node3D, room_count: int = 4) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("school_floor_" + str(floor_index))
	var root := Node3D.new()
	root.name = "SchoolFloor_%d" % floor_index
	root.position = origin
	parent.add_child(root)

	var wall_mat := _mat(WALL, 0.9)
	var floor_mat := _mat(FLOOR, 0.85)
	var ceil_mat := _mat(CEIL, 0.9)

	# коридор: 28 x 3 x 5
	_add_box(root, Vector3(28, 0.2, 5), Vector3(0, -0.1, 0), floor_mat, true)
	_add_box(root, Vector3(28, 0.2, 5), Vector3(0, 3.1, 0), ceil_mat, false)
	_add_box(root, Vector3(28, 3.0, 0.2), Vector3(0, 1.5, 2.5), wall_mat, true)
	_add_box(root, Vector3(28, 3.0, 0.2), Vector3(0, 1.5, -2.5), wall_mat, true)
	_add_box(root, Vector3(0.2, 3.0, 5), Vector3(14.1, 1.5, 0), wall_mat, true)
	_add_box(root, Vector3(0.2, 3.0, 5), Vector3(-14.1, 1.5, 0), wall_mat, true)

	# окна в коридоре (дальняя стена)
	for i in 6:
		var wx := -11.0 + i * 4.4
		var win := _add_box(root, Vector3(2.4, 1.6, 0.1), Vector3(wx, 1.8, 2.52), _glass(), false)
		_add_box(root, Vector3(2.6, 0.08, 0.14), Vector3(wx, 1.0, 2.52), wall_mat, false)
		_add_box(root, Vector3(2.6, 0.08, 0.14), Vector3(wx, 2.6, 2.52), wall_mat, false)

	# классы (по 4 шт на этаж)
	for r in room_count:
		var rx := -12.0 + r * 6.6
		var rz := -7.4
		_build_classroom(root, Vector3(rx, 0, rz), rng, r)
		# дверь из коридора в класс
		_add_box(root, Vector3(1.1, 2.2, 0.12), Vector3(rx, 1.1, -2.5), _mat(DOOR, 0.7), false)
		_add_box(root, Vector3(1.3, 0.12, 0.2), Vector3(rx, 2.28, -2.5), _mat(WALL.darkened(0.2), 0.8), false)

	# лестница в конце коридора
	_build_stairs(root, Vector3(12.0, 0, -2.0), 14, 0.2, 0.3, 2.4, wall_mat, floor_mat)

	return root

static func _build_classroom(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, idx: int) -> void:
	var wall_mat := _mat(WALL, 0.9)
	var floor_mat := _mat(FLOOR, 0.85)
	var ceil_mat := _mat(CEIL, 0.9)
	var room := Node3D.new()
	room.name = "Classroom_%d" % idx
	room.position = pos
	parent.add_child(room)
	# пол/потолок 6 x 3 x 9
	_add_box(room, Vector3(6, 0.2, 9), Vector3(0, -0.1, 0), floor_mat, true)
	_add_box(room, Vector3(6, 0.2, 9), Vector3(0, 3.0, 0), ceil_mat, false)
	# стены
	_add_box(room, Vector3(6, 3.0, 0.2), Vector3(0, 1.5, 4.5), wall_mat, true)
	_add_box(room, Vector3(6, 3.0, 0.2), Vector3(0, 1.5, -4.5), wall_mat, true)
	_add_box(room, Vector3(0.2, 3.0, 9), Vector3(3.0, 1.5, 0), wall_mat, true)
	_add_box(room, Vector3(0.2, 3.0, 9), Vector3(-3.0, 1.5, 0), wall_mat, true)
	# окна на дальней стене
	for i in 3:
		var wx := -1.8 + i * 1.8
		_add_box(room, Vector3(1.3, 1.5, 0.1), Vector3(wx, 1.9, -4.52), _glass(), false)
		_add_box(room, Vector3(1.5, 0.08, 0.14), Vector3(wx, 1.1, -4.52), wall_mat, false)
		_add_box(room, Vector3(1.5, 0.08, 0.14), Vector3(wx, 2.7, -4.52), wall_mat, false)
	# доска
	_add_box(room, Vector3(3.2, 1.3, 0.08), Vector3(0, 1.8, 4.42), _mat(BOARD, 0.6), false)
	_add_box(room, Vector3(3.4, 0.1, 0.18), Vector3(0, 1.12, 4.42), _mat(Color(0.5, 0.35, 0.2), 0.7), false)
	# стол учителя
	_add_box(room, Vector3(1.5, 0.78, 0.7), Vector3(0, 0.39, 3.6), _mat(DESK, 0.75), true)
	# парты 3x3
	for r in 3:
		for c in 3:
			if rng.randf() < 0.12:
				continue
			var dp := Vector3(-1.8 + c * 1.8, 0.36, -2.4 + r * 1.6)
			_add_box(room, Vector3(1.2, 0.72, 0.55), dp, _mat(DESK, 0.75), true)
			_add_box(room, Vector3(0.45, 0.05, 0.45), dp + Vector3(0, 0.42, -0.75), _mat(Color(0.35, 0.26, 0.16), 0.8), true)
			_add_box(room, Vector3(0.45, 0.45, 0.05), dp + Vector3(0, 0.62, -1.0), _mat(Color(0.35, 0.26, 0.16), 0.8), false)
	# шкаф у стены
	_add_box(room, Vector3(0.5, 2.0, 1.2), Vector3(2.7, 1.0, 3.0), _mat(Color(0.42, 0.32, 0.22), 0.8), true)
	# лампа на потолке
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.95, 0.82)
	lamp.light_energy = 1.5
	lamp.omni_range = 9.0
	lamp.position = Vector3(0, 2.7, 0)
	room.add_child(lamp)

static func build_entrance(floor_count: int, origin: Vector3, parent: Node3D) -> Node3D:
	## Подъезд: лестница между этажами, лифт, почтовые ящики, двери квартир.
	var root := Node3D.new()
	root.name = "Entrance"
	root.position = origin
	parent.add_child(root)
	var wall_mat := _mat(Color(0.68, 0.66, 0.6), 0.9)
	var floor_mat := _mat(Color(0.32, 0.32, 0.34), 0.85)
	var metal := _mat(Color(0.42, 0.44, 0.48), 0.4)

	for f in floor_count:
		var fy := f * 3.0
		# площадка 5 x 4
		_add_box(root, Vector3(5, 0.2, 4), Vector3(0, fy - 0.1, 0), floor_mat, true)
		# стены
		_add_box(root, Vector3(5, 3.0, 0.2), Vector3(0, fy + 1.5, 2.0), wall_mat, true)
		_add_box(root, Vector3(5, 3.0, 0.2), Vector3(0, fy + 1.5, -2.0), wall_mat, true)
		_add_box(root, Vector3(0.2, 3.0, 4), Vector3(2.5, fy + 1.5, 0), wall_mat, true)
		_add_box(root, Vector3(0.2, 3.0, 4), Vector3(-2.5, fy + 1.5, 0), wall_mat, true)
		# двери квартир
		for i in 2:
			var dx := -1.2 + i * 2.4
			_add_box(root, Vector3(0.95, 2.1, 0.1), Vector3(dx, fy + 1.05, 1.95), _mat(DOOR, 0.75), false)
			_add_box(root, Vector3(1.15, 0.1, 0.16), Vector3(dx, fy + 2.15, 1.95), metal, false)
		# почтовые ящики на первом
		if f == 0:
			for i in 4:
				_add_box(root, Vector3(0.42, 0.32, 0.18), Vector3(-1.6 + i * 0.48, fy + 1.45, 1.86), metal, false)
		# лифт на каждом этаже (шахта)
		_add_box(root, Vector3(1.5, 2.3, 0.12), Vector3(0, fy + 1.15, -1.9), metal, false)
		# лестница вверх (кроме последнего этажа)
		if f < floor_count - 1:
			_build_stairs(root, Vector3(1.5, fy, -1.0), 14, 0.2, 0.28, 1.0, wall_mat, floor_mat)
	# лампа
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.7)
	l.light_energy = 1.2
	l.omni_range = 8.0
	l.position = Vector3(0, 2.7, 0)
	root.add_child(l)

	return root

static func _build_stairs(parent: Node3D, base: Vector3, steps: int, rise: float, run: float, width: float, wall_mat: Material, floor_mat: Material) -> void:
	var root := Node3D.new()
	root.position = base
	parent.add_child(root)
	var step_mat := _mat(Color(0.5, 0.5, 0.52), 0.8)
	for i in steps:
		var step := _add_box(root, Vector3(width, rise, run), Vector3(0, rise * (i + 0.5), -run * i), step_mat, true)
		# перила
		if i % 3 == 0:
			_add_box(root, Vector3(0.06, 0.9, 0.06), Vector3(width * 0.5 - 0.05, rise * (i + 0.5) + 0.45, -run * i), wall_mat, false)
	# перила-поручень
	_add_box(root, Vector3(0.06, 0.06, run * steps), Vector3(width * 0.5 - 0.05, rise * steps + 0.9, -run * steps * 0.5), wall_mat, false)

static func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.65, 0.85, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.3, 0.5, 0.7)
	m.emission_energy_multiplier = 0.4
	return m

static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, collide: bool) -> MeshInstance3D:
	var node: Node3D
	if collide:
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		node = b
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		b.add_child(col)
	else:
		node = Node3D.new()
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	node.add_child(mi)
	node.position = pos
	parent.add_child(node)
	return mi
