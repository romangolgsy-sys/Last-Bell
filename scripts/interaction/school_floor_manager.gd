extends Node3D
class_name SchoolFloorManager

signal entered_classroom(classroom_id: String)
signal sat_at_desk(desk_id: String)
signal lesson_started(classroom_id: String)
signal bell_rung(is_start: bool)

@export var floor_count: int = 2
@export var classrooms_per_floor: int = 4
@export var floor_height: float = 3.2
@export var exit_scene: String = "res://scenes/world/main.tscn"
@export var exit_spawn: String = "spalnya"
@export var npc_scene_path: String = "res://scenes/npc/npc.tscn"
@export var teacher_lines: Array = [
	"Тема сегодняшнего урока — основы.",
	"Откройте тетради, записываем.",
	"К доске пойдёт... ну, кто смелый?",
	"Тишина в классе!"
]

var current_floor: int = 0
var current_room: int = -1
var _floor_root: Node3D
var _room_root: Node3D
var _player: Node3D
var _fade: ColorRect
var _busy: bool = false
var _school_mgr: SchoolManager
var _in_classroom: bool = false
var _bell_timer: float = 0.0
var _lesson_active: bool = false

func _ready() -> void:
	_school_mgr = get_tree().root.find_child("SchoolManager", true, false) as SchoolManager
	_build_fade()
	_build_floor()
	TimeManager.minute_passed.connect(_on_minute)

func _on_minute(_h: int, _m: int) -> void:
	if _school_mgr == null:
		return
	if _school_mgr.in_school and not _lesson_active:
		_lesson_active = true
		ring_bell(true)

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

func _build_floor() -> void:
	if _floor_root and is_instance_valid(_floor_root):
		_floor_root.queue_free()
	_floor_root = Node3D.new()
	_floor_root.name = "Floor_%d" % current_floor
	add_child(_floor_root)
	_build_corridor(_floor_root)
	_build_classroom_doors(_floor_root)
	_build_stairs(_floor_root)
	_build_bell(_floor_root)
	_build_corridor_npcs(_floor_root)
	if current_floor == 0:
		var entry := Marker3D.new()
		entry.name = "Entry"
		entry.position = Vector3(0.0, 0.2, 0.0)
		_floor_root.add_child(entry)
		_build_exit(_floor_root)

func _build_corridor(root: Node3D) -> void:
	var wall_mat := _mat(Color(0.76, 0.74, 0.68), 0.9)
	var floor_mat := _mat(Color(0.38, 0.3, 0.22), 0.85)
	var ceil_mat := _mat(Color(0.82, 0.82, 0.8), 0.9)
	_add_box(root, Vector3(28, 0.2, 6), Vector3(0, -0.1, 0), floor_mat, true)
	_add_box(root, Vector3(28, 0.2, 6), Vector3(0, floor_height + 0.1, 0), ceil_mat, false)
	_add_box(root, Vector3(28, floor_height, 0.2), Vector3(0, floor_height * 0.5, 3.0), wall_mat, true)
	_add_box(root, Vector3(28, floor_height, 0.2), Vector3(0, floor_height * 0.5, -3.0), wall_mat, true)
	_add_box(root, Vector3(0.2, floor_height, 6), Vector3(14.1, floor_height * 0.5, 0), wall_mat, true)
	_add_box(root, Vector3(0.2, floor_height, 6), Vector3(-14.1, floor_height * 0.5, 0), wall_mat, true)
	for i in 5:
		var wx := -10.0 + i * 5.0
		_add_box(root, Vector3(2.2, 1.5, 0.1), Vector3(wx, 1.8, 3.02), _glass(), false)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.94, 0.8)
	lamp.light_energy = 1.4
	lamp.omni_range = 14.0
	lamp.position = Vector3(0, floor_height - 0.3, 0)
	root.add_child(lamp)

func _build_classroom_doors(root: Node3D) -> void:
	var door_mat := _mat(Color(0.28, 0.2, 0.14), 0.75)
	var frame := _mat(Color(0.5, 0.48, 0.44), 0.7)
	for i in classrooms_per_floor:
		var dx := -10.0 + i * 5.0
		_add_box(root, Vector3(1.1, 2.2, 0.12), Vector3(dx, 1.1, -2.98), door_mat, false)
		_add_box(root, Vector3(1.3, 0.12, 0.2), Vector3(dx, 2.28, -2.98), frame, false)
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Войти в класс %d-%d" % [current_floor + 1, i + 1]
		zone.interacted.connect(_enter_classroom.bind(i))
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.2, 2.1, 0.4)
		col.shape = shape
		zone.add_child(col)
		zone.position = Vector3(dx, 1.1, -2.8)
		root.add_child(zone)

func _build_stairs(root: Node3D) -> void:
	var up := Interactable.new()
	up.collision_layer = 4
	up.collision_mask = 0
	up.monitoring = false
	up.monitorable = true
	up.prompt = "На этаж выше" if current_floor < floor_count - 1 else "Последний этаж"
	up.enabled = current_floor < floor_count - 1
	up.interacted.connect(_change_floor.bind(current_floor + 1))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.0, 1.0)
	col.shape = shape
	up.add_child(col)
	up.position = Vector3(12.5, 1.0, 0.0)
	root.add_child(up)
	if current_floor > 0:
		var down := Interactable.new()
		down.collision_layer = 4
		down.collision_mask = 0
		down.monitoring = false
		down.monitorable = true
		down.prompt = "На этаж ниже"
		down.interacted.connect(_change_floor.bind(current_floor - 1))
		var dcol := CollisionShape3D.new()
		var dshape := BoxShape3D.new()
		dshape.size = Vector3(1.4, 2.0, 1.0)
		dcol.shape = dshape
		down.add_child(dcol)
		down.position = Vector3(-12.5, 1.0, 0.0)
		root.add_child(down)

func _build_bell(root: Node3D) -> void:
	var bell := Interactable.new()
	bell.collision_layer = 4
	bell.collision_mask = 0
	bell.monitoring = false
	bell.monitorable = true
	bell.prompt = "Позвонить на урок"
	bell.interacted.connect(func(_p): ring_bell(true))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 0.6, 0.4)
	col.shape = shape
	bell.add_child(col)
	bell.position = Vector3(0.0, 2.4, 2.7)
	root.add_child(bell)

func _build_exit(root: Node3D) -> void:
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Выйти из школы"
	zone.set_script(load("res://scripts/interaction/interior_exit.gd"))
	zone.set("return_scene", exit_scene)
	zone.set("return_spawn", exit_spawn)
	zone.set("use_history", true)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.2, 0.6)
	col.shape = shape
	zone.add_child(col)
	zone.position = Vector3(0.0, 1.1, 2.6)
	root.add_child(zone)

func _build_corridor_npcs(root: Node3D) -> void:
	if not ResourceLoader.exists(npc_scene_path):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("school_corridor_" + str(current_floor))
	for i in 3:
		var inst := (load(npc_scene_path) as PackedScene).instantiate()
		var npc := inst as NPC
		if npc == null:
			continue
		npc.position = Vector3(-10.0 + i * 9.0 + rng.randf_range(-1, 1), 0.0, rng.randf_range(-1.5, 1.5))
		npc.patrol_points = [
			npc.position + Vector3(4, 0, 0),
			npc.position - Vector3(4, 0, 0)
		]
		npc.walk_speed = 1.2
		npc.max_health = 40.0
		root.add_child(npc)

func _enter_classroom(room_idx: int, _player: Node3D) -> void:
	if _in_classroom:
		return
	current_room = room_idx
	_in_classroom = true
	entered_classroom.emit("room_%d_%d" % [current_floor, room_idx])
	_open_classroom(room_idx)

func _open_classroom(room_idx: int) -> void:
	if _room_root and is_instance_valid(_room_root):
		_room_root.queue_free()
	_room_root = Node3D.new()
	_room_root.name = "Classroom_%d" % room_idx
	add_child(_room_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("class_%d_%d" % [current_floor, room_idx])
	_build_classroom(_room_root, rng, room_idx)
	_spawn_teacher(_room_root, room_idx)
	_spawn_classmates(_room_root, rng)
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		_player.global_position = global_position + Vector3(0, 0.4, -7.0)

func _spawn_teacher(root: Node3D, room_idx: int) -> void:
	if not ResourceLoader.exists(npc_scene_path):
		return
	var inst := (load(npc_scene_path) as PackedScene).instantiate()
	var npc := inst as NPC
	if npc == null:
		return
	npc.position = Vector3(0.0, 0.0, -3.6)
	npc.walk_speed = 0.6
	npc.max_health = 80.0
	npc.body_color = Color(0.32, 0.3, 0.38)
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Спросить учителя"
	zone.interacted.connect(_talk_to_teacher)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.0, 1.2)
	col.shape = shape
	zone.add_child(col)
	zone.position.y = 1.0
	npc.add_child(zone)
	root.add_child(npc)

func _spawn_classmates(root: Node3D, rng: RandomNumberGenerator) -> void:
	if not ResourceLoader.exists(npc_scene_path):
		return
	for r in 3:
		for c in 3:
			if rng.randf() < 0.45:
				continue
			var inst := (load(npc_scene_path) as PackedScene).instantiate()
			var npc := inst as NPC
			if npc == null:
				continue
			npc.position = Vector3(-2.2 + c * 2.2, 0.0, 1.5 - r * 1.8)
			npc.walk_speed = 0.0
			npc.max_health = 40.0
			npc.body_color = Color(rng.randf_range(0.4, 0.8), rng.randf_range(0.4, 0.8), rng.randf_range(0.4, 0.8))
			root.add_child(npc)

func _build_classroom(root: Node3D, rng: RandomNumberGenerator, room_idx: int) -> void:
	var wall_mat := _mat(Color(0.78, 0.76, 0.7), 0.9)
	var floor_mat := _mat(Color(0.4, 0.32, 0.24), 0.85)
	var ceil_mat := _mat(Color(0.84, 0.84, 0.82), 0.9)
	_add_box(root, Vector3(8, 0.2, 11), Vector3(0, -0.1, 0), floor_mat, true)
	_add_box(root, Vector3(8, 0.2, 11), Vector3(0, floor_height + 0.1, 0), ceil_mat, false)
	_add_box(root, Vector3(8, floor_height, 0.2), Vector3(0, floor_height * 0.5, 5.5), wall_mat, true)
	_add_box(root, Vector3(8, floor_height, 0.2), Vector3(0, floor_height * 0.5, -5.5), wall_mat, true)
	_add_box(root, Vector3(0.2, floor_height, 11), Vector3(4.0, floor_height * 0.5, 0), wall_mat, true)
	_add_box(root, Vector3(0.2, floor_height, 11), Vector3(-4.0, floor_height * 0.5, 0), wall_mat, true)
	for i in 3:
		var wx := -2.0 + i * 2.0
		_add_box(root, Vector3(1.5, 1.5, 0.1), Vector3(wx, 1.9, 5.52), _glass(), false)
	_add_box(root, Vector3(4.0, 1.3, 0.08), Vector3(0, 1.8, -5.42), _mat(Color(0.12, 0.3, 0.2), 0.6), false)
	_add_box(root, Vector3(4.2, 0.1, 0.18), Vector3(0, 1.12, -5.42), _mat(Color(0.5, 0.35, 0.2), 0.7), false)
	_add_box(root, Vector3(1.5, 0.78, 0.7), Vector3(0, 0.39, -4.4), _mat(Color(0.56, 0.4, 0.24), 0.75), true)
	var desk_mat := _mat(Color(0.56, 0.4, 0.24), 0.75)
	var chair_mat := _mat(Color(0.35, 0.26, 0.16), 0.8)
	for r in 3:
		for c in 3:
			if rng.randf() < 0.15:
				continue
			var dp := Vector3(-2.2 + c * 2.2, 0.36, 2.4 - r * 1.8)
			_add_box(root, Vector3(1.3, 0.72, 0.6), dp, desk_mat, true)
			_add_box(root, Vector3(0.45, 0.05, 0.45), dp + Vector3(0, 0.42, -0.8), chair_mat, true)
			_add_box(root, Vector3(0.45, 0.45, 0.05), dp + Vector3(0, 0.62, -1.05), chair_mat, false)
			var sit := Interactable.new()
			sit.collision_layer = 4
			sit.collision_mask = 0
			sit.monitoring = false
			sit.monitorable = true
			sit.prompt = "Сесть за парту"
			sit.interacted.connect(_sit_at_desk.bind(r * 3 + c))
			var scol := CollisionShape3D.new()
			var sshape := BoxShape3D.new()
			sshape.size = Vector3(1.0, 1.0, 1.0)
			scol.shape = sshape
			sit.add_child(scol)
			sit.position = dp + Vector3(0, 0.5, 0)
			root.add_child(sit)
	_add_box(root, Vector3(0.5, 2.0, 1.2), Vector3(3.5, 1.0, -4.0), _mat(Color(0.42, 0.32, 0.22), 0.8), true)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.95, 0.82)
	lamp.light_energy = 1.5
	lamp.omni_range = 10.0
	lamp.position = Vector3(0, floor_height - 0.3, 0)
	root.add_child(lamp)
	var leave := Interactable.new()
	leave.collision_layer = 4
	leave.collision_mask = 0
	leave.monitoring = false
	leave.monitorable = true
	leave.prompt = "Выйти в коридор"
	leave.interacted.connect(_leave_classroom)
	var lcol := CollisionShape3D.new()
	var lshape := BoxShape3D.new()
	lshape.size = Vector3(1.2, 2.1, 0.4)
	lcol.shape = lshape
	leave.add_child(lcol)
	leave.position = Vector3(0, 1.1, -5.2)
	root.add_child(leave)

func _sit_at_desk(desk_id: int, _player: Node3D) -> void:
	sat_at_desk.emit("desk_%d" % desk_id)
	lesson_started.emit("room_%d_%d" % [current_floor, current_room])
	if _school_mgr:
		_school_mgr.enter_school()

func _talk_to_teacher(_player: Node3D) -> void:
	var subtitle := get_tree().root.find_child("SubtitleLabel", true, false) as Label
	if subtitle == null:
		return
	var line: String = teacher_lines[randi() % teacher_lines.size()]
	subtitle.text = "Учитель: «%s»" % line
	subtitle.visible = true
	var t := create_tween()
	t.tween_interval(2.5)
	t.tween_callback(func(): subtitle.visible = false)

func _leave_classroom(_player: Node3D) -> void:
	_in_classroom = false
	if _room_root and is_instance_valid(_room_root):
		_room_root.queue_free()
		_room_root = null
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		_player.global_position = global_position + Vector3(0, 0.4, 0.0)

func ring_bell(is_start: bool) -> void:
	bell_rung.emit(is_start)
	var subtitle := get_tree().root.find_child("SubtitleLabel", true, false) as Label
	if subtitle:
		subtitle.text = "Звонок!" if is_start else "Перемена!"
		subtitle.visible = true
		var t := create_tween()
		t.tween_interval(1.5)
		t.tween_callback(func(): subtitle.visible = false)

func _change_floor(new_floor: int) -> void:
	if _busy:
		return
	if new_floor < 0 or new_floor >= floor_count:
		return
	if _in_classroom:
		_leave_classroom(null)
	_busy = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.35)
	await t.finished
	current_floor = new_floor
	_build_floor()
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		_player.global_position = global_position + Vector3(0, 0.4, 0)
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.35)
	await t2.finished
	_busy = false

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.65, 0.85, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.3, 0.5, 0.7)
	m.emission_energy_multiplier = 0.4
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
