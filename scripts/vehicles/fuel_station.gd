extends Interactable
class_name FuelStation

@export var refuel_amount: float = 45.0

func _ready() -> void:
	prompt = "Заправить"
	hold_seconds = 3.0
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	var v := _find_nearest_vehicle(player)
	if v:
		v.refuel(refuel_amount)

func _find_nearest_vehicle(player: Node3D) -> Vehicle:
	var vehicles := get_tree().get_nodes_in_group("vehicle")
	var best: Vehicle = null
	var best_d := 9999.0
	for v in vehicles:
		if v is Vehicle:
			var d := player.global_position.distance_to((v as Vehicle).global_position)
			if d < best_d:
				best_d = d
				best = v
	return best
