extends Node
## Глобальное состояние. Всё, что переживает смену сцен.

signal money_changed(amount: int, delta: int)
signal wanted_changed(level: int)
signal stat_changed(stat: String, value: float)
signal age_changed(years: int)
signal reputation_changed(faction: String, value: int)
signal killed_player(cause: String)

const START_MONEY := 500
const MIN_AGE := 10
const MAX_AGE := 18
const AGE_FREEZE_AFTER := 30
const DAY_REAL_SECONDS := 1800.0
const MAX_WANTED := 6
const WANTED_DECAY_PER_MIN := 0.02

var money: int = START_MONEY
var wanted_level: int = 0
var age_days: int = 0
var hunger: float = 100.0
var health: float = 100.0
var stamina: float = 100.0
var is_paralyzed: bool = false
var wanted_decay_acc: float = 0.0
var reputation: Dictionary = {
	"police": 0,
	"gangs": 0,
	"civilians": 0,
	"school": 0
}
var unlocked_districts: Array = ["downtown", "spalnya"]
var game_clock: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	game_clock += delta
	_tick_wanted_decay(delta)
	_tick_vitals(delta)

func _tick_wanted_decay(delta: float) -> void:
	if wanted_level <= 0:
		wanted_decay_acc = 0.0
		return
	wanted_decay_acc += delta
	var interval := 60.0 * (1.0 + float(wanted_level) * 0.5)
	if wanted_decay_acc >= interval:
		wanted_decay_acc -= interval
		set_wanted(wanted_level - 1)

func _tick_vitals(delta: float) -> void:
	var hunger_rate := 100.0 / 900.0  # 15 мин реального до нуля
	if hunger > 0.0:
		hunger = maxf(0.0, hunger - hunger_rate * delta)
		if hunger <= 0.0:
			apply_damage(2.0, "голод")
	elif health > 0.0:
		apply_damage(1.0, "голод")

func add_money(delta: int) -> void:
	money = max(0, money + delta)
	money_changed.emit(money, delta)

func set_wanted(level: int) -> void:
	var clamped := clampi(level, 0, MAX_WANTED)
	if clamped == wanted_level:
		return
	wanted_level = clamped
	wanted_decay_acc = 0.0
	wanted_changed.emit(wanted_level)

func add_wanted(delta: int) -> void:
	set_wanted(wanted_level + delta)

func set_stat(stat: String, value: float) -> void:
	value = clampf(value, 0.0, 100.0)
	match stat:
		"hunger": hunger = value
		"health": health = value
		"stamina": stamina = value
	stat_changed.emit(stat, value)

func add_stat(stat: String, delta: float) -> void:
	match stat:
		"hunger": set_stat("hunger", hunger + delta)
		"health": set_stat("health", health + delta)
		"stamina": set_stat("stamina", stamina + delta)

func apply_damage(amount: float, cause: String = "unknown") -> void:
	if is_paralyzed:
		return
	set_stat("health", health - amount)
	if health <= 0.0:
		kill_player(cause)

func kill_player(cause: String) -> void:
	if is_paralyzed:
		return
	is_paralyzed = true
	killed_player.emit(cause)

func revive_in_hospital() -> void:
	is_paralyzed = false
	set_stat("health", 50.0)
	set_stat("hunger", 60.0)
	add_money(-150)
	set_wanted(max(0, wanted_level - 1))

func get_age() -> int:
	var years := MIN_AGE + age_days / 365
	if years > AGE_FREEZE_AFTER:
		return AGE_FREEZE_AFTER
	return years

func current_year() -> int:
	return 2025 + age_days / 365

func add_reputation(faction: String, delta: int) -> void:
	reputation[faction] = int(reputation.get(faction, 0)) + delta
	reputation_changed.emit(faction, reputation[faction])

func unlock_district(name: String) -> void:
	if not unlocked_districts.has(name):
		unlocked_districts.append(name)

func reset_for_new_game() -> void:
	money = START_MONEY
	wanted_level = 0
	age_days = 0
	hunger = 100.0
	health = 100.0
	stamina = 100.0
	is_paralyzed = false
	wanted_decay_acc = 0.0
	reputation = {"police": 0, "gangs": 0, "civilians": 0, "school": 0}
	unlocked_districts = ["downtown", "spalnya"]
	game_clock = 0.0
