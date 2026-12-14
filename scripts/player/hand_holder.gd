extends Node3D
class_name HandHolder

## «Рука» перед камерой. Держит меш активного предмета.
## Слушает Inventory. При выбрасывании (G) спавнит ItemWorld.

@export var camera_path: NodePath = ^"../CameraRig/SpringArm3D/Camera3D"
@export var player_path: NodePath = ^"../.."
@export var drop_impulse: float = 4.0

var _camera: Camera3D
var _inventory: Inventory
var _player: Node3D
var _current_mesh: MeshInstance3D = null
var _current_slot_index: int = -1

func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	_player = get_node_or_null(player_path) as Node3D
	if _player:
		_inventory = _player.get_node_or_null("Inventory") as Inventory
	if _inventory:
		_inventory.active_changed.connect(_on_active_changed)
		_inventory.changed.connect(_refresh)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_G:
			_drop_active()

func _on_active_changed(_idx: int) -> void:
	_refresh()

func _refresh() -> void:
	if _inventory == null:
		return
	var active := _inventory.get_active()
	if active.is_empty():
		_clear_mesh()
		return
	var data: ItemData = active.data
	if data == null:
		_clear_mesh()
		return
	if _current_mesh == null or _current_slot_index != _inventory.active_index:
		_clear_mesh()
		_build_mesh(data)
		_current_slot_index = _inventory.active_index
	if _camera:
		global_transform.origin = _camera.global_position + (_camera.global_transform.basis * data.hold_offset)
		global_transform.basis = _camera.global_transform.basis.rotated(Vector3.RIGHT, deg_to_rad(data.hold_rotation_deg.x))
		global_transform.basis = global_transform.basis.rotated(Vector3.UP, deg_to_rad(data.hold_rotation_deg.y))
		global_transform.basis = global_transform.basis.rotated(Vector3.BACK, deg_to_rad(data.hold_rotation_deg.z))

func _build_mesh(data: ItemData) -> void:
	var mesh := BoxMesh.new()
	mesh.size = data.mesh_size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.mesh_color
	mi.material_override = mat
	add_child(mi)
	_current_mesh = mi

func _clear_mesh() -> void:
	if _current_mesh and is_instance_valid(_current_mesh):
		_current_mesh.queue_free()
	_current_mesh = null
	_current_slot_index = -1

func _drop_active() -> void:
	if _inventory == null or _camera == null:
		return
	var active := _inventory.get_active()
	if active.is_empty():
		return
	var data: ItemData = active.data
	var count: int = active.amount
	_inventory.remove_item_at(_inventory.active_index, 1)
	if count - 1 > 0:
		pass
	var world := ItemWorld.new()
	world.item_data = data
	world.amount = 1
	world.position = _camera.global_position + (-_camera.global_transform.basis.z) * 1.0
	get_tree().current_scene.add_child(world)
	world.linear_velocity = (-_camera.global_transform.basis.z) * drop_impulse + Vector3.UP * 1.2
	_clear_mesh()
