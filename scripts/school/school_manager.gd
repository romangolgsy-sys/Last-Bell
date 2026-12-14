extends Node
class_name SchoolManager

## Школа. Расписание, уроки, тесты, оценки, прогулы.
## Урок идёт 3 игровых минуты. Тест в конце — вопрос + 3 ответа.
## Прогул — если не пришёл в школу в учебное время.

signal lesson_started(lesson_id: String)
signal lesson_ended(grade: int)
signal test_question(question: String, answers: Array, correct_index: int)
signal grade_added(subject: String, grade: int)
signal skipped_lesson(subject: String)

const LESSON_DURATION_GAME_SEC := 180.0
const SCHOOL_START_HOUR := 8
const SCHOOL_END_HOUR := 14
const LESSONS_PER_DAY := 6
const GRADE_MIN := 1
const GRADE_MAX := 5

var schedule: ScheduleData
var in_school: bool = false
var current_lesson_id: String = ""
var current_lesson_slot: int = 0
var current_lesson_day: int = 0
var lesson_timer: float = 0.0
var grades: Dictionary = {}
var _test_active: bool = false
var _test_question: String = ""
var _test_answers: Array = []
var _test_correct: int = 0
var _last_attendance_day: int = -1
var _attended_today: bool = false

func _ready() -> void:
	schedule = ScheduleData.new()
	TimeManager.minute_passed.connect(_on_minute)

func _on_minute(_h: int, _m: int) -> void:
	var h := TimeManager.get_hour()
	var day := TimeManager.day_counter
	if h >= SCHOOL_START_HOUR and h < SCHOOL_END_HOUR and day != _last_attendance_day:
		_last_attendance_day = day
		_attended_today = false
	if h < SCHOOL_START_HOUR and day != _last_attendance_day:
		_last_attendance_day = day
		_attended_today = false

func enter_school() -> void:
	in_school = true
	var day := TimeManager.day_counter
	var h := TimeManager.get_hour()
	_attended_today = true
	if h < SCHOOL_START_HOUR:
		return
	var slot := _slot_for_hour(h)
	if slot >= 0 and slot < LESSONS_PER_DAY:
		_start_lesson(day, slot)

func leave_school() -> void:
	in_school = false
	if lesson_timer > 0.0:
		lesson_timer = 0.0
		current_lesson_id = ""

func _slot_for_hour(h: int) -> int:
	var minutes_since_start := (h - SCHOOL_START_HOUR) * 60 + TimeManager.get_minute()
	return minutes_since_start / 45

func _start_lesson(day: int, slot: int) -> void:
	var lid := schedule.get_lesson(day % 7, slot)
	if lid == "free" or lid == "":
		return
	current_lesson_id = lid
	current_lesson_slot = slot
	current_lesson_day = day
	lesson_timer = LESSON_DURATION_GAME_SEC
	lesson_started.emit(lid)

func _process(delta: float) -> void:
	if lesson_timer > 0.0:
		var game_sec_per_real := 86400.0 / Game.DAY_REAL_SECONDS
		lesson_timer -= delta * game_sec_per_real
		if lesson_timer <= 0.0:
			_finish_lesson()

func _finish_lesson() -> void:
	if current_lesson_id == "":
		return
	var lid := current_lesson_id
	current_lesson_id = ""
	lesson_timer = 0.0
	_start_test(lid)

func _start_test(lesson_id: String) -> void:
	_test_active = true
	var q := _pick_question(lesson_id)
	_test_question = q.question
	_test_answers = q.answers
	_test_correct = q.correct
	test_question.emit(_test_question, _test_answers, _test_correct)

func answer_test(index: int) -> void:
	if not _test_active:
		return
	_test_active = false
	var grade := GRADE_MAX if index == _test_correct else GRADE_MIN
	_add_grade(current_lesson_id, grade)
	lesson_ended.emit(grade)

func skip_test() -> void:
	if not _test_active:
		return
	_test_active = false
	_add_grade(current_lesson_id, GRADE_MIN)
	lesson_ended.emit(GRADE_MIN)

func _add_grade(subject: String, grade: int) -> void:
	if not grades.has(subject):
		grades[subject] = []
	grades[subject].append(grade)
	grade_added.emit(subject, grade)

func skip_school_day() -> void:
	if _attended_today:
		return
	var day := TimeManager.day_counter
	var lessons := schedule.grid.get(day % 7, [])
	for lid in lessons:
		if lid != "free" and lid != "":
			_add_grade(lid, GRADE_MIN)
			skipped_lesson.emit(lid)

func get_average_grade(subject: String) -> float:
	if not grades.has(subject):
		return 0.0
	var arr: Array = grades[subject]
	if arr.is_empty():
		return 0.0
	var sum := 0
	for g in arr:
		sum += int(g)
	return float(sum) / float(arr.size())

func _pick_question(lesson_id: String) -> Dictionary:
	var pool := [
		{"question": "Сколько будет 2 + 2?", "answers": ["3", "4", "5"], "correct": 1},
		{"question": "Столица России?", "answers": ["Москва", "Питер", "Казань"], "correct": 0},
		{"question": "Сколько планет в Солнечной системе?", "answers": ["7", "8", "9"], "correct": 1},
		{"question": "Кто написал «Война и мир»?", "answers": ["Толстой", "Пушкин", "Достоевский"], "correct": 0},
		{"question": "H2O — это?", "answers": ["Соль", "Вода", "Кислота"], "correct": 1}
	]
	return pool[randi() % pool.size()]
