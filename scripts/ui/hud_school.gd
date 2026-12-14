extends Control
class_name HudSchool

## HUD школы и работы. Показывает урок/смену, таймер, оценку.
## Диалог теста с 3 кнопками-ответами.

@export var status_label_path: NodePath = ^"StatusLabel"
@export var timer_label_path: NodePath = ^"TimerLabel"
@export var progress_bar_path: NodePath = ^"ProgressBar"
@export var test_panel_path: NodePath = ^"TestPanel"
@export var question_label_path: NodePath = ^"TestPanel/Question"
@export var answer_a_path: NodePath = ^"TestPanel/A"
@export var answer_b_path: NodePath = ^"TestPanel/B"
@export var answer_c_path: NodePath = ^"TestPanel/C"

var _status: Label
var _timer: Label
var _bar: ProgressBar
var _test_panel: Control
var _question: Label
var _ans_a: Button
var _ans_b: Button
var _ans_c: Button
var _school: SchoolManager
var _jobs: JobManager

func _ready() -> void:
	_status = get_node_or_null(status_label_path) as Label
	_timer = get_node_or_null(timer_label_path) as Label
	_bar = get_node_or_null(progress_bar_path) as ProgressBar
	_test_panel = get_node_or_null(test_panel_path) as Control
	_question = get_node_or_null(question_label_path) as Label
	_ans_a = get_node_or_null(answer_a_path) as Button
	_ans_b = get_node_or_null(answer_b_path) as Button
	_ans_c = get_node_or_null(answer_c_path) as Button
	if _test_panel:
		_test_panel.visible = false
	if _status:
		_status.visible = false
	if _timer:
		_timer.visible = false
	if _bar:
		_bar.visible = false
	if _ans_a:
		_ans_a.pressed.connect(_on_answer.bind(0))
	if _ans_b:
		_ans_b.pressed.connect(_on_answer.bind(1))
	if _ans_c:
		_ans_c.pressed.connect(_on_answer.bind(2))

func bind_school(sm: SchoolManager) -> void:
	_school = sm
	if _school:
		_school.lesson_started.connect(_on_lesson_started)
		_school.test_question.connect(_on_test_question)
		_school.lesson_ended.connect(_on_lesson_ended)

func bind_jobs(jm: JobManager) -> void:
	_jobs = jm
	if _jobs:
		_jobs.shift_started.connect(_on_shift_started)
		_jobs.shift_ended.connect(_on_shift_ended)
		_jobs.shift_cancelled.connect(_on_shift_cancelled)

func _on_lesson_started(lesson_id: String) -> void:
	if _status:
		_status.text = "Урок: " + _lesson_name(lesson_id)
		_status.visible = true
	if _timer:
		_timer.visible = true
	if _bar:
		_bar.visible = true
		_bar.value = 0.0

func _on_test_question(question: String, answers: Array, _correct: int) -> void:
	if _test_panel:
		_test_panel.visible = true
	if _question:
		_question.text = question
	if _ans_a and answers.size() > 0:
		_ans_a.text = String(answers[0])
	if _ans_b and answers.size() > 1:
		_ans_b.text = String(answers[1])
	if _ans_c and answers.size() > 2:
		_ans_c.text = String(answers[2])
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_answer(index: int) -> void:
	if _school:
		_school.answer_test(index)
	if _test_panel:
		_test_panel.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_lesson_ended(grade: int) -> void:
	if _status:
		_status.text = "Оценка: %d" % grade
	var t := create_tween()
	t.tween_interval(2.0)
	t.tween_callback(func(): _status.visible = false; _timer.visible = false; _bar.visible = false)

func _on_shift_started(job_id: String) -> void:
	var job: JobData = _jobs.find_job(job_id) if _jobs else null
	if _status:
		_status.text = "Смена: " + (job.display_name if job else job_id)
		_status.visible = true
	if _timer:
		_timer.visible = true
	if _bar:
		_bar.visible = true
		_bar.value = 0.0

func _on_shift_ended(_job_id: String, pay: int) -> void:
	if _status:
		_status.text = "Оплата: $%d" % pay
	var t := create_tween()
	t.tween_interval(2.0)
	t.tween_callback(func(): _status.visible = false; _timer.visible = false; _bar.visible = false)

func _on_shift_cancelled(_job_id: String) -> void:
	if _status:
		_status.visible = false
	if _timer:
		_timer.visible = false
	if _bar:
		_bar.visible = false

func _lesson_name(id: String) -> String:
	match id:
		"math": return "Математика"
		"rus": return "Русский"
		"lit": return "Литература"
		"hist": return "История"
		"phys": return "Физика"
		"chem": return "Химия"
		"bio": return "Биология"
		"geo": return "География"
		"eng": return "Английский"
		"pe": return "Физкультура"
		"art": return "ИЗО"
		"info": return "Информатика"
	return id

func _process(_delta: float) -> void:
	if _school and _school.lesson_timer > 0.0:
		if _timer:
			_timer.text = "%.0f сек" % _school.lesson_timer
		if _bar:
			var total := SchoolManager.LESSON_DURATION_GAME_SEC
			_bar.value = clampf(1.0 - (_school.lesson_timer / total), 0.0, 1.0) * 100.0
	elif _jobs and _jobs.shift_active:
		if _bar:
			_bar.value = _jobs.get_shift_progress() * 100.0
		if _timer:
			var left := _jobs.shift_timer
			_timer.text = "%d:%02d" % [int(left / 60.0), int(fmod(left, 60.0))]
	else:
		if _timer and _timer.visible:
			_timer.visible = false
		if _bar and _bar.visible:
			_bar.visible = false
