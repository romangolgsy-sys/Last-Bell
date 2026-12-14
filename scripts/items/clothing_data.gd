extends ItemData
class_name ClothingData

## Одежда. Экипировка меняет цвет капсулы игрока.
## color_override — новый цвет тела. slot_name — слот экипировки (body/head).

@export var slot_name: String = "body"

func _init() -> void:
	kind = Kind.CLOTHING
	can_use = true
	stackable = false
	max_stack = 1
	weight = 0.4
	display_name = "Одежда"
	mesh_size = Vector3(0.3, 0.5, 0.2)
	mesh_color = Color(0.35, 0.45, 0.65)
	use_effect = {"equip": "clothing"}
