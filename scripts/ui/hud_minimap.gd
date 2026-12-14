extends Control
class_name HudMinimap

## Миникарта. Рисует районы (квадраты), игрока (точка), машины.
## Обновляется раз в 0.2 сек. Не жрёт FPS.

@export var world_size: float = 400.0
@export var minimap_size: float = 180.0
@export var update_interval: float = 0.2
@export var player_color: Color = Color(1.0, 0.9, 0.3)
@export var district_color: Color = Color(0.25, 0.3, 0.4, 0.55)
@export var vehicle_color: Color = Color(0.4, 0.75, 0.95, 0.9)

var _timer: float = 0.0
var _player: Node3D = null
var _vehicles: Array = []
var _districts: Array = []
var _bg: ColorRect

func _ready() -> void:
	custom_minimum_size = Vector2(minimap_size, minimap_size)
	size = Vector2(minimap_size, minimap_size)
	_bg = ColorRect.new()
	_bg.color = Color(0.05, 0.07, 0.1, 0.7)
	_bg.anchor_right = 1.0
	_bg.anchor_bottom = 1.0
	add_child(_bg)
	call_deferred("_collect")

func _collect() -> void:
	_player = get_tree().get_first_node_in_group("player")
	_districts.clear()
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm:
		for d in dm.districts:
			_districts.append(d)
	_vehicles = get_tree().get_nodes_in_group("vehicle")

func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = update_interval
	queue_redraw()

func _draw() -> void:
	var half := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.1, 0.7))
	for d in _districts:
		if d is DistrictData:
			var dd := d as DistrictData
			var p := _world_to_map(dd.spawn_point)
			var r := _world_scale(dd.grid_size * dd.block_size * 0.5)
			draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), district_color, false, 1.5)
	if _player and is_instance_valid(_player):
		var pp := _world_to_map(_player.global_position)
		draw_circle(pp, 4.0, player_color)
		var fwd := -_player.global_transform.basis.z
		draw_line(pp, pp + Vector2(fwd.x, fwd.z) * 12.0, player_color, 2.0)
	for v in _vehicles:
		if is_instance_valid(v) and v is Node3D:
			var vp := _world_to_map((v as Node3D).global_position)
			draw_rect(Rect2(vp - Vector2(2, 2), Vector2(4, 4)), vehicle_color)
	var c := get_center()
	draw_circle(c, 3.0, Color(0.9, 0.3, 0.3, 1.0))

func get_center() -> Vector2:
	return size * 0.5

func _world_to_map(world_pos: Vector3) -> Vector2:
	var half := size * 0.5
	var scale := (minimap_size * 0.45) / (world_size * 0.5)
	var center_world := Vector3.ZERO
	var d := Vector2(world_pos.x - center_world.x, world_pos.z - center_world.z)
	return half + d * scale

func _world_scale(v: float) -> float:
	return v * (minimap_size * 0.45) / (world_size * 0.5)
