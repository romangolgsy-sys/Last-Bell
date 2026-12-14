extends Node
class_name FogController

## Управляет туманом поверх DayNightCycle: плотность по времени суток.
## Утро — густой, день — лёгкий, ночь — средний. Погода добавляет свой вклад.

@export var base_density: float = 0.002
@export var morning_boost: float = 2.5
@export var night_boost: float = 1.6
@export var weather_fog_density: float = 0.018

var _env: Environment

func _ready() -> void:
	var we := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
	TimeManager.weather_changed.connect(_on_weather)
	TimeManager.hour_changed.connect(_on_hour)

func _on_weather(_w: String) -> void:
	_apply()

func _on_hour(_h: int) -> void:
	_apply()

func _process(_delta: float) -> void:
	_apply()

func _apply() -> void:
	if _env == null:
		return
	var d := base_density
	var h := TimeManager.get_hour()
	if h >= 5 and h < 9:
		d *= morning_boost
	elif h >= 20 or h < 5:
		d *= night_boost
	var w := TimeManager.current_weather
	if w == "fog":
		d = weather_fog_density
	elif w == "rain":
		d = maxf(d, 0.006)
	elif w == "snow":
		d = maxf(d, 0.01)
	_env.fog_density = d
