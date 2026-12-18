extends Node
class_name InjuryReporter

## Слушает тяжёлые ранения игрока/NPC и вызывает скорую.

@export var heavy_threshold: float = 25.0
@export var cooldown: float = 30.0

var _cooldown_timer: float = 0.0
var _dispatch: EmergencyDispatch

func _ready() -> void:
	Game.stat_changed.connect(_on_stat_changed)
	_dispatch = get_tree().root.find_child("EmergencyDispatch", true, false) as EmergencyDispatch

func _process(delta: float) -> void:
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

func _on_stat_changed(stat: String, value: float) -> void:
	if stat != "health":
		return
	if value > heavy_threshold:
		return
	if _cooldown_timer > 0.0:
		return
	_cooldown_timer = cooldown
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if _dispatch == null:
		_dispatch = get_tree().root.find_child("EmergencyDispatch", true, false) as EmergencyDispatch
	if _dispatch:
		_dispatch.report_injury(player.global_position, player)
