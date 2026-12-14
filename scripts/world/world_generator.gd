extends Node3D
class_name WorldGenerator

## Генерирует район: сетка зданий-кубов, дороги, спавн-маркеры.
## LOD: дальние здания скрываются через visibility_range.
## Occlusion: MeshInstance с occluder на крупных зданиях.

signal generated(district: DistrictData)

const LOD_NEAR: float = 45.0
const LOD_FAR: float = 130.0

var _district: DistrictData
var _rng := RandomNumberGenerator.new()
var _buildings_root: Node3D
var _roads_root: Node3D
var _markers_root: Node3D
var _building_count: int = 0

func generate(district: DistrictData, base_position: Vector3 = Vector3.ZERO) -> void:
	_district = district
	_rng.seed = hash(district.id)
	global_position = base_position
	_ensure_roots()
	_build_ground()
	_build_roads()
	_build_buildings()
	_build_markers()
	generated.emit(district)

func _ensure_roots() -> void:
	if _buildings_root == null:
		_buildings_root = Node3D.new()
		_buildings_root.name = "Buildings"
		add_child(_buildings_root)
	if _roads_root == null:
		_roads_root = Node3D.new()
		_roads_root.name = "Roads"
		add_child(_roads_root)
	if _markers_root == null:
		_markers_root = Node3D.new()
		_markers_root.name = "Markers"
		add_child(_markers_root)

func _build_ground() -> void:
	if get_node_or_null("Ground") != null:
		return
	var size := _district.block_size * _district.grid_size
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size, 1, size)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	mi.mesh = mesh
	mi.position = Vector3(0, -0.5, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _district.ground_color
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)

func _build_roads() -> void:
	var cell := _district.block_size
	var half := _district.grid_size * cell * 0.5
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.14, 0.14, 0.16)
	road_mat.roughness = 0.95
	for i in _district.grid_size + 1:
		var pos := -half + i * cell
		var road_h := MeshInstance3D.new()
		var mesh_h := BoxMesh.new()
		mesh_h.size = Vector3(_district.grid_size * cell, 0.1, _district.road_width)
		road_h.mesh = mesh_h
		road_h.material_override = road_mat
		road_h.position = Vector3(0, 0.05, pos)
		_roads_root.add_child(road_h)
		var road_v := MeshInstance3D.new()
		var mesh_v := BoxMesh.new()
		mesh_v.size = Vector3(_district.road_width, 0.1, _district.grid_size * cell)
		road_v.mesh = mesh_v
		road_v.material_override = road_mat
		road_v.position = Vector3(pos, 0.05, 0)
		_roads_root.add_child(road_v)

func _build_buildings() -> void:
	var cell := _district.block_size
	var half := _district.grid_size * cell * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _district.building_color
	mat.roughness = 0.85
	for ix in _district.grid_size:
		for iz in _district.grid_size:
			if _rng.randf() > _district.building_density:
				continue
			var cx := -half + (ix + 0.5) * cell
			var cz := -half + (iz + 0.5) * cell
			var fp := cell * _district.building_footprint
			var h := _rng.randf_range(_district.building_min_height, _district.building_max_height)
			_spawn_building(Vector3(cx, h * 0.5, cz), Vector3(fp, h, fp), mat)

func _spawn_building(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.visibility_range_end = LOD_FAR
	mi.visibility_range_end_margin = 8.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	body.add_child(mi)
	if size.y > 18.0:
		var occl := OccluderInstance3D.new()
		var box_occl := BoxOccluder3D.new()
		box_occl.size = size
		occl.occluder = box_occl
		body.add_child(occl)
	_buildings_root.add_child(body)
	_building_count += 1

func _build_markers() -> void:
	if _markers_root.get_child_count() > 0:
		return
	var cell := _district.block_size
	var half := _district.grid_size * cell * 0.5
	var marker := Marker3D.new()
	marker.name = "Spawn_" + _district.id
	marker.position = Vector3(_rng.randf_range(-half * 0.5, half * 0.5), 0.2, _rng.randf_range(-half * 0.5, half * 0.5))
	_markers_root.add_child(marker)
	var m2 := Marker3D.new()
	m2.name = "DistrictCenter_" + _district.id
	m2.position = Vector3.ZERO
	_markers_root.add_child(m2)

func get_building_count() -> int:
	return _building_count
