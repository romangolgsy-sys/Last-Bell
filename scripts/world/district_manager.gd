extends Node3D
class_name DistrictManager

const WORLD_GEN_SCRIPT := preload("res://scripts/world/world_generator.gd")
const PROPS_SCRIPT := preload("res://scripts/world/district_props.gd")

var districts: Array[DistrictData] = []
var generators: Dictionary = {}
var props: Dictionary = {}

func _ready() -> void:
	_build_districts()

func _build_districts() -> void:
	districts = [
		_make("downtown", "Даунтаун", DistrictData.Kind.DOWNTOWN, 7, 22.0, 18.0, 55.0, 0.75, 0.75, Color(0.3, 0.32, 0.36), Color(0.4, 0.44, 0.52), Vector3(-90, 0, -90), 0.0, 20, 14),
		_make("industrial", "Промзона", DistrictData.Kind.INDUSTRIAL, 7, 22.0, 6.0, 16.0, 0.6, 0.7, Color(0.3, 0.29, 0.26), Color(0.44, 0.38, 0.32), Vector3(90, 0, -90), 0.0, 10, 16),
		_make("spalnya", "Спальник", DistrictData.Kind.SPALNYA, 7, 20.0, 10.0, 24.0, 0.65, 0.7, Color(0.28, 0.3, 0.28), Color(0.5, 0.48, 0.46), Vector3(-90, 0, 90), 0.0, 16, 8),
		_make("port", "Порт", DistrictData.Kind.PORT, 6, 24.0, 4.0, 10.0, 0.5, 0.55, Color(0.26, 0.28, 0.3), Color(0.36, 0.38, 0.42), Vector3(90, 0, 90), 0.0, 6, 12),
		_make("airport", "Аэропорт", DistrictData.Kind.AIRPORT, 6, 26.0, 6.0, 14.0, 0.35, 0.45, Color(0.34, 0.36, 0.38), Color(0.58, 0.6, 0.64), Vector3(0, 0, -170), 0.0, 4, 10),
		_make("red_light", "Красный квартал", DistrictData.Kind.RED_LIGHT, 6, 20.0, 6.0, 18.0, 0.7, 0.75, Color(0.22, 0.14, 0.18), Color(0.5, 0.22, 0.34), Vector3(-170, 0, 0), 0.0, 14, 6),
		_make("casino", "Казино", DistrictData.Kind.CASINO, 6, 22.0, 10.0, 26.0, 0.7, 0.65, Color(0.24, 0.2, 0.12), Color(0.62, 0.48, 0.2), Vector3(170, 0, 0), 0.0, 10, 8),
		_make("park", "Парк", DistrictData.Kind.PARK, 7, 22.0, 2.0, 5.0, 0.4, 0.15, Color(0.2, 0.42, 0.2), Color(0.36, 0.5, 0.36), Vector3(0, 0, 170), 0.75, 8, 4),
		_make("slums", "Трущобы", DistrictData.Kind.SLUMS, 6, 20.0, 4.0, 12.0, 0.6, 0.8, Color(0.26, 0.24, 0.22), Color(0.38, 0.3, 0.26), Vector3(-170, 0, -170), 0.15, 12, 6),
		_make("embankment", "Набережная", DistrictData.Kind.EMBANKMENT, 6, 22.0, 4.0, 10.0, 0.5, 0.5, Color(0.34, 0.34, 0.32), Color(0.56, 0.52, 0.46), Vector3(170, 0, -170), 0.3, 8, 4),
	]
	for d in districts:
		var gen: WorldGenerator = WORLD_GEN_SCRIPT.new()
		gen.name = "District_" + d.id
		add_child(gen)
		gen.generate(d, d.spawn_point)
		var p: Node3D = PROPS_SCRIPT.new()
		p.name = "Props_" + d.id
		add_child(p)
		p.populate(gen, d)
		generators[d.id] = gen
		props[d.id] = p

func _make(id: String, name_ru: String, kind: DistrictData.Kind, grid: int, block: float,
		min_h: float, max_h: float, fp: float, density: float, gcol: Color, bcol: Color,
		spawn: Vector3, tree_d: float, npc: int, veh: int) -> DistrictData:
	var d := DistrictData.new()
	d.id = id
	d.display_name = name_ru
	d.kind = kind
	d.grid_size = grid
	d.block_size = block
	d.building_min_height = min_h
	d.building_max_height = max_h
	d.building_footprint = fp
	d.building_density = density
	d.ground_color = gcol
	d.building_color = bcol
	d.spawn_point = spawn
	d.tree_density = tree_d
	d.npc_count = npc
	d.vehicle_count = veh
	return d

func get_district(id: String) -> DistrictData:
	for d in districts:
		if d.id == id:
			return d
	return null

func get_spawn_global(spawn_name: String) -> Vector3:
	for d in districts:
		if spawn_name == "Spawn_" + d.id or spawn_name == d.id:
			return d.spawn_point + Vector3(0, 0.5, 0)
	if districts.size() > 0:
		return districts[2].spawn_point + Vector3(0, 0.5, 0)
	return Vector3(0, 0.5, 0)
