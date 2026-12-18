extends Interactable
class_name RaceStartPoint

## Точка старта гонки. E — начать заезд по району.

@export var route_id: String = "downtown_loop"

var _rm: RaceManager

func _ready() -> void:
	prompt = "Начать гонку"
	interacted.connect(_on_interacted)
	_rm = get_tree().root.find_child("RaceManager", true, false) as RaceManager

func _on_interacted(_player: Node3D) -> void:
	if _rm == null:
		_rm = get_tree().root.find_child("RaceManager", true, false) as RaceManager
	if _rm:
		_rm.start_race(route_id)
