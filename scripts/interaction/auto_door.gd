extends Node3D
class_name AutoDoor

## Автоматическая дверь. Открывается, когда игрок близко.
## Двустворчатая или одностворчатая. Анимация поворота створки.

signal opened()
signal closed()

@export var trigger_radius: float = 2.4
@export var open_angle_deg: float = 95.0
@export var open_speed: float = 3.5
@export var close_delay: float = 0.6
@export var double_leaf: bool = true
@export var panel_size: Vector3 = Vector3(1.4, 2.2, 0.12)

var _pivot_left: Node3D
var _pivot_right: Node3D
var _is_open: bool = false
var _close_timer: float = 0.0
var _angle_left: float = 0.0
var _angle_right: float = 0.0
var _player: Node3D = null

func _ready() -> void:
	_build()
	_find_player()
	Game.wanted_changed.connect(_on_wanted_changed)

func _build() -> void:
	if get_node_or_null("PivotLeft") == null:
		_pivot_left = Node3D.new()
		_pivot_left.name = "PivotLeft"
		add_child(_pivot_left)
		var pl := _make_panel()
		pl.position = Vector3(panel_size.x * 0.5, panel_size.y * 0.5, 0.0)
		_pivot_left.add_child(pl)
	else:
		_pivot_left = get_node("PivotLeft")
	if double_leaf:
		if get_node_or_null("PivotRight") == null:
			_pivot_right = Node3D.new()
			_pivot_right.name = "PivotRight"
			_pivot_right.position = Vector3(0, 0, 0)
			add_child(_pivot_right)
			var pr := _make_panel()
			pr.position = Vector3(-panel_size.x * 0.5, panel_size.y * 0.5, 0.0)
			_pivot_right.add_child(pr)
		else:
			_pivot_right = get_node("PivotRight")

func _make_panel() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = panel_size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.3, 0.26)
	mat.roughness = 0.8
	mi.material_override = mat
	return mi

func _find_player() -> void:
	var arr := get_tree().get_nodes_in_group("player")
	if arr.size() > 0:
		_player = arr[0] as Node3D

func _physics_process(delta: float) -> void:
	if _player == null:
		_find_player()
		if _player == null:
			return
	var d := _player.global_position.distance_to(global_position)
	var want_open := d <= trigger_radius and not Game.is_paralyzed
	if want_open:
		_close_timer = close_delay
		if not _is_open:
			_is_open = true
			opened.emit()
	elif _is_open:
		_close_timer = maxf(0.0, _close_timer - delta)
		if _close_timer <= 0.0:
			_is_open = false
			closed.emit()
	var target_left := deg_to_rad(open_angle_deg) if _is_open else 0.0
	_angle_left = move_toward(_angle_left, target_left, open_speed * delta)
	_pivot_left.rotation.y = _angle_left
	if double_leaf and _pivot_right:
		var target_right := -deg_to_rad(open_angle_deg) if _is_open else 0.0
		_angle_right = move_toward(_angle_right, target_right, open_speed * delta)
		_pivot_right.rotation.y = _angle_right

func _on_wanted_changed(level: int) -> void:
	if level >= 3:
		trigger_radius = 0.0
