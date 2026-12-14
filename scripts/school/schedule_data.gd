extends Resource
class_name ScheduleData

## Расписание уроков. День недели 0-6, слот 0-7.
## lesson_id: "math", "rus", "lit", "hist", "phys", "chem", "bio", "geo", "eng", "pe", "art", "info", "free"

@export var grid: Dictionary = {}

func _init() -> void:
	var week := {
		0: ["math", "rus", "lit", "hist", "phys", "pe", "free", "free"],
		1: ["rus", "math", "eng", "geo", "bio", "art", "free", "free"],
		2: ["math", "phys", "chem", "info", "lit", "hist", "pe", "free"],
		3: ["geo", "eng", "rus", "math", "bio", "art", "free", "free"],
		4: ["hist", "math", "lit", "phys", "pe", "info", "free", "free"],
		5: [],
		6: []
	}
	grid = week

func get_lesson(day: int, slot: int) -> String:
	if not grid.has(day):
		return "free"
	var arr: Array = grid[day]
	if slot < 0 or slot >= arr.size():
		return "free"
	return String(arr[slot])
