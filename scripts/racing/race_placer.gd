extends Node3D
class_name RacePlacer

## Ставит точки старта гонок в даунтауне и на набережной.

@export var routes: Array = ["downtown", "embankment", "port"]

func _ready() -> void:
	call_deferred("_place")

func _place() -> void:
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("race_points")
	for rid in routes:
		var d := dm.get_district(rid)
		if d == null:
			continue
		var pos := d.spawn_point + Vector3(rng.randf_range(-10, 10), 0.2, rng.randf_range(-10, 10))
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.set_script(load("res://scripts/racing/race_start_point.gd"))
		zone.set("route_id", rid)
		zone.set("prompt", "Гонка: %s" % d.display_name)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.0, 2.0, 2.0)
		col.shape = shape
		zone.add_child(col)
		zone.position = pos + Vector3(0, 1.0, 0)
		add_child(zone)
