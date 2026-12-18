extends Node3D
class_name BloodPool

## Кровь на земле: плоский диск, исчезает через 60 сек через WorldRecovery.
## Спавнится при ранении/смерти. Слушает восстановление.

@export var lifetime: float = 60.0

var _timer: float = 0.0
var _mesh: MeshInstance3D

func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = randf_range(0.35, 0.7)
	cyl.bottom_radius = cyl.top_radius
	cyl.height = 0.02
	_mesh.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.02, 0.02, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh.material_override = mat
	_mesh.position.y = 0.02
	add_child(_mesh)
	_timer = lifetime

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		queue_free()

static func spawn_at(parent: Node, world_pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.set_script(load("res://scripts/fx/blood_pool.gd"))
	parent.add_child(p)
	p.global_position = Vector3(world_pos.x, 0.02, world_pos.z)
	var wr := parent.get_tree().root.find_child("WorldRecovery", true, false) as WorldRecovery
	if wr:
		wr.register_blood(p.global_position)
	return p
