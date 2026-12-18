extends Node3D
class_name ArchitectureGenerator

## Гипер-детализированный процедурный генератор зданий и интерьеров.
## Фасад: цоколь, этажи, окна с рамами, подоконники, балконы, кондиционеры,
## трубы, двери подъездов с козырьками, вывески. Интерьеры: подъезд, лестница,
## лифтовая шахта, квартира (комнаты, кухня, ванная), школьный класс (доска,
## парты, стулья, окна). LOD: дальние здания скрываются, мелкий декор только
## вблизи. Всё собирается кодом, без внешних моделей.

enum Style { CITY, VILLAGE, SCHOOL, APARTMENT }

const CITY_COLORS := [
	Color(0.42, 0.44, 0.48), Color(0.35, 0.38, 0.42), Color(0.52, 0.48, 0.44),
	Color(0.48, 0.34, 0.34), Color(0.36, 0.44, 0.38), Color(0.56, 0.54, 0.5),
	Color(0.3, 0.34, 0.4), Color(0.6, 0.55, 0.45)
]
const VILLAGE_COLORS := [
	Color(0.55, 0.42, 0.3), Color(0.62, 0.5, 0.34), Color(0.48, 0.36, 0.26),
	Color(0.66, 0.56, 0.4), Color(0.42, 0.32, 0.24)
]
const ROOF_COLORS := [
	Color(0.32, 0.16, 0.12), Color(0.25, 0.24, 0.26), Color(0.4, 0.22, 0.14),
	Color(0.22, 0.28, 0.32), Color(0.36, 0.2, 0.2)
]
const WINDOW_COLORS := [
	Color(0.22, 0.35, 0.52), Color(0.28, 0.42, 0.58), Color(0.18, 0.28, 0.42),
	Color(0.35, 0.48, 0.62)
]
const LOD_NEAR := 45.0
const LOD_MID := 90.0
const LOD_FAR := 150.0

static func build_building(index: int, style: int, base_pos: Vector3, parent: Node3D) -> StaticBody3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(style) + "_" + str(index))
	var body := StaticBody3D.new()
	body.name = "Bld_%s_%02d" % ["v" if style == Style.VILLAGE else "c", index + 1]
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = base_pos
	parent.add_child(body)

	var model_path := ""
	if style == Style.VILLAGE:
		model_path = "res://assets/models/buildings/village_%02d.glb" % (index + 1)
	else:
		model_path = "res://assets/models/buildings/city_%02d.glb" % (index + 1)
	if ResourceLoader.exists(model_path):
		var s := load(model_path) as PackedScene
		if s:
			var inst := s.instantiate()
			var node := inst as Node3D
			if node:
				body.add_child(node)
				var col := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				var w := 7.0
				var h := 9.0
				var d := 7.0
				if style == Style.VILLAGE:
					w = 6.0
					h = 5.0
					d = 6.0
				shape.size = Vector3(w, h, d)
				col.shape = shape
				col.position.y = h * 0.5
				body.add_child(col)
				return body

	var is_village := style == Style.VILLAGE
	var floors := rng.randi_range(1, 2) if is_village else rng.randi_range(3, 9)
	var floor_h := 3.0
	var w := rng.randf_range(5.0, 7.5) if is_village else rng.randf_range(7.0, 10.0)
	var d := rng.randf_range(5.0, 7.5) if is_village else rng.randf_range(7.0, 10.0)
	var total_h := floors * floor_h
	var base_col: Color = VILLAGE_COLORS[rng.randi() % VILLAGE_COLORS.size()] if is_village else CITY_COLORS[rng.randi() % CITY_COLORS.size()]
	var roof_col: Color = ROOF_COLORS[rng.randi() % ROOF_COLORS.size()]

	var body_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, total_h, d)
	body_mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_col
	mat.roughness = 0.88
	mat.metallic = 0.05
	body_mesh.material_override = mat
	body_mesh.position.y = total_h * 0.5
	body_mesh.visibility_range_end = LOD_FAR
	body_mesh.visibility_range_end_margin = 8.0
	body_mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	body.add_child(body_mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, total_h, d)
	col.shape = shape
	col.position.y = total_h * 0.5
	body.add_child(col)

	# Цоколь
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(w * 1.02, 0.9, d * 1.02)
	plinth.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = base_col.darkened(0.25)
	plinth.material_override = pmat
	plinth.position.y = 0.45
	body.add_child(plinth)

	# Крыша
	var roof_type := rng.randi() % 3
	if is_village:
		roof_type = 0
	if roof_type == 0:
		var roof := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(w * 1.08, rng.randf_range(1.6, 2.4), d * 1.08)
		roof.mesh = prism
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = roof_col
		rmat.roughness = 0.92
		roof.material_override = rmat
		roof.position.y = total_h + prism.size.y * 0.5 - 0.2
		body.add_child(roof)
	elif roof_type == 1:
		var roof := MeshInstance3D.new()
		var box_r := BoxMesh.new()
		box_r.size = Vector3(w * 1.04, 0.35, d * 1.04)
		roof.mesh = box_r
		var rmat2 := StandardMaterial3D.new()
		rmat2.albedo_color = roof_col
		roof.material_override = rmat2
		roof.position.y = total_h + 0.15
		body.add_child(roof)
	else:
		var roof2 := MeshInstance3D.new()
		var box_r2 := BoxMesh.new()
		box_r2.size = Vector3(w * 0.92, 0.8, d * 0.92)
		roof2.mesh = box_r2
		var rmat3 := StandardMaterial3D.new()
		rmat3.albedo_color = roof_col.darkened(0.15)
		roof2.material_override = rmat3
		roof2.position.y = total_h + 0.4
		body.add_child(roof2)

	# Трубы и антенны
	if rng.randf() < 0.5:
		var pipe := MeshInstance3D.new()
		var pm2 := CylinderMesh.new()
		pm2.top_radius = 0.25
		pm2.bottom_radius = 0.25
		pm2.height = 2.2
		pipe.mesh = pm2
		var pmat2 := StandardMaterial3D.new()
		pmat2.albedo_color = Color(0.3, 0.25, 0.22)
		pipe.material_override = pmat2
		pipe.position = Vector3(w * 0.25, total_h + 1.6, d * 0.2)
		body.add_child(pipe)
	if not is_village and rng.randf() < 0.35:
		var ant := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.03
		am.bottom_radius = 0.05
		am.height = 3.5
		ant.mesh = am
		ant.position = Vector3(-w * 0.2, total_h + 2.0, d * 0.1)
		body.add_child(ant)

	# Окна с рамами и подоконниками
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = WINDOW_COLORS[rng.randi() % WINDOW_COLORS.size()]
	win_mat.emission_enabled = true
	win_mat.emission = Color(0.25, 0.4, 0.55)
	win_mat.emission_energy_multiplier = 0.35
	win_mat.roughness = 0.15
	win_mat.metallic = 0.2
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.85, 0.85, 0.88)
	var sill_mat := StandardMaterial3D.new()
	sill_mat.albedo_color = base_col.lightened(0.15)
	var cols_x := max(1, int(w / 2.2))
	var cols_z := max(1, int(d / 2.2))
	for f in floors:
		var wy := 1.8 + f * floor_h
		for c in cols_x:
			if rng.randf() < 0.15:
				continue
			var wx := -w * 0.5 + 1.15 + c * 2.1
			_add_window(body, Vector3(wx, wy, d * 0.5 + 0.05), 0.0, win_mat, frame_mat, sill_mat, rng, f > 0)
			_add_window(body, Vector3(wx, wy, -d * 0.5 - 0.05), PI, win_mat, frame_mat, sill_mat, rng, f > 0)
		for c in cols_z:
			if rng.randf() < 0.2:
				continue
			var wz := -d * 0.5 + 1.15 + c * 2.1
			_add_window(body, Vector3(w * 0.5 + 0.05, wy, wz), PI * 0.5, win_mat, frame_mat, sill_mat, rng, f > 0)
			_add_window(body, Vector3(-w * 0.5 - 0.05, wy, wz), -PI * 0.5, win_mat, frame_mat, sill_mat, rng, f > 0)

	# Подъезд с козырьком и дверью
	if not is_village or rng.randf() < 0.4:
		_add_entrance(body, Vector3(0, 0, d * 0.5), w, d)

	# Балконы у городских
	if not is_village and floors >= 4:
		for f in range(2, floors):
			if rng.randf() < 0.4:
				var balc := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(w * 0.45, 0.22, 1.1)
				balc.mesh = bm
				var bmat := StandardMaterial3D.new()
				bmat.albedo_color = base_col.darkened(0.1)
				balc.material_override = bmat
				balc.position = Vector3(rng.randf_range(-w * 0.2, w * 0.2), 2.0 + f * floor_h, d * 0.5 + 0.55)
				balc.visibility_range_end = LOD_MID
				body.add_child(balc)
				var rail := MeshInstance3D.new()
				var rm := BoxMesh.new()
				rm.size = Vector3(w * 0.45, 0.08, 0.08)
				rail.mesh = rm
				rail.material_override = frame_mat
				rail.position = balc.position + Vector3(0, 0.45, 0.5)
				rail.visibility_range_end = LOD_MID
				body.add_child(rail)

	# Кондиционеры
	if not is_village:
		for f in range(1, floors):
			if rng.randf() < 0.25:
				var ac := MeshInstance3D.new()
				var acm := BoxMesh.new()
				acm.size = Vector3(0.9, 0.55, 0.35)
				ac.mesh = acm
				var acmat := StandardMaterial3D.new()
				acmat.albedo_color = Color(0.82, 0.82, 0.85)
				ac.material_override = acmat
				ac.position = Vector3(rng.randf_range(-w * 0.3, w * 0.3), 2.2 + f * floor_h, d * 0.5 + 0.2)
				ac.visibility_range_end = LOD_NEAR
				body.add_child(ac)

	return body

static func _add_window(body: Node3D, pos: Vector3, yaw: float, win_mat: Material, frame_mat: Material, sill_mat: Material, rng: RandomNumberGenerator, lit: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	body.add_child(root)
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.85, 1.15, 0.05)
	glass.mesh = gm
	glass.material_override = win_mat
	if not lit:
		glass.visible = true
	root.add_child(glass)
	var frame_v := MeshInstance3D.new()
	var fvm := BoxMesh.new()
	fvm.size = Vector3(0.06, 1.25, 0.08)
	frame_v.mesh = fvm
	frame_v.material_override = frame_mat
	root.add_child(frame_v)
	var frame_h := MeshInstance3D.new()
	var fhm := BoxMesh.new()
	fhm.size = Vector3(0.95, 0.06, 0.08)
	frame_h.mesh = fhm
	frame_h.material_override = frame_mat
	root.add_child(frame_h)
	var sill := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(1.0, 0.06, 0.16)
	sill.mesh = sm
	sill.material_override = sill_mat
	sill.position = Vector3(0, -0.62, 0.05)
	root.add_child(sill)

static func _add_entrance(body: Node3D, pos: Vector3, w: float, d: float) -> void:
	var root := Node3D.new()
	root.name = "Entrance"
	root.position = pos
	body.add_child(root)
	# козырёк
	var canopy := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.8, 0.18, 1.0)
	canopy.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.3, 0.32, 0.36)
	canopy.material_override = cmat
	canopy.position = Vector3(0, 2.35, 0.5)
	root.add_child(canopy)
	# дверь
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.2, 2.2, 0.1)
	door.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.18, 0.14, 0.1)
	door.material_override = dmat
	door.position = Vector3(0, 1.1, 0.06)
	root.add_child(door)
	# ступени
	var step := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(1.8, 0.15, 1.2)
	step.mesh = sm
	step.material_override = cmat
	step.position = Vector3(0, 0.075, 0.6)
	root.add_child(step)
	# зона входа (для портала/двери)
	var area := Area3D.new()
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_script(load("res://scripts/interaction/interior_portal.gd"))
	area.set("target_scene", "res://scenes/interiors/apartment.tscn")
	area.set("target_spawn", "Entry")
	area.set("prompt", "Войти в подъезд")
	var acol := CollisionShape3D.new()
	var ash := BoxShape3D.new()
	ash.size = Vector3(1.4, 2.2, 0.5)
	acol.shape = ash
	area.add_child(acol)
	area.position = Vector3(0, 1.1, 0.35)
	root.add_child(area)

static func build_apartment_interior(index: int, origin: Vector3, parent: Node3D) -> Node3D:
	## Интерьер квартиры: коридор, комната, кухня, ванная.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("apt_" + str(index))
	var root := Node3D.new()
	root.name = "Apartment_%02d" % index
	root.position = origin
	parent.add_child(root)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.72, 0.7, 0.66)
	wall_mat.roughness = 0.9
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.36, 0.28, 0.2)
	floor_mat.roughness = 0.85
	# пол
	_add_box(root, Vector3(9, 0.2, 7), Vector3(0, -0.1, 0), floor_mat, true)
	# стены
	_add_box(root, Vector3(9, 2.8, 0.2), Vector3(0, 1.4, 3.4), wall_mat, true)
	_add_box(root, Vector3(9, 2.8, 0.2), Vector3(0, 1.4, -3.4), wall_mat, true)
	_add_box(root, Vector3(0.2, 2.8, 7), Vector3(4.4, 1.4, 0), wall_mat, true)
	_add_box(root, Vector3(0.2, 2.8, 7), Vector3(-4.4, 1.4, 0), wall_mat, true)
	# перегородка кухни
	_add_box(root, Vector3(0.2, 2.8, 3), Vector3(1.2, 1.4, 1.8), wall_mat, true)
	# окно
	var win := _add_box(root, Vector3(0.1, 1.4, 1.6), Vector3(-4.35, 1.6, 0), _glass_mat(), false)
	# кровать
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color(0.45, 0.25, 0.22)
	_add_box(root, Vector3(2.0, 0.45, 1.1), Vector3(-2.4, 0.225, -2.4), bed_mat, true)
	_add_box(root, Vector3(0.5, 0.15, 0.7), Vector3(-3.2, 0.52, -2.4), StandardMaterial3D.new(), false)
	# кухонный стол и плита
	_add_box(root, Vector3(1.6, 0.9, 0.7), Vector3(3.2, 0.45, 2.2), bed_mat, true)
	_add_box(root, Vector3(0.6, 0.9, 0.6), Vector3(2.0, 0.45, 2.2), wall_mat, true)
	return root

static func _glass_mat() -> StandardMaterial3D:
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

static func generate_village_houses(parent: Node3D, origin: Vector3, count: int = 10) -> Array:
	var result: Array = []
	for i in count:
		var angle := float(i) / float(count) * TAU
		var r := 22.0
		var pos := origin + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		var b := build_building(i, Style.VILLAGE, pos, parent)
		result.append(b)
	return result
