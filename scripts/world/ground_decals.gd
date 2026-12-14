extends Node3D
class_name GroundDecals

## Трава-спрайты, цветы, галька на земле. Из Kenney Nature Kit.
## Билборды травы с частицами для мобилки.

@export var grass_paths: Array = [
	"res://assets/models/nature/grass.glb",
	"res://assets/models/nature/grass_large.glb",
	"res://assets/models/nature/flower.glb"
]
@export var grass_per_square: float = 1.5

var _scenes: Array = []

func _ready() -> void:
	for p in grass_paths:
		if ResourceLoader.exists(p):
			_scenes.append(load(p) as PackedScene)
	_scatter_all()

func _scatter_all() -> void:
	if _scenes.is_empty():
		return
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ground_decals")
	for d in dm.districts:
		var count := int(d.grid_size * d.grid_size * grass_per_square)
		if count <= 0:
			continue
		var half := d.grid_size * d.block_size * 0.5
		for i in count:
			var pos := d.spawn_point + Vector3(rng.randf_range(-half, half), 0.0, rng.randf_range(-half, half))
			var s: PackedScene = _scenes[rng.randi() % _scenes.size()]
			var inst := s.instantiate()
			var node := inst as Node3D
			if node == null:
				continue
			node.position = pos
			node.rotation.y = rng.randf() * TAU
			var sc := rng.randf_range(0.6, 1.3)
			node.scale = Vector3(sc, sc, sc)
			add_child(node)
