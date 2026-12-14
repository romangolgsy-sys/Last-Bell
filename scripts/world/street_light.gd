extends Node3D
class_name StreetLight

## Уличный фонарь. Столб + лампа. Авто-вкл по is_night().
## Ставится генератором районов или руками.

@export var pole_height: float = 4.0
@export var light_energy: float = 2.2
@export var light_range: float = 12.0
@export var light_color: Color = Color(1.0, 0.85, 0.55)
@export var shadow_enabled: bool = false

var _light: OmniLight3D

func _ready() -> void:
	_build_pole()
	_build_light()
	TimeManager.minute_passed.connect(_on_minute)
	_update_light()

func _build_pole() -> void:
	if get_node_or_null("Pole") != null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Pole"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.06
	mesh.bottom_radius = 0.08
	mesh.height = pole_height
	mi.mesh = mesh
	mi.position.y = pole_height * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.18, 0.2)
	mi.material_override = mat
	add_child(mi)

func _build_light() -> void:
	_light = get_node_or_null("Light") as OmniLight3D
	if _light == null:
		_light = OmniLight3D.new()
		_light.name = "Light"
		_light.position.y = pole_height
		add_child(_light)
	_light.light_color = light_color
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.shadow_enabled = shadow_enabled

func _on_minute(_h: int, _m: int) -> void:
	_update_light()

func _update_light() -> void:
	if _light:
		_light.visible = TimeManager.is_night()
