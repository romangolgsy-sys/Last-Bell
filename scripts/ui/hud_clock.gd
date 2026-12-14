extends Label

## Часы в углу. Формат ЧЧ:ММ, день и сезон под ними.

@export var show_day: bool = true

func _ready() -> void:
	TimeManager.minute_passed.connect(_on_minute)
	TimeManager.day_changed.connect(_on_day)
	_refresh()

func _on_minute(_h: int, _m: int) -> void:
	_refresh()

func _on_day(_d: int) -> void:
	_refresh()

func _refresh() -> void:
	var h := TimeManager.get_hour()
	var m := TimeManager.get_minute()
	var season_ru := _season_to_ru(TimeManager.get_season())
	if show_day:
		text = "%02d:%02d  ·  день %d  ·  %s" % [h, m, TimeManager.day_counter + 1, season_ru]
	else:
		text = "%02d:%02d" % [h, m]

func _season_to_ru(s: String) -> String:
	match s:
		"summer": return "лето"
		"autumn": return "осень"
		"winter": return "зима"
		"spring": return "весна"
	return s
