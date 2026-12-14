extends Node
class_name WeaponWheel

## Колесо мыши переключает активный слот инвентаря.
## Замедление времени и размытие — позже. Сейчас чистое переключение.

@export var player_path: NodePath = ^".."
@export var wheel_deadzone: float = 0.0

var _inventory: Inventory

func _ready() -> void:
	var player := get_node_or_null(player_path) as Node
	if player:
		_inventory = player.get_node_or_null("Inventory") as Inventory

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if _inventory == null:
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_inventory.cycle_active(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_inventory.cycle_active(1)
