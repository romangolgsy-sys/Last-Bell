extends Node3D
class_name NatureScatter

## Расставляет деревья, камни, кусты по району. Модели из Kenney Nature Kit.
## Если моделей нет — пропускает (не падает). Деревья с LOD-дистанцией.

@export var tree_paths: Array = [
	"res://assets/models/nature/tree_pine.glb",
	"res://assets/models/nature/tree_default.glb",
	"res://assets/models/nature/tree_oak.glb"
]
@export var rock_paths: Array = [
	"res://assets/models/nature/rock_large.glb",
	"res://assets/models/nature/rock_small.glb"
]
@export var bush_paths: Array = [
	"res://assets/models/nature/bush.glb"
]
@export var tree_lod_distance: float = 90.0
@export var rock_lod_distance: float = 60.0

var _tree_scenes: Array = []
var _rock_scenes: Array = []
var _bush_scenes: Array = []

func _ready() -> void:
	_load_scenes()
	_scatter_all()

func _load_scenes() -> void:
	for p in tree_paths:
		var s := _try_load(p)
		if s:
			_tree_scenes.append(s)
	for p in rock_paths:
		var s := _try_load(p)
		if s:
			_rock_scenes.append(s)
	for p in bush_paths:
		var s := _try_load(p)
		if s:
			_bush_scenes.append(s)

func _try_load(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as PackedScene

func _scatter_all() -> void:
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("nature_scatter")
	for d in dm.districts:
		var density := d.tree_density
		var count := int(d.grid_size * d.grid_size * density * 0.6)
		if count <= 0:
			continue
		for i in count:
			var angle := rng.randf() * TAU
			var r := rng.randf_range(5.0, d.grid_size * d.block_size * 0.45)
			var pos := d.spawn_point + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
			if _tree_scenes.size() > 0 and rng.randf() < 0.75:
				_spawn_tree(pos, rng)
			elif _rock_scenes.size() > 0 and rng.randf() < 0.5:
				_spawn_rock(pos, rng)
			elif _bush_scenes.size() > 0:
				_spawn_bush(pos, rng)

func _spawn_tree(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var s: PackedScene = _tree_scenes[rng.randi() % _tree_scenes.size()]
	var inst := s.instantiate()
	var node := inst as Node3D
	if node == null:
		return
	node.position = pos
	var sc := rng.randf_range(0.8, 1.4)
	node.scale = Vector3(sc, sc, sc)
	node.rotation.y = rng.randf() * TAU
	add_child(node)
	_set_lod(node, tree_lod_distance)

func _spawn_rock(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var s: PackedScene = _rock_scenes[rng.randi() % _rock_scenes.size()]
	var inst := s.instantiate()
	var node := inst as Node3D
	if node == null:
		return
	node.position = pos
	var sc := rng.randf_range(0.5, 1.2)
	node.scale = Vector3(sc, sc, sc)
	node.rotation.y = rng.randf() * TAU
	add_child(node)
	_set_lod(node, rock_lod_distance)

func _spawn_bush(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var s: PackedScene = _bush_scenes[rng.randi() % _bush_scenes.size()]
	var inst := s.instantiate()
	var node := inst as Node3D
	if node == null:
		return
	node.position = pos
	node.scale = Vector3.ONE * rng.randf_range(0.7, 1.1)
	add_child(node)

func _set_lod(node: Node3D, dist: float) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visibility_range_end = dist
			(c as MeshInstance3D).visibility_range_end_margin = 8.0
			(c as MeshInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_set_lod(c, dist) if c is Node3D and not (c is MeshInstance3D) else null
