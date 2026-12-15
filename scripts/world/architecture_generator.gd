extends Node3D
class_name ArchitectureGenerator

enum Style { CITY, VILLAGE }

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
	var floors := rng.randi_range(1, 2) if is_village else rng.randi_range(2, 9)
	var floor_h := 3.0
	var w := rng.randf_range(5.0, 7.5) if is_village else rng.randf_range(6.0, 10.0)
	var d := rng.randf_range(5.0, 7.5) if is_village else rng.randf_range(6.0, 10.0)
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
	body_mesh.material_override = mat
	body_mesh.position.y = total_h * 0.5
	body.add_child(body_mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, total_h, d)
	col.shape = shape
	col.position.y = total_h * 0.5
	body.add_child(col)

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

	if rng.randf() < 0.5:
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.25
		pm.bottom_radius = 0.25
		pm.height = 2.2
		pipe.mesh = pm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.3, 0.25, 0.22)
		pipe.material_override = pmat
		pipe.position = Vector3(w * 0.25, total_h + 1.6, d * 0.2)
		body.add_child(pipe)

	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(0.3, 0.45, 0.65)
	win_mat.emission_enabled = true
	win_mat.emission = Color(0.25, 0.4, 0.55)
	win_mat.emission_energy_multiplier = 0.5
	var floor_windows := max(1, int(w / 2.2))
	for f in floors:
		for c in floor_windows:
			if rng.randf() < 0.2:
				continue
			var win := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.85, 1.15, 0.08)
			win.mesh = wm
			win.material_override = win_mat
			var wx := -w * 0.5 + 1.15 + c * 2.1
			var wy := 1.8 + f * floor_h
			win.position = Vector3(wx, wy, d * 0.5 + 0.04)
			body.add_child(win)
			if not is_village or rng.randf() < 0.5:
				var win2 := MeshInstance3D.new()
				win2.mesh = wm
				win2.material_override = win_mat
				win2.position = Vector3(wx, wy, -d * 0.5 - 0.04)
				body.add_child(win2)

	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.0, 2.1, 0.1)
	door.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.2, 0.15, 0.1)
	door.material_override = dmat
	door.position = Vector3(0, 1.05, d * 0.5 + 0.05)
	body.add_child(door)

	if not is_village and floors >= 4 and rng.randf() < 0.45:
		var balc := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w * 0.45, 0.25, 1.1)
		balc.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = base_col.darkened(0.1)
		balc.material_override = bmat
		balc.position = Vector3(0, 1.8 + 2.0 * floor_h, d * 0.5 + 0.55)
		body.add_child(balc)

	return body

static func generate_village_houses(parent: Node3D, origin: Vector3, count: int = 10) -> Array:
	var result: Array = []
	for i in count:
		var angle := float(i) / float(count) * TAU
		var r := 22.0
		var pos := origin + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		var b := build_building(i, Style.VILLAGE, pos, parent)
		result.append(b)
	return result
