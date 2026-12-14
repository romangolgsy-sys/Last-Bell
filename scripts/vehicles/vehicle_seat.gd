extends Interactable
class_name VehicleSeat

## Зона посадки в машину. E — сесть, повторно E (из машины) — выйти.

@export var vehicle: Vehicle

func _ready() -> void:
	prompt = "Сесть в машину"
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	if vehicle == null:
		return
	if vehicle.driver != null:
		return
	vehicle.enter(player)
