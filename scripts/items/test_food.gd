extends Node3D
class_name TestFoodPickup

## Тестовый пикап еды. Создаёт FoodData в _ready и кладёт в ItemPickup.

func _ready() -> void:
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	var fd := FoodData.new()
	fd.display_name = "Бутерброд"
	zone.set_script(load("res://scripts/items/item_pickup.gd"))
	zone.set("item_data", fd)
	zone.set("amount", 2)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.4, 0.4, 0.4)
	col.shape = shape
	zone.add_child(col)
	add_child(zone)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.1, 0.16)
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.55, 0.32)
	mi.material_override = mat
	add_child(mi)
