extends ItemData
class_name FoodData

## Еда. Восстанавливает голод и немного HP.
## use_effect: {"hunger": +40, "health": +5}

func _init() -> void:
	kind = Kind.FOOD
	can_use = true
	stackable = true
	max_stack = 5
	weight = 0.3
	display_name = "Еда"
	mesh_size = Vector3(0.16, 0.1, 0.16)
	mesh_color = Color(0.72, 0.55, 0.32)
	use_effect = {"hunger": 40.0, "health": 5.0}
