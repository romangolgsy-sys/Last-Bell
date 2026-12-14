extends Interactable
class_name Bed

## Кровать. E — сон: время прыгает вперёд, HP/голод частично восстанавливаются, сохранение.

signal slept(hours: float)

@export var skip_hours: float = 8.0
@export var save_on_sleep: bool = true
@export var heal_per_hour: float = 4.0
@export var hunger_cost_per_hour: float = 2.0

func _ready() -> void:
	prompt = "Спать"
	interacted.connect(_on_interacted)

func _on_interacted(_player: Node3D) -> void:
	var current_h := TimeManager.get_hour()
	var target := current_h + int(skip_hours)
	TimeManager.set_time(target % 24, TimeManager.get_minute())
	TimeManager.advance_days(int(target / 24))
	Game.add_stat("health", heal_per_hour * skip_hours)
	Game.add_stat("hunger", -hunger_cost_per_hour * skip_hours)
	if save_on_sleep:
		SaveManager.save_game(0)
	slept.emit(skip_hours)
