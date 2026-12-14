extends Node
class_name SkyController

## Грузит панораму неба, если файл есть. Если нет — остаётся процедурное небо.
## Поддерживает .hdr и .png.

@export var panorama_path: String = "res://assets/textures/sky_panorama.hdr"
@export var fallback_png_path: String = "res://assets/textures/sky_panorama.png"
@export var sky_rotation_speed: float = 0.4

var _sky: Sky
var _mat: PanoramaSkyMaterial
var _world_env: WorldEnvironment

func _ready() -> void:
	_world_env = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if _world_env == null:
		return
	_build_panorama()

func _build_panorama() -> void:
	var path := panorama_path
	if not ResourceLoader.exists(path):
		path = fallback_png_path
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	_mat = PanoramaSkyMaterial.new()
	_mat.panorama = tex
	_sky = Sky.new()
	_sky.sky_material = _mat
	_world_env.environment.sky = _sky

func _process(delta: float) -> void:
	if _mat and _world_env:
		var env := _world_env.environment
		if env.sky:
			env.sky_rotation.y += delta * sky_rotation_speed * 0.01
