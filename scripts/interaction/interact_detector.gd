extends Node
class_name InteractDetector

## Рейкаст из камеры. Держит текущую цель, шлёт сигналы HUD.
## Вешается на игрока.

signal target_changed(target: Interactable)
signal interact_pressed(target: Interactable)

@export var max_distance: float = 3.2
@export var ray_mask: int = 4  # слой 3 = Interactable
@export var camera_path: NodePath = ^"Head/CameraRig/SpringArm3D/Camera3D"

var _camera: Camera3D
var _current: Interactable = null
var _space: PhysicsDirectSpaceState3D
var _hold_time: float = 0.0
var _holding: bool = false

func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera == null:
		push_error("InteractDetector: камера не найдена")
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	if _camera == null:
		return
	_space = get_viewport().world_3d.direct_space_state
	var from := _camera.global_position
	var to := from + (-_camera.global_transform.basis.z) * max_distance
	var q := PhysicsRayQueryParameters3D.create(from, to, ray_mask)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var hit := _space.intersect_ray(q)
	var found: Interactable = null
	if not hit.is_empty():
		var col = hit.get("collider")
		if col is Interactable and (col as Interactable).can_interact():
			found = col
	if found != _current:
		_current = found
		_hold_time = 0.0
		_holding = false
		target_changed.emit(_current)
	if _current == null:
		_holding = false
		return
	if _current.hold_seconds <= 0.0:
		if Input.is_action_just_pressed("interact"):
			_current.interact(owner)
			interact_pressed.emit(_current)
		return
	if Input.is_action_pressed("interact"):
		_holding = true
		_hold_time += delta
		if _hold_time >= _current.hold_seconds:
			_current.interact(owner)
			interact_pressed.emit(_current)
			_hold_time = 0.0
			_holding = false
	else:
		_holding = false
		_hold_time = 0.0

func get_progress() -> float:
	if _current == null or _current.hold_seconds <= 0.0:
		return 0.0
	return clampf(_hold_time / _current.hold_seconds, 0.0, 1.0)

func is_holding() -> bool:
	return _holding
