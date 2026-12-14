extends Node3D
class_name Elevator

## Лифт. Кабина-куб, кнопки этажей, движение по Y.
## Игрок входит (Area3D), жмёт E на кнопке этажа — лифт едет.
## Двери — AutoDoor по краям кабины.

signal floor_reached(floor_index: int)

@export var floor_height: float = 3.5
@export var floor_count: int = 5
@export var move_speed: float = 2.5
@export var cabin_size: Vector3 = Vector3(1.8, 2.4, 1.8)
@export var button_zone_size: Vector3 = Vector3(0.4, 0.4, 0.1)

var current_floor: int = 0
var target_floor: int = 0
var is_moving: bool = false
var _cabin: Node3D
var _player: Node3D
var _inside: bool = false
var _buttons: Array = []

func _ready() -> void:
	_build()
	Game.wanted_changed.connect(_on_wanted_changed)

func _build() -> void:
	if get_node_or_null("Cabin") == null:
		_cabin = Node3D.new()
		_cabin.name = "Cabin"
		add_child(_cabin)
		_build_cabin()
	else:
		_cabin = get_node("Cabin")
	_build_buttons()
	_build_detector()

func _build_cabin() -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = cabin_size
	mi.mesh = mesh
	mi.position.y = cabin_size.y * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.47, 0.5)
	mat.roughness = 0.6
	mi.material_override = mat
	_cabin.add_child(mi)
	var col := StaticBody3D.new()
	col.collision_layer = 1
	col.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(cabin_size.x, 0.2, cabin_size.z)
	shape.shape = box
	shape.position.y = 0.1
	col.add_child(shape)
	_cabin.add_child(col)

func _build_buttons() -> void:
	_buttons.clear()
	var btn_root := Node3D.new()
	btn_root.name = "Buttons"
	_cabin.add_child(btn_root)
	for i in floor_count:
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Этаж %d" % (i + 1)
		zone.set_script(load("res://scripts/interaction/interactable.gd"))
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = button_zone_size
		col.shape = shape
		zone.add_child(col)
		zone.position = Vector3(-0.5 + (i % 3) * 0.35, 1.3 + (i / 3) * 0.4, -cabin_size.z * 0.45)
		zone.interacted.connect(_on_button_pressed.bind(i))
		btn_root.add_child(zone)
		_buttons.append(zone)

func _build_detector() -> void:
	var area := Area3D.new()
	area.name = "InsideDetector"
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(cabin_size.x * 0.9, cabin_size.y * 0.9, cabin_size.z * 0.9)
	col.shape = shape
	col.position.y = cabin_size.y * 0.5
	area.add_child(col)
	_cabin.add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_inside = true
		_player = body as Node3D

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_inside = false

func _on_button_pressed(player: Node3D, floor_idx: int) -> void:
	if not _inside or is_moving:
		return
	if floor_idx == current_floor:
		return
	target_floor = floor_idx
	is_moving = true

func _physics_process(delta: float) -> void:
	if not is_moving:
		return
	var target_y := target_floor * floor_height
	var cur_y := _cabin.position.y
	var new_y := move_toward(cur_y, target_y, move_speed * delta)
	_cabin.position.y = new_y
	if is_equal_approx(new_y, target_y):
		is_moving = false
		current_floor = target_floor
		floor_reached.emit(current_floor)

func _on_wanted_changed(_level: int) -> void:
	pass
