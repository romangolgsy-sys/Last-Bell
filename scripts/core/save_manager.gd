extends Node
class_name SaveManager

## Сохранение и загрузка прогресса в JSON. Автозагрузка.
## Слоты: 1 (автосейв) + 3 ручных.

const SAVE_DIR := "user://saves/"
const SAVE_VERSION := 1
const SLOT_COUNT := 4

signal saved(slot: int)
signal loaded(slot: int)
signal slot_changed(slot: int)

var active_slot: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_dir()

func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(SAVE_DIR)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))

func _slot_path(slot: int) -> String:
	return SAVE_DIR + "slot_%d.json" % slot

func save_game(slot: int = -1) -> bool:
	if slot < 0:
		slot = active_slot
	var data := _gather()
	var f := FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: не открыть файл")
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	active_slot = slot
	saved.emit(slot)
	return true

func load_game(slot: int = -1) -> bool:
	if slot < 0:
		slot = active_slot
	var p := _slot_path(slot)
	if not FileAccess.file_exists(p):
		return false
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_apply(parsed)
	active_slot = slot
	loaded.emit(slot)
	return true

func delete_save(slot: int) -> void:
	var p := _slot_path(slot)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	slot_changed.emit(slot)

func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(_slot_path(slot))

func list_slots() -> Array:
	var result: Array = []
	for i in SLOT_COUNT:
		var exists := has_save(i)
		var summary := ""
		if exists:
			var f := FileAccess.open(_slot_path(i), FileAccess.READ)
			if f:
				var parsed = JSON.parse_string(f.get_as_text())
				f.close()
				if typeof(parsed) == TYPE_DICTIONARY:
					summary = "Ур. %d · $%d · день %d" % [
						int(parsed.get("age_days", 0)) / 365 + 10,
						int(parsed.get("money", 0)),
						int(parsed.get("day_counter", 0))
					]
		result.append({"slot": i, "exists": exists, "summary": summary})
	return result

func _gather() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"money": Game.money,
		"wanted_level": Game.wanted_level,
		"age_days": Game.age_days,
		"hunger": Game.hunger,
		"health": Game.health,
		"stamina": Game.stamina,
		"reputation": Game.reputation,
		"unlocked_districts": Game.unlocked_districts,
		"time_of_day": TimeManager.time_of_day,
		"day_counter": TimeManager.day_counter,
		"weather": TimeManager.current_weather
	}

func _apply(d: Dictionary) -> void:
	Game.money = int(d.get("money", Game.START_MONEY))
	Game.set_wanted(int(d.get("wanted_level", 0)))
	Game.age_days = int(d.get("age_days", 0))
	Game.set_stat("hunger", float(d.get("hunger", 100.0)))
	Game.set_stat("health", float(d.get("health", 100.0)))
	Game.set_stat("stamina", float(d.get("stamina", 100.0)))
	var rep = d.get("reputation", {})
	if typeof(rep) == TYPE_DICTIONARY:
		Game.reputation = rep
	var dist = d.get("unlocked_districts", [])
	if typeof(dist) == TYPE_ARRAY:
		Game.unlocked_districts = dist
	TimeManager.time_of_day = float(d.get("time_of_day", 8.0 * 3600.0))
	TimeManager.day_counter = int(d.get("day_counter", 0))
	TimeManager.current_weather = String(d.get("weather", "clear"))
