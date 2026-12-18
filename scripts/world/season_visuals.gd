extends Node
class_name SeasonVisuals

## Сезонный визуал: зимой снег на земле и крышах, осенью тёплый оттенок.
## Меняет цвет пола и добавляет снежный покров.

@export var snow_plane_y: float = 0.06
@export var snow_color: Color = Color(0.92, 0.94, 0.97)
@export var autumn_tint: Color = Color(0.85, 0.68, 0.45)

var _snow_node: MeshInstance3D
var _ground_nodes: Array = []

func _ready() -> void:
	TimeManager.season_changed.connect(_on_season)
	call_deferred("_apply")

func _on_season(_s: String) -> void:
	_apply()

func _apply() -> void:
	var s := TimeManager.get_season()
	if s == "winter":
		_ensure_snow(true)
	else:
		_ensure_snow(false)

func _ensure_snow(on: bool) -> void:
	if _snow_node == null:
		_snow_node = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1200, 1200)
		_snow_node.mesh = plane
		var mat := StandardMaterial3D.new()
		mat.albedo_color = snow_color
		mat.roughness = 0.95
		_snow_node.material_override = mat
		_snow_node.position.y = snow_plane_y
		add_child(_snow_node)
	_snow_node.visible = on
