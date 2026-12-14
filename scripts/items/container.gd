extends Interactable
class_name Container

## Контейнер: шкаф, сундук, ящик. E — открыть, забрать всё содержимое.
## Держит список предметов внутри.

@export var items: Array = []
@export var container_name: String = "Шкаф"
@export var loot_all_on_open: bool = true

func _ready() -> void:
	if prompt == "Взаимодействовать":
		prompt = "Открыть " + container_name
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	var inv := player.get_node_or_null("Inventory") as Inventory
	if inv == null:
		return
	if not loot_all_on_open:
		return
	for entry in items:
		if typeof(entry) == TYPE_DICTIONARY:
			var data: ItemData = entry.get("data")
			var amount: int = int(entry.get("amount", 1))
			if data:
				inv.add_item(data, amount)
		elif entry is ItemData:
			inv.add_item(entry, 1)
	items.clear()
	enabled = false
	prompt = container_name + " пуст"
