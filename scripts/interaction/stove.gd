extends Interactable
class_name Stove

## Плита. E — открыть мини-меню готовки (список рецептов).
## Готовит еду из ингредиентов в инвентаре. Еда кладётся в инвентарь.

signal food_cooked(item_data: ItemData)

@export var recipes: Array = []

func _ready() -> void:
	prompt = "Готовить"
	interacted.connect(_on_interacted)
	if recipes.is_empty():
		recipes = _default_recipes()

func _default_recipes() -> Array:
	return [
		{"id": "sandwich", "name": "Бутерброд", "need": {}, "result": "food", "hunger": 35.0},
		{"id": "soup", "name": "Суп", "need": {}, "result": "food", "hunger": 55.0},
		{"id": "pasta", "name": "Паста", "need": {}, "result": "food", "hunger": 70.0}
	]

func _on_interacted(player: Node3D) -> void:
	var inv := player.get_node_or_null("Inventory") as Inventory
	if inv == null:
		return
	var r: Dictionary = recipes[randi() % recipes.size()]
	var fd := FoodData.new()
	fd.display_name = String(r.name)
	fd.use_effect = {"hunger": float(r.hunger), "health": 5.0}
	inv.add_item(fd, 1)
	food_cooked.emit(fd)
