extends Node3D
class_name ParticleFX

## Универсальный одноразовый партикл-эмиттер. Спавнится, живёт N сек, исчезает.
## Используется для вспышки ствола, дыма, крови, пыли.

@export var one_shot_lifetime: float = 0.6

static func spawn(parent: Node, kind: String, position_world: Vector3, direction: Vector3 = Vector3.UP) -> Node3D:
	var node := Node3D.new()
	node.name = "FX_" + kind
	parent.add_child(node)
	node.global_position = position_world
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 1.0
	p.lifetime = 0.5
	p.amount = 12
	p.process_material = _make_process(kind, direction)
	p.draw_pass_1 = _make_mesh(kind)
	p.global_position = position_world
	node.add_child(p)
	var timer := node.get_tree().create_timer(1.0)
	timer.timeout.connect(func(): if is_instance_valid(node): node.queue_free())
	return node

static func _make_process(kind: String, direction: Vector3) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.08
	m.direction = direction.normalized() if direction.length() > 0.01 else Vector3.UP
	match kind:
		"muzzle":
			m.spread = 12.0
			m.initial_velocity_min = 3.0
			m.initial_velocity_max = 6.0
			m.gravity = Vector3.ZERO
			m.scale_min = 0.4
			m.scale_max = 0.9
			m.color = Color(1.0, 0.85, 0.45, 1.0)
		"smoke":
			m.spread = 30.0
			m.initial_velocity_min = 0.4
			m.initial_velocity_max = 1.2
			m.gravity = Vector3(0, 0.6, 0)
			m.scale_min = 0.8
			m.scale_max = 1.6
			m.color = Color(0.6, 0.6, 0.62, 0.5)
		"blood":
			m.spread = 45.0
			m.initial_velocity_min = 1.5
			m.initial_velocity_max = 4.0
			m.gravity = Vector3(0, -9.8, 0)
			m.scale_min = 0.3
			m.scale_max = 0.7
			m.color = Color(0.55, 0.05, 0.05, 1.0)
		"dust":
			m.spread = 60.0
			m.initial_velocity_min = 0.6
			m.initial_velocity_max = 1.8
			m.gravity = Vector3(0, 0.3, 0)
			m.scale_min = 1.0
			m.scale_max = 2.0
			m.color = Color(0.65, 0.62, 0.55, 0.45)
		_:
			m.spread = 20.0
			m.initial_velocity_min = 1.0
			m.initial_velocity_max = 2.0
			m.color = Color(1, 1, 1, 0.8)
	return m

static func _make_mesh(kind: String) -> Mesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match kind:
		"muzzle":
			mat.albedo_color = Color(1.0, 0.9, 0.5, 0.9)
		"smoke":
			mat.albedo_color = Color(0.6, 0.6, 0.62, 0.45)
		"blood":
			mat.albedo_color = Color(0.55, 0.05, 0.05, 1.0)
		"dust":
			mat.albedo_color = Color(0.65, 0.62, 0.55, 0.4)
		_:
			mat.albedo_color = Color(1, 1, 1, 0.8)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	quad.material = mat
	return quad
