extends Node
class_name ShellPool

## Пул гильз. RigidBody3D-кубики, вылетают при выстреле, живут 3 сек.
## Автозагрузка не нужна — держится на игроке.

@export var pool_size: int = 24
@export var shell_life: float = 3.0

var _shells: Array = []
var _idx: int = 0

func _ready() -> void:
	for i in pool_size:
		var rb := RigidBody3D.new()
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.mass = 0.02
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.03, 0.03, 0.06)
		col.shape = shape
		rb.add_child(col)
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = shape.size
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.82, 0.65, 0.25)
		mat.metallic = 0.7
		mi.material_override = mat
		rb.add_child(mi)
		rb.freeze = true
		rb.visible = false
		add_child(rb)
		_shells.append({"body": rb, "life": 0.0, "active": false})

func eject(from: Vector3, dir: Vector3) -> void:
	var entry: Dictionary = _shells[_idx % _shells.size()]
	_idx += 1
	var rb: RigidBody3D = entry.body
	rb.freeze = false
	rb.visible = true
	rb.global_position = from
	rb.linear_velocity = dir * randf_range(1.5, 2.5) + Vector3(randf_range(-0.3, 0.3), randf_range(1.0, 2.0), randf_range(-0.3, 0.3))
	rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	entry.life = shell_life
	entry.active = true

func _process(delta: float) -> void:
	for entry in _shells:
		if not entry.active:
			continue
		entry.life -= delta
		if entry.life <= 0.0:
			entry.active = false
			entry.body.freeze = true
			entry.body.visible = false
