extends Control
class_name HudVitals

## HUD виталов: голод, здоровье, стамина. Три полосы в левом нижнем углу.
## Слушает Game.stat_changed и PlayerController.stamina_changed.

@export var hunger_bar_path: NodePath = ^"HungerBar"
@export var health_bar_path: NodePath = ^"HealthBar"
@export var stamina_bar_path: NodePath = ^"StaminaBar"
@export var hunger_label_path: NodePath = ^"HungerLabel"
@export var health_label_path: NodePath = ^"HealthLabel"
@export var stamina_label_path: NodePath = ^"StaminaLabel"

var _hunger_bar: ProgressBar
var _health_bar: ProgressBar
var _stamina_bar: ProgressBar
var _hunger_label: Label
var _health_label: Label
var _stamina_label: Label
var _player: Node = null

func _ready() -> void:
	_hunger_bar = get_node_or_null(hunger_bar_path) as ProgressBar
	_health_bar = get_node_or_null(health_bar_path) as ProgressBar
	_stamina_bar = get_node_or_null(stamina_bar_path) as ProgressBar
	_hunger_label = get_node_or_null(hunger_label_path) as Label
	_health_label = get_node_or_null(health_label_path) as Label
	_stamina_label = get_node_or_null(stamina_label_path) as Label
	Game.stat_changed.connect(_on_stat_changed)
	call_deferred("_bind_player")

func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player and _player.has_signal("stamina_changed"):
		_player.stamina_changed.connect(_on_stamina_changed)
	_refresh()

func _on_stat_changed(stat: String, value: float) -> void:
	match stat:
		"hunger":
			if _hunger_bar:
				_hunger_bar.value = value
			if _hunger_label:
				_hunger_label.text = "Голод %d" % int(value)
		"health":
			if _health_bar:
				_health_bar.value = value
			if _health_label:
				_health_label.text = "HP %d" % int(value)

func _on_stamina_changed(value: float) -> void:
	if _stamina_bar:
		_stamina_bar.value = value
	if _stamina_label:
		_stamina_label.text = "Стамина %d" % int(value)

func _refresh() -> void:
	if _hunger_bar:
		_hunger_bar.value = Game.hunger
	if _health_bar:
		_health_bar.value = Game.health
	if _stamina_bar:
		_stamina_bar.value = 100.0
	if _hunger_label:
		_hunger_label.text = "Голод %d" % int(Game.hunger)
	if _health_label:
		_health_label.text = "HP %d" % int(Game.health)
	if _stamina_label:
		_stamina_label.text = "Стамина 100"
