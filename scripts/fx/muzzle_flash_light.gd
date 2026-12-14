extends Node
class_name MuzzleFlashLight

## Вспышка света при выстреле. Короткий OmniLight3D на 0.05 сек.

static func flash(parent: Node, position_world: Vector3, color: Color = Color(1.0, 0.85, 0.5)) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 4.0
	l.omni_range = 6.0
	parent.add_child(l)
	l.global_position = position_world
	var t := parent.get_tree().create_timer(0.06)
	t.timeout.connect(func(): if is_instance_valid(l): l.queue_free())
