extends Interactable
class_name FireSource

## Источник пожара: поджигается E, вызывает пожарных.
## Горит, пока не приедут пожарные.

@export var fire_color: Color = Color(1.0, 0.45, 0.15)
@export var auto_ignite: bool = false

var _burning: bool = false
var _light: OmniLight3D
var _particles: GPUParticles3D
var _dispatch: EmergencyDispatch

func _ready() -> void:
	prompt = "Поджечь"
	interacted.connect(_on_interacted)
	_dispatch = get_tree().root.find_child("EmergencyDispatch", true, false) as EmergencyDispatch
	if auto_ignite:
		call_deferred("ignite")

func _on_interacted(_player: Node3D) -> void:
	ignite()

func ignite() -> void:
	if _burning:
		return
	_burning = true
	prompt = "Горит"
	enabled = false
	_build_fire_fx()
	if _dispatch == null:
		_dispatch = get_tree().root.find_child("EmergencyDispatch", true, false) as EmergencyDispatch
	if _dispatch:
		_dispatch.report_fire(global_position)
	Game.add_wanted(1)

func _build_fire_fx() -> void:
	_light = OmniLight3D.new()
	_light.light_color = fire_color
	_light.light_energy = 3.0
	_light.omni_range = 10.0
	_light.position.y = 1.0
	add_child(_light)
	_particles = GPUParticles3D.new()
	_particles.amount = 60
	_particles.lifetime = 1.0
	_particles.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3.UP
	mat.spread = 25.0
	mat.initial_velocity_min = 1.0
	mat.initial_velocity_max = 2.5
	mat.gravity = Vector3(0, 1.5, 0)
	mat.color = fire_color
	_particles.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.25, 0.25)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.albedo_color = fire_color
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qmat
	_particles.draw_pass_1 = quad
	add_child(_particles)

func extinguish() -> void:
	if not _burning:
		return
	_burning = false
	enabled = true
	prompt = "Поджечь"
	if _light:
		_light.queue_free()
		_light = null
	if _particles:
		_particles.emitting = false
		var t := create_tween()
		t.tween_interval(1.5)
		t.tween_callback(func():
			if is_instance_valid(_particles):
				_particles.queue_free()
				_particles = null
		)
