extends Resource
class_name ItemData

enum Kind { MISC, WEAPON, FOOD, TOOL, KEY, CLOTHING, MEDKIT }

@export var id: String = "item"
@export var display_name: String = "Предмет"
@export var kind: Kind = Kind.MISC
@export var stackable: bool = false
@export var max_stack: int = 1
@export var weight: float = 0.5
@export var hold_offset: Vector3 = Vector3(0.35, -0.25, -0.55)
@export var hold_rotation_deg: Vector3 = Vector3.ZERO
@export var mesh_size: Vector3 = Vector3(0.2, 0.2, 0.2)
@export var mesh_color: Color = Color(0.6, 0.55, 0.4)
@export var can_use: bool = false
@export var use_effect: Dictionary = {}
@export var color_override: Color = Color(0, 0, 0, 0)

func _init() -> void:
	pass
