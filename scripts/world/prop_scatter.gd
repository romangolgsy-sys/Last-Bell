extends Node3D
class_name PropScatter

## Городской декор: лавочки, урны, фонари, знаки, почтовые ящики.
## Из Kenney City Kit. Раскидывает вдоль дорог по районам.

@export var prop_paths: Array = [
	"res://assets/models/city/bench.glb",
	"res://assets/models/city/trash.glb",
	"res://assets/models/city/mailbox.glb",
	"res://assets/models/city/phone_booth.glb",
	"res://assets/models/city/sign.glb",
	"res://assets/models/city/planter.glb"
]
@export var streetlight_path: String = "res://assets/models/city/streetlight.glb"
@export var props_per_block: int = 2

var _prop_scenes: Array = []
var _light_scene: PackedScene = null

func _ready() -> void:
	for p in prop_paths:
		if ResourceLoader.exists(p):
			_prop_scenes.append(load(p) as PackedScene)
	if ResourceLoader.exists(streetlight_path):
		_light_scene = load(streetlight_path) as PackedScene
	_scatter_all()

func _scatter_all() -> void:
	var dm := get_tree().root.find_child("DistrictManager", true, false) as DistrictManager
	if dm == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("prop_scatter")
	for d in dm.districts:
		if d.kind == DistrictData.Kind.PARK or d.kind == DistrictData.Kind.FOREST:
			continue
		var cell := d.block_size
		var half := d.grid_size * cell * 0.5
		for i in int(d.grid_size * props_per_block):
			var angle := rng.randf() * TAU
			var r := rng.randf_range(4.0, half * 0.9)
			var pos := d.spawn_point + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
			if _prop_scenes.size() > 0:
				_spawn_prop(pos, rng)
			if _light_scene and rng.randf() < 0.35:
				_spawn_streetlight(pos + Vector3(0, 0, 3.0), rng)

func _spawn_prop(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var s: PackedScene = _prop_scenes[rng.randi() % _prop_scenes.size()]
	var inst := s.instantiate()
	var node := inst as Node3D
	if node == null:
		return
	node.position = pos
	node.rotation.y = rng.randf() * TAU
	add_child(node)

func _spawn_streetlight(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var inst := _light_scene.instantiate()
	var node := inst as Node3D
	if node == null:
		return
	node.position = pos
	node.rotation.y = rng.randf() * TAU
	add_child(node)
	var light_script := load("res://scripts/world/street_light.gd")
	if light_script:
		var holder := Node3D.new()
		holder.set_script(light_script)
		holder.position = pos + Vector3(0, 3.5, 0)
		add_child(holder)
