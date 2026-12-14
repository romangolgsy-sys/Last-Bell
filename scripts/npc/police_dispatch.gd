extends Node3D
class_name PoliceDispatch

@export var officer_scene: PackedScene
@export var spawn_radius_min: float = 20.0
@export var spawn_radius_max: float = 32.0
@export var max_officers: int = 12
@export var respawn_delay: float = 4.0

var _officers: Array[PoliceOfficer] = []
var _pending: int = 0
var _respawn_timer: float = 0.0

func _ready() -> void:
	if officer_scene == null:
		officer_scene = load("res://scenes/npc/police_officer.tscn")
	Game.wanted_changed.connect(_on_wanted_changed)
	_on_wanted_changed(Game.wanted_level)

func _on_wanted_changed(level: int) -> void:
	if level <= 0:
		_clear_all()
		_pending = 0
		return
	var want := clampi(level * 2, 1, max_officers)
	var alive := _alive_count()
	_pending = max(0, want - alive)
	_spawn_pending()

func _spawn_pending() -> void:
	while _pending > 0 and _alive_count() < max_officers:
		_spawn_officer()
		_pending -= 1

func _spawn_officer() -> void:
	if officer_scene == null:
		return
	var inst := officer_scene.instantiate()
	var off := inst as PoliceOfficer
	if off == null:
		return
	var player := _find_player()
	var center: Vector3 = player.global_position if player else global_position
	var angle := randf() * TAU
	var r := randf_range(spawn_radius_min, spawn_radius_max)
	off.position = center + Vector3(cos(angle) * r, 0.5, sin(angle) * r)
	add_child(off)
	off.activate()
	off.died.connect(_on_officer_died)
	_officers.append(off)

func _on_officer_died(_o: PoliceOfficer) -> void:
	_officers.erase(_o)
	_pending = max(_pending, 1)
	_respawn_timer = respawn_delay

func _process(delta: float) -> void:
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0 and Game.wanted_level > 0:
			_spawn_pending()

func _alive_count() -> int:
	var n := 0
	for o in _officers:
		if is_instance_valid(o):
			n += 1
	return n

func _clear_all() -> void:
	for o in _officers:
		if is_instance_valid(o):
			o.queue_free()
	_officers.clear()

func _find_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null
