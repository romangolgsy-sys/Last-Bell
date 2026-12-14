extends Area3D
class_name Interactable

## Зона взаимодействия. Игрок смотрит на неё — HUD показывает prompt.
## E — сигнал interacted, объект сам решает что делать.

signal interacted(player: Node3D)

@export var prompt: String = "Взаимодействовать"
@export var enabled: bool = true
@export var one_shot: bool = false
@export var hold_seconds: float = 0.0  # 0 = мгновенно, >0 = удержание E

var _used: bool = false

func can_interact() -> bool:
	if not enabled:
		return false
	if one_shot and _used:
		return false
	return true

func interact(player: Node3D) -> void:
	if not can_interact():
		return
	_used = true
	interacted.emit(player)
