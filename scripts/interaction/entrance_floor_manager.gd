extends Node3D
class_name EntranceFloorManager

## Управляет этажами подъезда: строит один этаж за раз, лифт и лестница
## переключают этаж с затемнением. Игрок не падает между этажами.

signal floor_changed(floor_index: int)

@export var floor_count: int = 5
@export var floor_height: float = 3.0
@export var apartment_scene: String = "res://scenes/interiors/apartment.tscn"
@export var exit_scene: String = "res://scenes/world/main.tscn"
@export var exit_spawn: String = "spalnya"

var current_floor: int = 0
var _floor_root: Node3D
var _player: Node3D
var _fade: ColorRect
var _busy: bool = false
var _elevator: Elevator

func _ready() -> void:
	_build_fade()
	_build_current_floor()
	_player = get_tree().get_first_node_in_group("player")

func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.anchor_right = 1.0
	_fade.anchor_bottom = 1.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

func _build_current_floor() -> void:
	if _floor_root and is_instance_valid(_floor_root):
		_floor_root.queue_free()
	_floor_root = Node3D.new()
	_floor_root.name = "Floor_%d" % current_floor
	add_child(_floor_root)
	_build_floor_geometry(_floor_root, current_floor)
	_build_elevator(_floor_root, current_floor)
	_build_apartment_doors(_floor_root, current_floor)
	_build_exit(_floor_root, current_floor)
	_build_stairs(_floor_root, current_floor)
	if current_floor == 0:
		var entry := Marker3D.new()
		entry.name = "Entry"
		entry.position = Vector3(0.0, 0.2, 0.0)
		_floor_root.add_child(entry)

func _build_floor_geometry(root: Node3D, f: int) -> void:
	var wall_mat := _mat(Color(0.68, 0.66, 0.6), 0.9)
	var floor_mat := _mat(Color(0.32, 0.32, 0.34), 0.85)
	_add_box(root, Vector3(5, 0.2, 4), Vector3(0, -0.1, 0), floor_mat, true)
	_add_box(root, Vector3(5, 0.2, 4), Vector3(0, 3.1, 0), wall_mat, false)
	_add_box(root, Vector3(5, 3.0, 0.2), Vector3(0, 1.5, 2.0), wall_mat, true)
	_add_box(root, Vector3(5, 3.0, 0.2), Vector3(0, 1.5, -2.0), wall_mat, true)
	_add_box(root, Vector3(0.2, 3.0, 4), Vector3(2.5, 1.5, 0), wall_mat, true)
	_add_box(root, Vector3(0.2, 3.0, 4), Vector3(-2.5, 1.5, 0), wall_mat, true)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.75)
	lamp.light_energy = 1.3
	lamp.omni_range = 8.0
	lamp.position = Vector3(0, 2.7, 0)
	root.add_child(lamp)
	if f == 0:
		var metal := _mat(Color(0.42, 0.44, 0.48), 0.4)
		for i in 4:
			_add_box(root, Vector3(0.42, 0.32, 0.18), Vector3(-1.6 + i * 0.48, 1.45, 1.86), metal, false)

func _build_elevator(root: Node3D, f: int) -> void:
	var shaft := Node3D.new()
	shaft.name = "Elevator"
	shaft.position = Vector3(0, 0, -1.6)
	root.add_child(shaft)
	var metal := _mat(Color(0.4, 0.42, 0.46), 0.35)
	_add_box(shaft, Vector3(1.4, 2.2, 0.1), Vector3(0, 1.1, 0.0), metal, false)
	# кабина — лифт с кнопками
	var elev := Elevator.new()
	elev.name = "ElevatorCabin"
	elev.floor_count = floor_count
	elev.floor_height = floor_height
	elev.current_floor = f
	elev.cabin_size = Vector3(1.6, 2.3, 1.6)
	elev.buttons_only = true
	elev.position = Vector3(0, 0, -1.6)
	elev.floor_selected.connect(_on_elevator_floor_selected)
	root.add_child(elev)
	_elevator = elev

func _build_apartment_doors(root: Node3D, f: int) -> void:
	var metal := _mat(Color(0.42, 0.44, 0.48), 0.4)
	var door_mat := _mat(Color(0.28, 0.2, 0.14), 0.75)
	for i in 2:
		var dx := -1.2 + i * 2.4
		_add_box(root, Vector3(0.95, 2.1, 0.1), Vector3(dx, 1.05, 1.95), door_mat, false)
		_add_box(root, Vector3(1.15, 0.1, 0.16), Vector3(dx, 2.15, 1.95), metal, false)
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Квартира %d-%d" % [f + 1, i + 1]
		zone.set_script(load("res://scripts/interaction/interior_portal.gd"))
		zone.set("target_scene", apartment_scene)
		zone.set("target_spawn", "Entry")
		var zcol := CollisionShape3D.new()
		var zshape := BoxShape3D.new()
		zshape.size = Vector3(1.1, 2.1, 0.4)
		zcol.shape = zshape
		zone.add_child(zcol)
		zone.position = Vector3(dx, 1.1, 1.85)
		root.add_child(zone)

func _build_exit(root: Node3D, f: int) -> void:
	if f != 0:
		return
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Выйти на улицу"
	zone.set_script(load("res://scripts/interaction/interior_exit.gd"))
	zone.set("return_scene", exit_scene)
	zone.set("return_spawn", exit_spawn)
	zone.set("use_history", true)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.2, 0.6)
	col.shape = shape
	zone.add_child(col)
	zone.position = Vector3(0.0, 1.1, 1.6)
	root.add_child(zone)

func _build_stairs(root: Node3D, f: int) -> void:
	var up_zone := Interactable.new()
	up_zone.collision_layer = 4
	up_zone.collision_mask = 0
	up_zone.monitoring = false
	up_zone.monitorable = true
	up_zone.prompt = "Подняться на этаж выше" if f < floor_count - 1 else "Последний этаж"
	up_zone.enabled = f < floor_count - 1
	up_zone.interacted.connect(_change_floor.bind(f + 1))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.0, 1.0)
	col.shape = shape
	up_zone.add_child(col)
	up_zone.position = Vector3(1.4, 1.0, -1.2)
	root.add_child(up_zone)
	if f > 0:
		var down_zone := Interactable.new()
		down_zone.collision_layer = 4
		down_zone.collision_mask = 0
		down_zone.monitoring = false
		down_zone.monitorable = true
		down_zone.prompt = "Спуститься ниже"
		down_zone.interacted.connect(_change_floor.bind(f - 1))
		var dcol := CollisionShape3D.new()
		var dshape := BoxShape3D.new()
		dshape.size = Vector3(1.2, 2.0, 1.0)
		dcol.shape = dshape
		down_zone.add_child(dcol)
		down_zone.position = Vector3(-1.4, 1.0, -1.2)
		root.add_child(down_zone)

func _on_elevator_floor_selected(floor_idx: int) -> void:
	if _busy:
		return
	if floor_idx < 0 or floor_idx >= floor_count:
		return
	_change_floor(floor_idx)

func _change_floor(new_floor: int) -> void:
	if _busy or new_floor == current_floor:
		return
	_busy = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.35)
	await t.finished
	current_floor = clampi(new_floor, 0, floor_count - 1)
	_build_current_floor()
	if _player:
		_player.global_position = global_position + Vector3(0, 0.4, 0)
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.35)
	await t2.finished
	_busy = false
	floor_changed.emit(current_floor)

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, collide: bool) -> MeshInstance3D:
	var node: Node3D
	if collide:
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		node = b
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		b.add_child(col)
	else:
		node = Node3D.new()
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	node.add_child(mi)
	node.position = pos
	parent.add_child(node)
	return mi
