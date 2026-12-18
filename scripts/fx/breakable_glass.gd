extends StaticBody3D
class_name BreakableGlass

## Разбиваемое стекло: при выстреле/ударе скрывается и регистрируется
## в WorldRecovery, через 60 сек возвращается.

@export var broken_alpha: float = 0.15
@export var hit_sound_path: String = "res://assets/audio/sfx/glass_break.wav"

var _broken: bool = false
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_mesh = get_node_or_null("Mesh") as MeshInstance3D
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.8, 1.6, 0.06)
		_mesh.mesh = box
		add_child(_mesh)
	_mat = _mesh.material_override as StandardMaterial3D
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.5, 0.7, 0.9, 0.5)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mesh.material_override = _mat
	set_meta("breakable_glass", true)

func apply_damage(_amount: float, _dir: Vector3 = Vector3.ZERO, hit_pos: Vector3 = Vector3.ZERO, _is_head: bool = false) -> void:
	break_glass(hit_pos)

func break_glass(hit_pos: Vector3 = Vector3.ZERO) -> void:
	if _broken:
		return
	_broken = true
	if _mat:
		_mat.albedo_color.a = broken_alpha
	var pos := hit_pos if hit_pos != Vector3.ZERO else global_position
	_play_sound(pos)
	ParticleFX.spawn(get_tree().current_scene, "dust", pos, Vector3.UP)
	var wr := get_tree().root.find_child("WorldRecovery", true, false) as WorldRecovery
	if wr:
		wr.register_glass(self, true)
	Game.add_wanted(1)

func restore() -> void:
	_broken = false
	if _mat:
		_mat.albedo_color.a = 0.5

func _play_sound(pos: Vector3) -> void:
	if not ResourceLoader.exists(hit_sound_path):
		return
	var s := load(hit_sound_path) as AudioStream
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "SFX"
	p.unit_size = 8.0
	p.max_distance = 30.0
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.play()
	var t := get_tree().create_timer(2.0)
	t.timeout.connect(func(): if is_instance_valid(p): p.queue_free())
