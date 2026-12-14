extends Node
## Игровое время суток. 1 игровой день = DAY_REAL_SECONDS реального времени.

signal minute_passed(hour: int, minute: int)
signal day_changed(day: int)
signal hour_changed(hour: int)

const DAYS_PER_YEAR := 365
const DAYS_PER_SEASON := 28
const SEASONS := ["summer", "autumn", "winter", "spring"]

var time_of_day: float = 8.0 * 3600.0   # секунды с полуночи
var day_counter: int = 0
var _accum: float = 0.0

func _process(delta: float) -> void:
	var game_seconds_per_real_second := 86400.0 / Game.DAY_REAL_SECONDS
	_accum += delta * game_seconds_per_real_second
	var prev_hour := get_hour()
	while _accum >= 60.0:
		_accum -= 60.0
		_advance_minute()
	if get_hour() != prev_hour:
		hour_changed.emit(get_hour())
	minute_passed.emit(get_hour(), get_minute())

func _advance_minute() -> void:
	time_of_day += 60.0
	if time_of_day >= 86400.0:
		time_of_day -= 86400.0
		day_counter += 1
		Game.age_days += 1
		day_changed.emit(day_counter)

func get_hour() -> int:
	return int(time_of_day / 3600.0)

func get_minute() -> int:
	return int(fmod(time_of_day, 3600.0) / 60.0)

func get_season() -> String:
	return SEASONS[(day_counter / DAYS_PER_SEASON) % SEASONS.size()]

func is_night() -> bool:
	var h := get_hour()
	return h >= 20 or h < 6

func set_time(hour: int, minute: int = 0) -> void:
	time_of_day = float(hour) * 3600.0 + float(minute) * 60.0
