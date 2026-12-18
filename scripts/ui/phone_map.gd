extends Control
class_name PhoneMap

## Карта в телефоне: рисует районы, игрока, машины, точки заданий и гонок.
## Обновляется раз в 0.25 сек.

@export var world_size: float = 500.0
@export var update_interval: float = 0.25
@export var bg_color: Color = Color(0.06, 0.09, 0.14, 0.95)
@export var district_color: Color = Color(0.3, 0.45, 0.65, 0.8)
@export var player_color: Color = Color(1.0, 0.9, 0.25)
@export var vehicle_color: Color = Color(0.3, 0.75, 1.0)
@export var marker_color: Color = Color(0.95, 0.6, 0.2)

var _timer: float = 0.0
var _player: Node3D
var _vehicles: Array = []
var _districts: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	call_deferred("_collect")

func _collect() -> void:
	_player = get_tree().get_first_node_in_group("player")
	_vehicles = get_tree().get_nodes_in_group("vehicle")
	_districts.clear()
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm:
		for d in dm.districts:
			_districts.append(d)

func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = update_interval
	_vehicles = get_tree().get_nodes_in_group("vehicle")
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), bg_color)
	var center := size * 0.5
	var scale := minf(size.x, size.y) * 0.42 / (world_size * 0.5)
	for d in _districts:
		if d is DistrictData:
			var dd := d as DistrictData
			var p := center + Vector2(dd.spawn_point.x, dd.spawn_point.z) * scale
			var half := dd.grid_size * dd.block_size * 0.5 * scale
			draw_rect(Rect2(p - Vector2(half, half), Vector2(half * 2.0, half * 2.0)), district_color, false, 2.0)
			draw_string(ThemeDB.fallback_font, p + Vector2(4, -4), dd.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, district_color)
	for v in _vehicles:
		if is_instance_valid(v) and v is Node3D:
			var vp := center + Vector2((v as Node3D).global_position.x, (v as Node3D).global_position.z) * scale
			draw_rect(Rect2(vp - Vector2(2, 2), Vector2(4, 4)), vehicle_color)
	if _player and is_instance_valid(_player):
		var pp := center + Vector2(_player.global_position.x, _player.global_position.z) * scale
		draw_circle(pp, 5.0, player_color)
		var fwd := -_player.global_transform.basis.z
		draw_line(pp, pp + Vector2(fwd.x, fwd.z) * 16.0, player_color, 2.0)
	draw_circle(center, 3.0, marker_color)
