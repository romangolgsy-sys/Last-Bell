extends RigidBody3D
class_name ItemWorld

## Мир-предмет: физика + визуал-куб + зона подбора.
## Кладётся как дочерний к сцене или спавнится из инвентаря при выбрасывании.

@export var item_data: ItemData
@export var amount: int = 1

func _ready() -> void:
	mass = 1.0
	collision_layer = 1
	collision_mask = 1
	var box := BoxShape3D.new()
	box.size = item_data.mesh_size if item_data else Vector3(0.2, 0.2, 0.2)
	var col := CollisionShape3D.new()
	col.shape = box
	add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = box.size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = item_data.mesh_color if item_data else Color(0.6, 0.55, 0.4)
	mi.material_override = mat
	add_child(mi)
	var area := Area3D.new()
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_script(load("res://scripts/items/item_pickup.gd"))
	area.item_data = item_data
	area.amount = amount
	var acol := CollisionShape3D.new()
	var abox := BoxShape3D.new()
	abox.size = box.size * 1.5
	acol.shape = abox
	area.add_child(acol)
	add_child(area)
