extends Node
class_name SkyController

## Управляет панорамой неба, если скайбокс-текстура задана.
## Если текстуры нет — работает со штатным ProceduralSky.

@export var panorama_path: String = "res://assets/textures/sky_panorama.png"
@export var sky_rotation_speed: float = 0.4

var _sky: Sky
var _mat: PanoramaSkyMaterial
var _sky_node: WorldEnvironment

func _ready() -> void:
	_sky_node = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if _sky_node == null:
		return
	if ResourceLoader.exists(panorama_path):
		_build_panorama()

func _build_panorama() -> void:
	var tex := load(panorama_path) as Texture2D
	if tex == null:
		return
	_mat = PanoramaSkyMaterial.new()
	_mat.panorama = tex
	_sky = Sky.new()
	_sky.sky_material = _mat
	_sky_node.environment.sky = _sky

func _process(delta: float) -> void:
	if _mat and _sky_node:
		var env := _sky_node.environment
		if env.sky:
			env.sky_rotation.y += delta * sky_rotation_speed * 0.01
