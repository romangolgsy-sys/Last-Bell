extends Node3D
class_name Elevator

## Лифт с кнопками этажей. Два режима:
## - кнопки есть, кабина двигается по вертикали (полноценный лифт);
## - buttons_only = true: кнопки только шлют сигнал floor_selected.

signal floor_selected(floor_index: int)
signal floor_reached(floor_index: int)

@export var floor_height: float = 3.5
@export var floor_count: int = 5
@export var move_speed: float = 3.0
@export var cabin_size: Vector3 = Vector3(1.8, 2.4, 1.8)
@export var button_zone_size: Vector3 = Vector3(0.4, 0.3, 0.1)
@export var buttons_only: bool = false

var current_floor: int = 0
var target_floor: int = 0
var is_moving: bool = false
var _cabin: Node3D
var _buttons_root: Node3D

func _ready() -> void:
	_build()

func _build() -> void:
	if buttons_only:
		_build_buttons_only()
		return
	_cabin = Node3D.new()
	_cabin.name = "Cabin"
	add_child(_cabin)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = cabin_size
	mi.mesh = mesh
	mi.position.y = cabin_size.y * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.47, 0.5)
	mi.material_override = mat
	_cabin.add_child(mi)
	_build_buttons(_cabin)
	_build_detector(_cabin)

func _build_buttons_only() -> void:
	_buttons_root = Node3D.new()
	_buttons_root.name = "Buttons"
	add_child(_buttons_root)
	for i in floor_count:
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Этаж %d" % (i + 1)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = button_zone_size
		col.shape = shape
		zone.add_child(col)
		zone.position = Vector3(-0.45 + (i % 3) * 0.45, 1.15 + (i / 3) * 0.35, 0.72)
		zone.interacted.connect(_on_button.bind(i))
		_buttons_root.add_child(zone)

func _build_buttons(cabin: Node3D) -> void:
	_buttons_root = Node3D.new()
	_buttons_root.name = "Buttons"
	cabin.add_child(_buttons_root)
	for i in floor_count:
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Этаж %d" % (i + 1)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = button_zone_size
		col.shape = shape
		zone.add_child(col)
		zone.position = Vector3(-0.5 + (i % 3) * 0.35, 1.3 + (i / 3) * 0.4, -cabin_size.z * 0.45)
		zone.interacted.connect(_on_button.bind(i))
		_buttons_root.add_child(zone)

func _build_detector(cabin: Node3D) -> void:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(cabin_size.x * 0.9, cabin_size.y * 0.9, cabin_size.z * 0.9)
	col.shape = shape
	col.position.y = cabin_size.y * 0.5
	area.add_child(col)
	cabin.add_child(area)

func _on_button(player: Node3D, floor_idx: int) -> void:
	if buttons_only:
		floor_selected.emit(floor_idx)
		return
	if floor_idx == current_floor:
		return
	if floor_idx < 0 or floor_idx >= floor_count:
		return
	target_floor = floor_idx
	is_moving = true

func _physics_process(delta: float) -> void:
	if buttons_only or not is_moving or _cabin == null:
		return
	var target_y := target_floor * floor_height
	var cur_y := _cabin.position.y
	var new_y := move_toward(cur_y, target_y, move_speed * delta)
	_cabin.position.y = new_y
	if is_equal_approx(new_y, target_y):
		is_moving = false
		current_floor = target_floor
		floor_reached.emit(current_floor)
