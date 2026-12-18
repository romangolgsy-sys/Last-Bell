extends Node3D
class_name InteriorPlacer

## Расставляет входы в школы и подъезды по районам.
## Школа — одна в спальнике, подъезды — у домов в жилых районах.

@export var school_scene: String = "res://scenes/interiors/school.tscn"
@export var entrance_scene: String = "res://scenes/interiors/entrance.tscn"
@export var school_pos: Vector3 = Vector3(-72, 0.2, 78)
@export var entrances_per_district: int = 4

func _ready() -> void:
	call_deferred("_place_all")

func _place_all() -> void:
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	_place_portal(school_scene, "Entry", "Школа", school_pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("interiors_place")
	for d in dm.districts:
		if d.kind == DistrictData.Kind.PARK or d.kind == DistrictData.Kind.FOREST:
			continue
		var half := d.grid_size * d.block_size * 0.4
		for i in entrances_per_district:
			var pos := d.spawn_point + Vector3(rng.randf_range(-half, half), 0.2, rng.randf_range(-half, half))
			_place_portal(entrance_scene, "Entry", "Подъезд", pos)

func _place_portal(scene_path: String, spawn: String, prompt: String, pos: Vector3) -> void:
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = prompt
	zone.set_script(load("res://scripts/interaction/interior_portal.gd"))
	zone.set("target_scene", scene_path)
	zone.set("target_spawn", spawn)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.2, 1.2)
	col.shape = shape
	zone.add_child(col)
	zone.position = pos + Vector3(0, 1.1, 0)
	add_child(zone)
