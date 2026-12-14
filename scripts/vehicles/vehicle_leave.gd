extends Node
class_name VehicleLeave

## Слушает клавишу F — выйти из машины, если игрок в ней.
## Вешается на игрока или на машину-контроллер.

@export var player_path: NodePath = ^".."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			var player := get_node_or_null(player_path) as Node3D
			if player == null:
				return
			var current := get_tree().get_first_node_in_group("vehicle_driver")
			if current and current.has_method("exit_vehicle"):
				current.exit_vehicle()
