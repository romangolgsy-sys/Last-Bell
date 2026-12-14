extends Resource
class_name SocialData

## Семья, друзья, отношения. Встречи добавляют/убавляют очки.

@export var relations: Dictionary = {}

func _init() -> void:
	relations = {
		"mom": 60.0,
		"dad": 55.0,
		"friend1": 50.0,
		"friend2": 45.0,
		"sister": 70.0,
		"grandma": 65.0
	}
