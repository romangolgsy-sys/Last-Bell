extends Interactable
class_name DoorWithHand

## Дверь-рука. При подходе игрока дверь открывается сама,
## в камере проигрывается «анимация руки» — модель руки-куба выезжает и поворачивает ручку.
## Никакого E, чисто триггер по расстоянию.

@export var trigger_radius: float = 1.8
@export var open_angle_deg: float = 80.0
@export var open_speed: float = 4.0
@export var close_delay: float = 0.9
@export var show_hand: bool = true
@export var panel_size: Vector3 = Vector3(0.9, 2.1, 0.1)

var _pivot: Node3D
var _hand: MeshInstance3D
var _player: Node3D
var _camera: Camera3D
var _is_open: bool = false
var _angle: float = 0.0
var _close_timer: float = 0.0
var _hand_t: float = 0.0
var _hand_active: bool = false

func _ready() -> void:
	_build()
	_find_player()
	interacted.connect(_on_force_open)

func _build() -> void:
	if get_node_or_null("Pivot") == null:
		_pivot = Node3D.new()
		_pivot.name = "Pivot"
		add_child(_pivot)
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = panel_size
		mi.mesh = mesh
		mi.position = Vector3(panel_size.x * 0.5, panel_size.y * 0.5, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.4, 0.3, 0.22)
		mat.roughness = 0.75
		mi.material_override = mat
		_pivot.add_child(mi)
	else:
		_pivot = get_node("Pivot")

func _find_player() -> void:
	var arr := get_tree().get_nodes_in_group("player")
	if arr.size() > 0:
		_player = arr[0] as Node3D
		_camera = _player.get_node_or_null("Head/CameraRig/SpringArm3D/Camera3D") as Camera3D

func _on_force_open(_player: Node3D) -> void:
	_trigger_open()

func _trigger_open() -> void:
	if _is_open:
		return
	_is_open = true
	_hand_active = show_hand
	_hand_t = 0.0
	if _hand == null and show_hand and _camera:
		_hand = MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.12, 0.12, 0.35)
		_hand.mesh = hm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.86, 0.72, 0.6)
		_hand.material_override = mat
		_camera.add_child(_hand)
		_hand.position = Vector3(0.28, -0.2, -0.45)

func _physics_process(delta: float) -> void:
	if _player == null:
		_find_player()
		if _player == null:
			return
	var d := _player.global_position.distance_to(global_position)
	if d <= trigger_radius and not _is_open and not Game.is_paralyzed:
		_trigger_open()
	if _is_open:
		_hand_t += delta
		if _hand_t >= close_delay:
			_is_open = false
			_hand_active = false
	var target := deg_to_rad(open_angle_deg) if _is_open else 0.0
	_angle = move_toward(_angle, target, open_speed * delta)
	_pivot.rotation.y = _angle
	_update_hand(delta)

func _update_hand(delta: float) -> void:
	if _hand == null or _camera == null:
		return
	if not _hand_active:
		var back := _camera.global_transform.basis.z * 0.6
		_hand.position = _hand.position.move_toward(Vector3(0.28, -0.6, -0.3), 3.0 * delta)
		return
	_hand.position = _hand.position.move_toward(Vector3(0.05, -0.12, -0.55), 4.0 * delta)
