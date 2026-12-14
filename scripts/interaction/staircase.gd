extends Node3D
class_name Staircase

## Лестница. Ступени-кубы, подъём на floor_height.
## Игрок сам поднимается по физике — ступени статичные.
## Тут только генератор ступеней и площадок.

@export var step_count: int = 14
@export var step_height: float = 0.22
@export var step_depth: float = 0.3
@export var stair_width: float = 1.2
@export var landing_depth: float = 1.4

func _ready() -> void:
	_build()

func _build() -> void:
	if get_node_or_null("Steps") != null:
		return
	var root := Node3D.new()
	root.name = "Steps"
	add_child(root)
	var total_rise := step_count * step_height
	var total_run := step_count * step_depth
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.42, 0.44)
	mat.roughness = 0.9
	for i in step_count:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(stair_width, step_height, step_depth)
		col.shape = shape
		body.add_child(col)
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = shape.size
		mi.mesh = mesh
		mi.material_override = mat
		body.add_child(mi)
		body.position = Vector3(0, step_height * (i + 1) * 0.5, -step_depth * i)
		root.add_child(body)
	var landing := StaticBody3D.new()
	landing.collision_layer = 1
	landing.collision_mask = 0
	var lcol := CollisionShape3D.new()
	var lshape := BoxShape3D.new()
	lshape.size = Vector3(stair_width, 0.2, landing_depth)
	lcol.shape = lshape
	landing.add_child(lcol)
	var lmi := MeshInstance3D.new()
	var lmesh := BoxMesh.new()
	lmesh.size = lshape.size
	lmi.mesh = lmesh
	lmi.material_override = mat
	landing.add_child(lmi)
	landing.position = Vector3(0, total_rise, -total_run - landing_depth * 0.5)
	root.add_child(landing)
