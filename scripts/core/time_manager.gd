extends Node
## Время суток, сезоны, погода, игровые события. 1 день = 30 мин реального.

signal minute_passed(hour: int, minute: int)
signal hour_changed(hour: int)
signal day_changed(day: int)
signal season_changed(season: String)
signal weather_changed(weather: String)

const DAYS_PER_SEASON := 28
const SEASONS := ["summer", "autumn", "winter", "spring"]
const WEATHERS := ["clear", "cloudy", "rain", "snow", "fog"]

var time_of_day: float = 8.0 * 3600.0
var day_counter: int = 0
var current_weather: String = "clear"
var _accum: float = 0.0
var _last_minute: int = -1
var _last_hour: int = -1
var _last_season: String = "summer"
var _weather_timer: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_season = get_season()

func _process(delta: float) -> void:
	var game_seconds_per_real_second := 86400.0 / Game.DAY_REAL_SECONDS
	_accum += delta * game_seconds_per_real_second
	while _accum >= 60.0:
		_accum -= 60.0
		_advance_minute()
	var h := get_hour()
	var m := get_minute()
	if h != _last_hour:
		_last_hour = h
		hour_changed.emit(h)
	if m != _last_minute:
		_last_minute = m
		minute_passed.emit(h, m)
	_tick_weather(delta)

func _advance_minute() -> void:
	time_of_day += 60.0
	if time_of_day >= 86400.0:
		time_of_day -= 86400.0
		day_counter += 1
		Game.age_days += 1
		day_changed.emit(day_counter)
	var s := get_season()
	if s != _last_season:
		_last_season = s
		season_changed.emit(s)

func _tick_weather(delta: float) -> void:
	_weather_timer -= delta
	if _weather_timer <= 0.0:
		_weather_timer = randf_range(180.0, 600.0)
		_roll_weather()

func _roll_weather() -> void:
	var season := get_season()
	var pool: Array = []
	match season:
		"summer":
			pool = ["clear", "clear", "cloudy", "rain"]
		"autumn":
			pool = ["clear", "cloudy", "rain", "fog"]
		"winter":
			pool = ["clear", "cloudy", "snow", "snow", "fog"]
		"spring":
			pool = ["clear", "cloudy", "rain", "fog"]
	var chosen: String = pool[randi() % pool.size()]
	if chosen != current_weather:
		current_weather = chosen
		weather_changed.emit(chosen)

func get_hour() -> int:
	return int(time_of_day / 3600.0)

func get_minute() -> int:
	return int(fmod(time_of_day, 3600.0) / 60.0)

func get_season() -> String:
	return SEASONS[(day_counter / DAYS_PER_SEASON) % SEASONS.size()]

func get_season_ru(s: String = "") -> String:
	if s == "":
		s = get_season()
	match s:
		"summer": return "лето"
		"autumn": return "осень"
		"winter": return "зима"
		"spring": return "весна"
	return s

func get_weather_ru(w: String = "") -> String:
	if w == "":
		w = current_weather
	match w:
		"clear": return "ясно"
		"cloudy": return "облачно"
		"rain": return "дождь"
		"snow": return "снег"
		"fog": return "туман"
	return w

func is_night() -> bool:
	var h := get_hour()
	return h >= 20 or h < 6

func is_day() -> bool:
	return not is_night()

func is_evening() -> bool:
	var h := get_hour()
	return h >= 18 and h < 20

func set_time(hour: int, minute: int = 0) -> void:
	time_of_day = float(hour) * 3600.0 + float(minute) * 60.0

func advance_days(d: int) -> void:
	for i in d:
		day_counter += 1
		Game.age_days += 1
	day_changed.emit(day_counter)

func time_string() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]

func full_date_string() -> String:
	var seasons_ru := get_season_ru()
	var weather_ru := get_weather_ru()
	var time_s := time_string()
	return "%s · день %d · %s · %s" % [time_s, day_counter + 1, seasons_ru, weather_ru]
