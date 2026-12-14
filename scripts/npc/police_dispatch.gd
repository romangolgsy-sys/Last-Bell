extends Node3D
class_name PoliceDispatch

## Слушает розыск. Спавнит копов по звёздам, раздаёт им activate().
## При wanted=0 деактивирует и убирает.

@export var officer_scene: PackedScene
@export var spawn_radius_min: float = 20.0
@export var spawn_radius_max: float = 30.0
@export var max_officers: int = 6

var _officers: Array[PoliceOfficer] = []

func _ready() -> void:
	if officer_scene == null:
		officer_scene = load("res://scenes/npc/police_officer.tscn")
	Game.wanted_changed.connect(_on_wanted_changed)
	_on_wanted_changed(Game.wanted_level)

func _on_wanted_changed(level: int) -> void:
	var want := clampi(level, 0, max_officers)
	while _officers.size() < want:
		_spawn_officer()
	if level == 0:
		_clear_all()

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
	_officers.append(off)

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
