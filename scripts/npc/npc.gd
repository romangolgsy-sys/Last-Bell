extends CharacterBody3D
class_name NPC

## NPC-капсула. HP, состояния: idle/wander/panic/flee/dead.
## Реагирует на выстрелы рядом и на прямой урон.

signal died(npc: NPC)
signal damaged(npc: NPC, amount: float)

enum State { IDLE, WANDER, PANIC, FLEE, DEAD }

@export var max_health: float = 60.0
@export var walk_speed: float = 1.6
@export var run_speed: float = 5.4
@export var flee_radius: float = 14.0
@export var panic_radius: float = 10.0
@export var sight_range: float = 12.0
@export var body_color: Color = Color(0.55, 0.62, 0.72)
@export var is_strong: bool = false

var health: float = 60.0
var state: State = State.IDLE
var home_position: Vector3
var _wander_target: Vector3
var _wander_timer: float = 0.0
var _panic_timer: float = 0.0
var _flee_timer: float = 0.0
var _gravity: float = 18.0

func _ready() -> void:
	health = max_health
	home_position = global_position
	_build_body()
	Game.wanted_changed.connect(_on_wanted_changed)

func _build_body() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.7
	col.shape = cap
	col.position.y = 0.85
	add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.32
	mesh.height = 1.7
	mi.mesh = mesh
	mi.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_color
	mi.material_override = mat
	add_child(mi)
	collision_layer = 1
	collision_mask = 1

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_apply_gravity(delta)
	match state:
		State.IDLE: _tick_idle(delta)
		State.WANDER: _tick_wander(delta)
		State.PANIC: _tick_panic(delta)
		State.FLEE: _tick_flee(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

func _tick_idle(_delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 8.0)
	velocity.z = move_toward(velocity.z, 0.0, 8.0)
	if randf() < 0.002:
		_choose_wander()

func _choose_wander() -> void:
	_wander_target = home_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	_wander_timer = randf_range(3.0, 7.0)
	state = State.WANDER

func _tick_wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		state = State.IDLE
		return
	_move_toward_point(_wander_target, walk_speed, delta)

func _tick_panic(delta: float) -> void:
	_panic_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 10.0)
	velocity.z = move_toward(velocity.z, 0.0, 10.0)
	if _panic_timer <= 0.0:
		state = State.IDLE

func _tick_flee(delta: float) -> void:
	_flee_timer -= delta
	if _flee_timer <= 0.0:
		state = State.IDLE
		return
	var player := _find_player()
	if player == null:
		state = State.IDLE
		return
	var away := (global_position - player.global_position)
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.RIGHT
	away = away.normalized()
	velocity.x = away.x * run_speed
	velocity.z = away.z * run_speed

func _move_toward_point(point: Vector3, speed: float, delta: float) -> void:
	var dir := point - global_position
	dir.y = 0.0
	if dir.length() < 0.2:
		return
	dir = dir.normalized()
	velocity.x = move_toward(velocity.x, dir.x * speed, 12.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 12.0 * delta)

func _find_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null

func _on_wanted_changed(level: int) -> void:
	if level >= 1 and state != State.DEAD:
		_try_flee()

func on_gunshot(near_position: Vector3) -> void:
	if state == State.DEAD:
		return
	var d := global_position.distance_to(near_position)
	if d <= panic_radius:
		if is_strong:
			state = State.FLEE
			_flee_timer = 6.0
		else:
			state = State.PANIC
			_panic_timer = 2.4
	elif d <= flee_radius:
		_try_flee()

func _try_flee() -> void:
	if state == State.DEAD:
		return
	if is_strong:
		state = State.FLEE
		_flee_timer = 8.0
	else:
		state = State.PANIC
		_panic_timer = 2.4

func apply_damage(amount: float, _dir: Vector3 = Vector3.ZERO, _hit_pos: Vector3 = Vector3.ZERO) -> void:
	if state == State.DEAD:
		return
	health -= amount
	damaged.emit(self, amount)
	if health <= 0.0:
		_die()
	else:
		_try_flee()

func _die() -> void:
	state = State.DEAD
	velocity = Vector3.ZERO
	set_physics_process(false)
	died.emit(self)
	Game.set_wanted(max(Game.wanted_level, 1))
	_visual_death()

func _visual_death() -> void:
	for c in get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).rotation.x = deg_to_rad(90.0)
			(c as MeshInstance3D).position.y = 0.32
