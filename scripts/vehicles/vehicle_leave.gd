extends Node
class_name VehicleLeave

@export var player_path: NodePath = ^".."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			var current := get_tree().get_first_node_in_group("vehicle_driver")
			if current and current.has_method("exit_vehicle"):
				current.exit_vehicle()
