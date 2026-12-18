extends Node
class_name RaceManager

## Ночные гонки: контрольные точки, таймер, соперники, награда.
## Старт с зоны (E), гонка только ночью или по кнопке.

signal race_started(route_id: String)
signal race_checkpoint(index: int, total: int)
signal race_finished(time: float, place: int, reward: int)
signal race_failed(reason: String)

const REWARDS := [500, 250, 100]
const NIGHT_ONLY := false

var active_race: Dictionary = {}
var _checkpoints: Array = []
var _current_index: int = 0
var _timer: float = 0.0
var _player: Node3D
var _opponents: Array = []
var _hud: Label
var _start_pos: Vector3
var _route_id: String = "downtown_loop"

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 14
	add_child(layer)
	_hud = Label.new()
	_hud.visible = false
	_hud.position = Vector2(20, 170)
	_hud.add_theme_font_size_override("font_size", 20)
	layer.add_child(_hud)

func _process(delta: float) -> void:
	if active_race.is_empty():
		return
	_timer += delta
	var total := _checkpoints.size()
	_hud.text = "Гонка: точка %d/%d — %.1f сек" % [_current_index, total, _timer]
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	if _current_index < total:
		var cp: Node3D = _checkpoints[_current_index]
		if cp and is_instance_valid(cp) and _player.global_position.distance_to(cp.global_position) < 6.0:
			cp.visible = false
			_current_index += 1
			race_checkpoint.emit(_current_index, total)
	else:
		_finish_race()

func start_race(route_id: String = "downtown_loop") -> bool:
	if not active_race.is_empty():
		race_failed.emit("Гонка уже идёт")
		return false
	if NIGHT_ONLY and not TimeManager.is_night():
		race_failed.emit("Гонки только ночью")
		return false
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		race_failed.emit("Нет игрока")
		return false
	_route_id = route_id
	_timer = 0.0
	_current_index = 0
	_start_pos = _player.global_position
	_checkpoints = _build_route(route_id)
	active_race = {"route": route_id}
	_hud.visible = true
	_spawn_opponents(route_id)
	race_started.emit(route_id)
	return true

func _build_route(route_id: String) -> Array:
	var pts: Array = []
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	var center := Vector3.ZERO
	if dm:
		var d := dm.get_district(route_id)
		if d:
			center = d.spawn_point
	var r := 28.0
	for i in 6:
		var angle := float(i) / 6.0 * TAU
		var pos := center + Vector3(cos(angle) * r, 0.6, sin(angle) * r)
		var cp := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.4
		mesh.bottom_radius = 1.4
		mesh.height = 0.6
		cp.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.75, 0.2)
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.7, 0.15)
		mat.emission_energy_multiplier = 1.5
		cp.material_override = mat
		cp.position = pos
		get_tree().current_scene.add_child(cp)
		pts.append(cp)
	return pts

func _spawn_opponents(route_id: String) -> void:
	_opponents.clear()
	var vscene := load("res://scenes/vehicles/vehicle.tscn") as PackedScene
	if vscene == null:
		return
	for i in 2:
		var inst := vscene.instantiate()
		var v := inst as Vehicle
		if v == null:
			continue
		var d := VehicleData.new()
		d.id = "race_car_%d" % i
		d.display_name = "Соперник"
		d.kind = VehicleData.Kind.SPORT
		d.body_size = Vector3(1.9, 1.1, 4.3)
		d.mass = 900.0
		d.engine_force_max = 560.0
		d.max_speed_kmh = 190.0
		d.body_color = Color(randf(), randf(), randf())
		v.data = d
		var side := -2.5 if i == 0 else 2.5
		v.position = _start_pos + Vector3(side, 0.5, 0.0)
		get_tree().current_scene.add_child(v)
		v.add_to_group("vehicle")
		_opponents.append({"vehicle": v, "progress": 0.0})

func _physics_process(delta: float) -> void:
	if active_race.is_empty():
		return
	var total := _checkpoints.size()
	if total == 0:
		return
	for op in _opponents:
		var v: Vehicle = op.vehicle
		if v == null or not is_instance_valid(v):
			continue
		var target_idx := clampi(int(op.progress), 0, total - 1)
		var cp: Node3D = _checkpoints[target_idx]
		if cp == null or not is_instance_valid(cp):
			continue
		var to := cp.global_position - v.global_position
		to.y = 0.0
		if to.length() < 5.0:
			op.progress += 1.0
			if op.progress >= total:
				op["finished"] = true
			continue
		if to.length() > 0.01:
			var dir := to.normalized()
			v.linear_velocity = Vector3(dir.x * 16.0, v.linear_velocity.y, dir.z * 16.0)
			v.look_at(v.global_position + dir, Vector3.UP)

func _finish_race() -> void:
	var total_time := _timer
	var place := 1
	for op in _opponents:
		if op.get("finished", false):
			place += 1
	var reward: int = REWARDS[clampi(place - 1, 0, REWARDS.size() - 1)]
	Game.add_money(reward)
	Game.add_reputation("civilians", 2)
	for cp in _checkpoints:
		if cp and is_instance_valid(cp):
			cp.queue_free()
	for op in _opponents:
		var v: Vehicle = op.vehicle
		if v and is_instance_valid(v):
			v.queue_free()
	_checkpoints.clear()
	_opponents.clear()
	active_race = {}
	_hud.visible = false
	race_finished.emit(total_time, place, reward)

func cancel_race() -> void:
	if active_race.is_empty():
		return
	for cp in _checkpoints:
		if cp and is_instance_valid(cp):
			cp.queue_free()
	for op in _opponents:
		var v: Vehicle = op.vehicle
		if v and is_instance_valid(v):
			v.queue_free()
	_checkpoints.clear()
	_opponents.clear()
	active_race = {}
	_hud.visible = false
	race_failed.emit("Отменено")
