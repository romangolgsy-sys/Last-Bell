extends Node
class_name UseHandler

## F — использовать активный предмет (еда, аптечка). Слушает Inventory.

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
			_inventory.use_active()
