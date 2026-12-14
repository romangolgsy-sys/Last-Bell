extends Node
class_name MaterialSetup

## После генерации районов настраивает материалы зданий/дорог.
## Если текстуры есть в assets/textures/ — вешает их, если нет — только цвет/шероховатость.

@export var building_roughness: float = 0.85
@export var building_metallic: float = 0.1
@export var road_roughness: float = 0.9
@export var concrete_diffuse_path: String = "res://assets/textures/concrete_diffuse.png"
@export var concrete_normal_path: String = "res://assets/textures/concrete_normal.png"
@export var asphalt_diffuse_path: String = "res://assets/textures/asphalt_diffuse.png"

func _ready() -> void:
	call_deferred("_apply_all")

func _apply_all() -> void:
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	for d in dm.districts:
		var gen := dm.generators.get(d.id) as WorldGenerator
		if gen == null:
			continue
		_apply_buildings(gen, d)
		_apply_roads(gen)

func _apply_buildings(gen: WorldGenerator, d: DistrictData) -> void:
	var root := gen.get_node_or_null("Buildings")
	if root == null:
		return
	for body in root.get_children():
		if not (body is StaticBody3D):
			continue
		for c in body.get_children():
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				if mi.material_override is StandardMaterial3D:
					var mat := mi.material_override as StandardMaterial3D
					mat.roughness = building_roughness
					mat.metallic = building_metallic
					if ResourceLoader.exists(concrete_diffuse_path):
						mat.albedo_texture = load(concrete_diffuse_path) as Texture2D
					if ResourceLoader.exists(concrete_normal_path):
						mat.normal_enabled = true
						mat.normal_texture = load(concrete_normal_path) as Texture2D
					else:
						mat.albedo_color = _district_color(d)

func _district_color(d: DistrictData) -> Color:
	match d.kind:
		DistrictData.Kind.DOWNTOWN:
			return Color(0.32, 0.36, 0.42)
		DistrictData.Kind.INDUSTRIAL:
			return Color(0.42, 0.36, 0.3)
		DistrictData.Kind.SPALNYA:
			return Color(0.5, 0.48, 0.46)
		DistrictData.Kind.SLUMS:
			return Color(0.36, 0.3, 0.26)
		DistrictData.Kind.RED_LIGHT:
			return Color(0.5, 0.22, 0.34)
		DistrictData.Kind.CASINO:
			return Color(0.62, 0.48, 0.2)
		_:
			return d.building_color

func _apply_roads(gen: WorldGenerator) -> void:
	var root := gen.get_node_or_null("Roads")
	if root == null:
		return
	for c in root.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.material_override is StandardMaterial3D:
				var mat := mi.material_override as StandardMaterial3D
				mat.roughness = road_roughness
				if ResourceLoader.exists(asphalt_diffuse_path):
					mat.albedo_texture = load(asphalt_diffuse_path) as Texture2D
				else:
					mat.albedo_color = Color(0.14, 0.14, 0.16)
