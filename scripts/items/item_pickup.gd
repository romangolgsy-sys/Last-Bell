extends Interactable
class_name ItemPickup

## Предмет на земле. E — подобрать.
## Сам предмет — RigidBody3D, чтобы падал и катился.

@export var item_data: ItemData
@export var amount: int = 1

func _ready() -> void:
	if item_data:
		prompt = "Взять: " + item_data.display_name
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	var inv := player.get_node_or_null("Inventory") as Inventory
	if inv == null:
		return
	if inv.add_item(item_data, amount):
		queue_free()
