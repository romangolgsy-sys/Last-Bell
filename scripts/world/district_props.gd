extends Node3D
class_name DistrictProps

## Расставляет двери-руки и порталы в интерьеры по районам.
## Вызывается из DistrictManager после генерации зданий.
## Проходит по зданиям-кубам, ставит AutoDoor у первых этажей, порталы в магазины.

@export var spawn_portals_chance: float = 0.35
@export var door_chance: float = 0.5
@export var portal_targets: Array = [
	"res://scenes/interiors/shop.tscn",
	"res://scenes/interiors/cafe.tscn",
	"res://scenes/interiors/bank.tscn",
	"res://scenes/interiors/hospital.tscn",
	"res://scenes/interiors/police.tscn"
]

func populate(generator: Node3D, district: DistrictData) -> void:
	if generator == null:
		return
	var buildings_root := generator.get_node_or_null("Buildings")
	if buildings_root == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(district.id + "_props")
	var markers := generator.get_node_or_null("Markers")
	for b in buildings_root.get_children():
		if not (b is StaticBody3D):
			continue
		var body := b as StaticBody3D
		var col := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col == null or not (col.shape is BoxShape3D):
			continue
		var size: Vector3 = (col.shape as BoxShape3D).size
		var front := body.global_position + Vector3(0, 0, size.z * 0.5)
		if rng.randf() < door_chance:
			_place_door(b, front, size)
		if rng.randf() < spawn_portals_chance:
			_place_portal(b, front, rng)

func _place_door(body: StaticBody3D, world_pos: Vector3, size: Vector3) -> void:
	var door := Node3D.new()
	door.set_script(load("res://scripts/interaction/door_with_hand.gd"))
	door.name = "DoorHand"
	door.position = Vector3(0, 0, size.z * 0.5 + 0.05)
	body.add_child(door)

func _place_portal(body: StaticBody3D, _world_pos: Vector3, rng: RandomNumberGenerator) -> void:
	var idx := rng.randi() % portal_targets.size()
	var scene_path: String = portal_targets[idx]
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Войти"
	zone.set("target_scene", scene_path)
	zone.set("target_spawn", "Entry")
	zone.set_script(load("res://scripts/interaction/interior_portal.gd"))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.0, 0.4)
	col.shape = shape
	zone.add_child(col)
	zone.name = "Portal"
	var col_node := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var sz: Vector3 = (col_node.shape as BoxShape3D).size if col_node and col_node.shape is BoxShape3D else Vector3(6, 8, 6)
	zone.position = Vector3(0, 1.1, sz.z * 0.5 + 0.25)
	body.add_child(zone)
