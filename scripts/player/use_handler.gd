extends Node
class_name UseHandler

## F — использовать активный предмет (еда, аптечка). Не срабатывает, если игрок за рулём.

@export var player_path: NodePath = ^".."
var _inventory: Inventory

func _ready() -> void:
	var p := get_node_or_null(player_path) as Node
	if p:
		_inventory = p.get_node_or_null("Inventory") as Inventory

func _unhandled_input(event: InputEvent) -> void:
	if _inventory == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			var p := get_node_or_null(player_path) as Node
			if p and p.is_in_group("vehicle_driver"):
				return
			_inventory.use_active()
