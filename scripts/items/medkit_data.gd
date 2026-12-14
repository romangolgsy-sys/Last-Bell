extends ItemData
class_name MedkitData

## Аптечка. Восстанавливает HP.

func _init() -> void:
	kind = Kind.MEDKIT
	can_use = true
	stackable = true
	max_stack = 3
	weight = 0.6
	display_name = "Аптечка"
	mesh_size = Vector3(0.22, 0.12, 0.18)
	mesh_color = Color(0.85, 0.25, 0.25)
	use_effect = {"health": 40.0}
