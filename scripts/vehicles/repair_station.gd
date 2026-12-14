extends Interactable
class_name RepairStation

@export var repair_amount: float = 60.0
@export var cost: int = 80

func _ready() -> void:
	prompt = "Починить ($%d)" % cost
	requires_money = cost
	hold_seconds = 2.0
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	var v := _find_nearest_vehicle(player)
	if v:
		Game.add_money(-cost)
		v.repair(repair_amount)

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
