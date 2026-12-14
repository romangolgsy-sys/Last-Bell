extends ItemWorld
class_name TestWeaponPickup

## Тестовый пистолет-пикап. Вешается на сцену-куб в мире.
## Создаёт WeaponData в _ready и кладёт в Area3D-подбор.

func _ready() -> void:
	if item_data == null:
		var w := WeaponData.new()
		item_data = w
		amount = 1
	super._ready()
