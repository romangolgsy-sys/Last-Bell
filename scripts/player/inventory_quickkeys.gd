extends Node
class_name InventoryQuickkeys

## Быстрые слоты 1-9 цифрами. Активный слот подсвечивается в HUD.

@export var player_path: NodePath = ^".."

var _inventory: Inventory

func _ready() -> void:
	var player := get_node_or_null(player_path) as Node
	if player:
		_inventory = player.get_node_or_null("Inventory") as Inventory

func _unhandled_input(event: InputEvent) -> void:
	if _inventory == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode
		if code >= KEY_1 and code <= KEY_9:
			_inventory.set_active(code - KEY_1)
