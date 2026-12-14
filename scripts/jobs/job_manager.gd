extends Node
class_name JobManager

## Работы. Игрок приходит на рабочую зону (E) — берёт смену.
## Смена идёт task_time_min минут, потом платят. Можно уйти раньше — платят пропорционально.

signal shift_started(job_id: String)
signal shift_ended(job_id: String, pay: int)
signal shift_cancelled(job_id: String)

const SHIFT_GAME_MINUTES := 3.0

var jobs: Array = []
var current_job: JobData = null
var shift_timer: float = 0.0
var shift_active: bool = false
var _shift_total: float = 0.0
var _jobs_by_zone: Dictionary = {}

func _ready() -> void:
	jobs = JobPresets.build_all()

func register_workplace(job_id: String, node: Node3D) -> void:
	if not _jobs_by_zone.has(job_id):
		_jobs_by_zone[job_id] = []
	_jobs_by_zone[job_id].append(node)
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Начать смену"
	zone.interacted.connect(_on_zone_interact.bind(job_id))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var job := find_job(job_id)
	shape.size = Vector3(2.5, 2.0, 2.5)
	col.shape = shape
	zone.add_child(col)
	node.add_child(zone)

func find_job(id: String) -> JobData:
	for j in jobs:
		if (j as JobData).id == id:
			return j as JobData
	return null

func _on_zone_interact(_player: Node3D, job_id: String) -> void:
	start_shift(job_id)

func start_shift(job_id: String) -> void:
	if shift_active:
		return
	var job := find_job(job_id)
	if job == null:
		return
	current_job = job
	shift_active = true
	_shift_total = job.task_time_min * 60.0
	shift_timer = _shift_total
	shift_started.emit(job_id)

func _process(delta: float) -> void:
	if not shift_active:
		return
	var game_sec_per_real := 86400.0 / Game.DAY_REAL_SECONDS
	shift_timer -= delta * game_sec_per_real
	if shift_timer <= 0.0:
		_finish_shift()

func _finish_shift() -> void:
	if not shift_active or current_job == null:
		return
	var pay := current_job.pay_per_task
	Game.add_money(pay)
	var job_id := current_job.id
	shift_active = false
	current_job = null
	shift_ended.emit(job_id, pay)

func cancel_shift() -> void:
	if not shift_active or current_job == null:
		return
	var done := 1.0 - (shift_timer / _shift_total)
	var pay := int(round(current_job.pay_per_task * maxf(0.0, done)))
	Game.add_money(pay)
	var job_id := current_job.id
	shift_active = false
	current_job = null
	shift_cancelled.emit(job_id)

func get_shift_progress() -> float:
	if not shift_active or _shift_total <= 0.0:
		return 0.0
	return clampf(1.0 - (shift_timer / _shift_total), 0.0, 1.0)
