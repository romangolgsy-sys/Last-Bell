extends Node
class_name FireReportHotkey

## Клавиша B — сообщить о пожаре в текущей точке (для теста и вызова пожарных).

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_B:
			var player := get_tree().get_first_node_in_group("player")
			if player == null:
				return
			var dispatch := get_tree().root.find_child("EmergencyDispatch", true, false) as EmergencyDispatch
			if dispatch:
				dispatch.report_fire(player.global_position + (-player.global_transform.basis.z) * 5.0)
