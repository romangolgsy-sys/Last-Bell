extends MeshInstance3D
class_name WaterBody

## Вода: плоскость с шейдером, лёгкая волна, прозрачность.
## Ставится как отдельный узел. Куб-объём под водой — триггер утопления.

@export var size: Vector2 = Vector2(2000, 2000)
@export var wave_height: float = 0.15
@export var wave_speed: float = 0.6
@export var wave_frequency: float = 0.8
@export var water_color: Color = Color(0.08, 0.22, 0.32, 0.72)
@export var surface_roughness: float = 0.15

var _material: ShaderMaterial

func _ready() -> void:
	_build_mesh()
	_build_material()
	_build_trigger()

func _build_mesh() -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 32
	plane.subdivide_depth = 32
	mesh = plane
	position.y = -0.4

func _build_material() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.08, 0.22, 0.32, 0.72);
uniform float wave_height = 0.15;
uniform float wave_speed = 0.6;
uniform float wave_frequency = 0.8;
uniform float roughness_val = 0.15;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;

void vertex() {
	float t = TIME * wave_speed;
	float w = sin(VERTEX.x * wave_frequency + t) * wave_height;
	w += sin(VERTEX.z * wave_frequency * 1.3 - t * 0.7) * wave_height * 0.6;
	VERTEX.y += w;
}

void fragment() {
	ALBEDO = water_color.rgb;
	ALPHA = water_color.a;
	ROUGHNESS = roughness_val;
	METALLIC = 0.1;
	SPECULAR = 0.6;
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.4;
}
"""
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("water_color", water_color)
	_material.set_shader_parameter("wave_height", wave_height)
	_material.set_shader_parameter("wave_speed", wave_speed)
	_material.set_shader_parameter("wave_frequency", wave_frequency)
	_material.set_shader_parameter("roughness_val", surface_roughness)
	material_override = _material

func _build_trigger() -> void:
	var area := Area3D.new()
	area.name = "WaterTrigger"
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 4.0, size.y)
	col.shape = shape
	col.position.y = -2.0
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		Game.apply_damage(3.0, "утонул")
