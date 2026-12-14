extends Interactable
class_name VehicleSeat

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
