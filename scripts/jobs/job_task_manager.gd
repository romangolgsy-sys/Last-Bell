extends Node
class_name JobTaskManager

## Мини-задания по работам.
## courier: доставить посылку в 3 точки по очереди.
## taxi: подобрать пассажира, отвезти в точку.
## loader: перенести N ящиков из зоны A в зону B.
## programmer: мини-игра — набрать код по подсказке.
## pizzeria/cafe/shop: обслужить N клиентов (E на клиенте с подносом/товаром).

signal task_started(job_id: String, task_type: String)
signal task_progress(job_id: String, progress: int, total: int)
signal task_completed(job_id: String, pay: int)
signal task_failed(job_id: String, reason: String)

const TASK_TYPES := {
	"courier": {"type": "delivery", "points": 3, "pay": 80},
	"taxi": {"type": "taxi", "points": 2, "pay": 110},
	"loader": {"type": "boxes", "count": 5, "pay": 70},
	"programmer": {"type": "minigame", "pay": 140},
	"pizzeria": {"type": "serve", "count": 3, "pay": 45},
	"cafe": {"type": "serve", "count": 3, "pay": 50},
	"shop": {"type": "serve", "count": 4, "pay": 45}
}

var active_task: Dictionary = {}
var _player: Node3D
var _hud: Label
var _markers: Array = []
var _current_point_idx: int = 0
var _progress: int = 0
var _total: int = 0
var _carried_box: Node3D = null
var _passenger: Node3D = null
var _minigame_ui: PanelContainer
var _minigame_entry: LineEdit
var _minigame_target: String = ""
var _rng := RandomNumberGenerator.new()
var _job_id: String = ""

func _ready() -> void:
	_build_hud()
	_build_minigame_ui()
	_rng.randomize()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 16
	add_child(layer)
	_hud = Label.new()
	_hud.visible = false
	_hud.position = Vector2(20, 200)
	_hud.add_theme_font_size_override("font_size", 20)
	layer.add_child(_hud)

func _build_minigame_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 17
	add_child(layer)
	_minigame_ui = PanelContainer.new()
	_minigame_ui.visible = false
	_minigame_ui.anchor_left = 0.5
	_minigame_ui.anchor_top = 0.5
	_minigame_ui.anchor_right = 0.5
	_minigame_ui.anchor_bottom = 0.5
	_minigame_ui.offset_left = -220.0
	_minigame_ui.offset_top = -120.0
	_minigame_ui.offset_right = 220.0
	_minigame_ui.offset_bottom = 120.0
	layer.add_child(_minigame_ui)
	var v := VBoxContainer.new()
	_minigame_ui.add_child(v)
	var title := Label.new()
	title.text = "Задание: набери код"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	v.add_child(title)
	var t := Label.new()
	t.name = "Target"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	v.add_child(t)
	_minigame_entry = LineEdit.new()
	_minigame_entry.placeholder_text = "Введи код и нажми Enter"
	_minigame_entry.text_submitted.connect(_on_minigame_submit)
	v.add_child(_minigame_entry)
	var cancel := Button.new()
	cancel.text = "Отмена"
	cancel.pressed.connect(_cancel_minigame)
	v.add_child(cancel)

func _unhandled_input(event: InputEvent) -> void:
	if _minigame_ui.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_G:
			if _carried_box and active_task.get("type", "") == "boxes":
				_drop_box()
				return
			if _passenger and active_task.get("type", "") == "taxi":
				_drop_passenger()
				return

func start_task(job_id: String) -> bool:
	if not active_task.is_empty():
		task_failed.emit(job_id, "Уже идёт задание")
		return false
	if not TASK_TYPES.has(job_id):
		task_failed.emit(job_id, "Неизвестная работа")
		return false
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		task_failed.emit(job_id, "Нет игрока")
		return false
	var cfg: Dictionary = TASK_TYPES[job_id].duplicate()
	active_task = cfg
	active_task["job_id"] = job_id
	_job_id = job_id
	_progress = 0
	_current_point_idx = 0
	_hud.visible = true
	task_started.emit(job_id, cfg.type)
	match cfg.type:
		"delivery": _setup_delivery(cfg)
		"taxi": _setup_taxi(cfg)
		"boxes": _setup_boxes(cfg)
		"minigame": _setup_minigame(cfg)
		"serve": _setup_serve(cfg)
	return true

func _setup_delivery(cfg: Dictionary) -> void:
	_total = int(cfg.points)
	_markers.clear()
	var origin := _player.global_position
	for i in _total:
		var angle := _rng.randf() * TAU
		var r := _rng.randf_range(18.0, 45.0)
		var pos := origin + Vector3(cos(angle) * r, 0.6, sin(angle) * r)
		var m := _make_marker(pos, Color(0.3, 0.8, 0.35))
		_markers.append(m)
	_update_hud()

func _setup_taxi(cfg: Dictionary) -> void:
	_total = int(cfg.points)
	_markers.clear()
	var origin := _player.global_position
	var pickup := origin + Vector3(_rng.randf_range(-15, 15), 0.6, _rng.randf_range(-15, 15))
	_markers.append(_make_marker(pickup, Color(0.9, 0.75, 0.2)))
	var dest := origin + Vector3(_rng.randf_range(25, 50), 0.6, _rng.randf_range(25, 50))
	_markers.append(_make_marker(dest, Color(0.3, 0.7, 0.95)))
	_update_hud()

func _setup_boxes(cfg: Dictionary) -> void:
	_total = int(cfg.count)
	var origin := _player.global_position
	for i in _total:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 0.6, 0.6)
		b.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.65, 0.48, 0.28)
		b.material_override = mat
		b.position = origin + Vector3(_rng.randf_range(-6, 6), 0.3, _rng.randf_range(-6, 6))
		get_tree().current_scene.add_child(b)
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Взять ящик"
		zone.interacted.connect(_on_take_box.bind(b))
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.8, 0.8, 0.8)
		col.shape = shape
		zone.add_child(col)
		b.add_child(zone)
	var drop := _make_marker(origin + Vector3(8, 0.6, 8), Color(0.9, 0.6, 0.2))
	drop.name = "DropZone"
	_markers.append(drop)
	_update_hud()

func _setup_minigame(cfg: Dictionary) -> void:
	_total = 1
	_minigame_target = _make_code()
	var t := _minigame_ui.find_child("Target", true, false) as Label
	if t:
		t.text = _minigame_target
	_minigame_ui.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_minigame_entry.text = ""
	_minigame_entry.grab_focus()
	_update_hud()

func _setup_serve(cfg: Dictionary) -> void:
	_total = int(cfg.count)
	var origin := _player.global_position
	for i in _total:
		var pos := origin + Vector3(_rng.randf_range(-8, 8), 0.0, _rng.randf_range(-8, 8))
		var client := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.32
		cm.height = 1.7
		client.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.6, 0.6, 0.7)
		client.material_override = mat
		client.position = pos + Vector3(0, 0.85, 0)
		get_tree().current_scene.add_child(client)
		var zone := Interactable.new()
		zone.collision_layer = 4
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = true
		zone.prompt = "Обслужить клиента"
		zone.interacted.connect(_on_serve_client.bind(client))
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.0, 1.8, 1.0)
		col.shape = shape
		zone.add_child(col)
		client.add_child(zone)
	_update_hud()

func _make_marker(pos: Vector3, color: Color) -> Node3D:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 1.2
	cyl.height = 0.4
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.2
	m.material_override = mat
	m.position = pos
	get_tree().current_scene.add_child(m)
	return m

func _make_code() -> String:
	var s := ""
	for i in 4:
		s += str(_rng.randi_range(0, 9))
	return s

func _on_take_box(box: Node3D, _player_node: Node3D) -> void:
	if _carried_box != null:
		return
	_carried_box = box
	box.visible = false
	_progress += 1
	_update_hud()

func _drop_box() -> void:
	if _carried_box == null:
		return
	var drop := _find_drop_zone()
	if drop and _player.global_position.distance_to(drop.global_position) < 4.0:
		_carried_box.queue_free()
		_carried_box = null
		if _progress >= _total:
			_complete_task()
	else:
		_carried_box.visible = true
		_carried_box = null
		_progress = max(0, _progress - 1)
	_update_hud()

func _drop_passenger() -> void:
	if _passenger == null:
		return
	_passenger.visible = true
	_passenger = null
	_progress = max(0, _progress - 1)
	_update_hud()

func _find_drop_zone() -> Node3D:
	for m in _markers:
		if is_instance_valid(m) and m.name == "DropZone":
			return m
	return null

func _on_serve_client(client: Node3D, _player_node: Node3D) -> void:
	if not is_instance_valid(client):
		return
	client.queue_free()
	_progress += 1
	_update_hud()
	if _progress >= _total:
		_complete_task()

func _on_minigame_submit(text: String) -> void:
	if text.strip_edges() == _minigame_target:
		_close_minigame(true)
	else:
		_minigame_entry.text = ""
		_flash_hint("Неверно")

func _cancel_minigame() -> void:
	_close_minigame(false)

func _close_minigame(success: bool) -> void:
	_minigame_ui.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if success:
		_progress = _total
		_complete_task()
	else:
		task_failed.emit(_job_id, "Отменено")
		_cleanup_markers()
		active_task = {}

func _flash_hint(text: String) -> void:
	var t := _minigame_ui.find_child("Target", true, false) as Label
	if t:
		t.text = text

func _process(_delta: float) -> void:
	if active_task.is_empty():
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var t: String = active_task.type
	if t == "delivery":
		_check_point_reach(4.0)
	elif t == "taxi":
		_check_taxi()
	elif t == "boxes":
		_carried_box_visual()
	elif t == "serve":
		pass

func _check_point_reach(radius: float) -> void:
	if _current_point_idx >= _markers.size():
		_complete_task()
		return
	var m = _markers[_current_point_idx]
	if m and is_instance_valid(m) and _player.global_position.distance_to(m.global_position) < radius:
		m.queue_free()
		_current_point_idx += 1
		_progress += 1
		_update_hud()
		if _progress >= _total:
			_complete_task()

func _check_taxi() -> void:
	if _markers.size() < 2:
		return
	if _progress == 0:
		var pickup = _markers[0]
		if pickup and is_instance_valid(pickup) and _player.global_position.distance_to(pickup.global_position) < 5.0:
			pickup.queue_free()
			_progress = 1
			_passenger = _make_passenger()
			_update_hud()
	elif _progress == 1:
		var dest = _markers[1]
		if dest and is_instance_valid(dest) and _player.global_position.distance_to(dest.global_position) < 5.0:
			dest.queue_free()
			if _passenger and is_instance_valid(_passenger):
				_passenger.queue_free()
				_passenger = null
			_progress = 2
			_update_hud()
			_complete_task()

func _make_passenger() -> Node3D:
	var p := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.3
	cm.height = 1.6
	p.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.6, 0.4)
	p.material_override = mat
	get_tree().current_scene.add_child(p)
	return p

func _carried_box_visual() -> void:
	if _carried_box and is_instance_valid(_carried_box) and _player:
		_carried_box.global_position = _player.global_position + Vector3(0, 2.2, 0) - _player.global_transform.basis.z * 0.6
	elif _carried_box and not is_instance_valid(_carried_box):
		_carried_box = null

func _update_hud() -> void:
	_hud.text = "%s: %d/%d" % [_job_id, _progress, _total]

func _complete_task() -> void:
	var pay: int = int(active_task.get("pay", 50))
	Game.add_money(pay)
	_cleanup_markers()
	if _carried_box and is_instance_valid(_carried_box):
		_carried_box.queue_free()
	_carried_box = null
	if _passenger and is_instance_valid(_passenger):
		_passenger.queue_free()
	_passenger = null
	_hud.visible = false
	var jid := _job_id
	active_task = {}
	task_completed.emit(jid, pay)

func _cleanup_markers() -> void:
	for m in _markers:
		if is_instance_valid(m):
			m.queue_free()
	_markers.clear()

func cancel_task() -> void:
	if active_task.is_empty():
		return
	var jid := _job_id
	_cleanup_markers()
	if _carried_box and is_instance_valid(_carried_box):
		_carried_box.queue_free()
	_carried_box = null
	if _passenger and is_instance_valid(_passenger):
		_passenger.queue_free()
	_passenger = null
	_hud.visible = false
	active_task = {}
	task_failed.emit(jid, "Отменено")
