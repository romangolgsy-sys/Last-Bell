extends Node
## Глобальное состояние. Держит всё, что переживает смену сцен.

signal money_changed(amount: int)
signal wanted_changed(level: int)
signal stat_changed(stat: String, value: float)

const START_MONEY := 500
const MIN_AGE := 10
const MAX_AGE := 18
const AGE_FREEZE_AFTER := 30
const DAY_REAL_SECONDS := 1800.0  # 30 минут реального времени на игровой день

var money: int = START_MONEY
var wanted_level: int = 0
var age_days: int = 0
var hunger: float = 100.0    # 0..100
var health: float = 100.0    # 0..100
var is_paralyzed: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func add_money(delta: int) -> void:
	money = max(0, money + delta)
	money_changed.emit(money)

func set_wanted(level: int) -> void:
	wanted_level = clampi(level, 0, 6)
	wanted_changed.emit(wanted_level)

func set_stat(stat: String, value: float) -> void:
	value = clampf(value, 0.0, 100.0)
	match stat:
		"hunger": hunger = value
		"health": health = value
	stat_changed.emit(stat, value)

func get_age() -> int:
	return clampi(MIN_AGE + age_days / 365, MIN_AGE, AGE_FREEZE_AFTER)

func current_year() -> int:
	return 2025 + age_days / 365
