extends CharacterBody3D
class_name NPC

signal died(npc: NPC)
signal damaged(npc: NPC, amount: float)
signal state_changed(new_state: int)

enum State { IDLE, WANDER, PANIC, FLEE, COMBAT, DEAD }

@export var max_health: float = 60.0
@export var walk_speed: float = 1.6
@export var run_speed: float = 5.4
@export var flee_radius: float = 16.0
@export var panic_radius: float = 12.0
@export var sight_range: float = 14.0
@export var combat_range: float = 10.0
@export var body_color: Color = Color(0.55, 0.62, 0.72)
@export var is_strong: bool = false
@export var armed: bool = false
@export var patrol_points: Array = []
@export var patrol_wait: float = 2.0
@export var model_paths: Array = [
	"res://assets/models/characters/character_male.glb",
	"res://assets/models/characters/character_female.glb",
	"res://assets/models/characters/character_child.glb",
	"res://assets/models/characters/character_old.glb"
]
@export var footstep_sound_path: String = "res://assets/audio/sfx/step_walk_1.wav"

var health: float = 60.0
var state: State = State.IDLE
var home_position: Vector3
var _wander_target: Vector3
var _wander_timer: float = 0.0
var _panic_timer: float = 0.0
var _flee_timer: float = 0.0
var _patrol_idx: int = 0
var _patrol_timer: float = 0.0
var _combat_target: Node3D = null
var _combat_timer: float = 0.0
var _shoot_cd: float = 0.0
var _gravity: float = 18.0
var _mesh: Node3D = null
var _anim: AnimationPlayer = null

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
	collision_layer = 1
	collision_mask = 1
	_try_model()
	if _mesh == null:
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
		_mesh = mi
	if armed:
		_build_gun()

func _try_model() -> void:
	for p in model_paths:
		if ResourceLoader.exists(p):
			var s := load(p) as PackedScene
			if s:
				var inst := s.instantiate()
				var node := inst as Node3D
				if node:
					add_child(node)
					_mesh = node
					_anim = _find_anim(node)
					return

func _find_anim(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for c in root.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null

func _play_anim(name: String) -> void:
	if _anim and _anim.has_animation(name):
		if not _anim.is_playing() or _anim.current_animation != name:
			_anim.play(name)

func _build_gun() -> void:
	var gun := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.05, 0.1, 0.3)
	gun.mesh = gm
	gun.position = Vector3(0.28, 1.2, -0.3)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.15, 0.18)
	gun.material_override = mat
	add_child(gun)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_apply_gravity(delta)
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	match state:
		State.IDLE: _tick_idle(delta)
		State.WANDER: _tick_wander(delta)
		State.PANIC: _tick_panic(delta)
		State.FLEE: _tick_flee(delta)
		State.COMBAT: _tick_combat(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

func _set_state(s: State) -> void:
	if state == s:
		return
	state = s
	state_changed.emit(s)
	match s:
		State.IDLE: _play_anim("Idle")
		State.WANDER: _play_anim("Walking")
		State.FLEE: _play_anim("Running")
		State.COMBAT: _play_anim("Shooting")
		State.DEAD: _play_anim("Death")

func _tick_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 8.0)
	velocity.z = move_toward(velocity.z, 0.0, 8.0)
	if not patrol_points.is_empty():
		_patrol_timer -= delta
		if _patrol_timer <= 0.0:
			_move_to_patrol()
		return
	if randf() < 0.002:
		_choose_wander()

func _move_to_patrol() -> void:
	if patrol_points.is_empty():
		return
	var target: Vector3 = patrol_points[_patrol_idx % patrol_points.size()]
	_patrol_idx += 1
	_wander_target = target
	_patrol_timer = patrol_wait
	_set_state(State.WANDER)

func _choose_wander() -> void:
	_wander_target = home_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	_wander_timer = randf_range(3.0, 7.0)
	_set_state(State.WANDER)

func _tick_wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_set_state(State.IDLE)
		if not patrol_points.is_empty():
			_patrol_timer = patrol_wait
		return
	_move_toward_point(_wander_target, walk_speed, delta)

func _tick_panic(delta: float) -> void:
	_panic_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 10.0)
	velocity.z = move_toward(velocity.z, 0.0, 10.0)
	if _panic_timer <= 0.0:
		_set_state(State.IDLE)

func _tick_flee(delta: float) -> void:
	_flee_timer -= delta
	if _flee_timer <= 0.0:
		_set_state(State.IDLE)
		return
	var player := _find_player()
	if player == null:
		_set_state(State.IDLE)
		return
	var away := global_position - player.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.RIGHT
	away = away.normalized()
	velocity.x = away.x * run_speed
	velocity.z = away.z * run_speed

func _tick_combat(delta: float) -> void:
	_combat_timer -= delta
	if _combat_target == null or not is_instance_valid(_combat_target):
		_set_state(State.IDLE)
		return
	var dist := global_position.distance_to(_combat_target.global_position)
	if dist > combat_range * 1.5 or _combat_timer <= 0.0:
		_set_state(State.IDLE)
		return
	var to := _combat_target.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		to = to.normalized()
	if dist > combat_range * 0.7:
		velocity.x = to.x * walk_speed
		velocity.z = to.z * walk_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0)
		velocity.z = move_toward(velocity.z, 0.0, 10.0)
	if _shoot_cd <= 0.0 and dist <= combat_range:
		_shoot_cd = 0.8
		_shoot(_combat_target)

func _shoot(target: Node3D) -> void:
	if not armed:
		return
	var space := get_viewport().world_3d.direct_space_state
	var from := global_position + Vector3.UP * 1.3
	var dir := (target.global_position - from).normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 20.0, 1 | 2)
	q.collide_with_areas = false
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col = hit.get("collider")
		if col and col.has_method("apply_damage"):
			col.apply_damage(7.0, dir, hit.position, false)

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
	if level >= 1 and state != State.DEAD and state != State.COMBAT:
		if is_strong:
			_set_state(State.FLEE)
			_flee_timer = 8.0
		else:
			_set_state(State.PANIC)
			_panic_timer = 2.4

func on_gunshot(near_position: Vector3) -> void:
	if state == State.DEAD:
		return
	var d := global_position.distance_to(near_position)
	if d <= panic_radius:
		if is_strong:
			_set_state(State.FLEE)
			_flee_timer = 8.0
		else:
			_set_state(State.PANIC)
			_panic_timer = 2.4
	elif d <= flee_radius:
		if is_strong:
			_set_state(State.FLEE)
			_flee_timer = 6.0
		else:
			_set_state(State.PANIC)
			_panic_timer = 1.8

func on_weapon_drawn(drawer: Node3D) -> void:
	if state == State.DEAD:
		return
	var d := global_position.distance_to(drawer.global_position)
	if d <= sight_range:
		if is_strong and armed:
			_combat_target = drawer
			_combat_timer = 10.0
			_set_state(State.COMBAT)
		elif is_strong:
			_set_state(State.FLEE)
			_flee_timer = 8.0
		else:
			_set_state(State.PANIC)
			_panic_timer = 3.0

func is_head_position(world_pos: Vector3) -> bool:
	var local := to_local(world_pos)
	return local.y > 1.4

func apply_damage(amount: float, _dir: Vector3 = Vector3.ZERO, _hit_pos: Vector3 = Vector3.ZERO, _is_head: bool = false) -> void:
	if state == State.DEAD:
		return
	health -= amount
	damaged.emit(self, amount)
	if health <= 0.0:
		_die()
	else:
		if is_strong and armed:
			var p := _find_player()
			if p:
				_combat_target = p
				_combat_timer = 12.0
				_set_state(State.COMBAT)
				return
		_set_state(State.FLEE)
		_flee_timer = 8.0

func _die() -> void:
	_set_state(State.DEAD)
	velocity = Vector3.ZERO
	set_physics_process(false)
	Game.add_wanted(1)
	died.emit(self)
	_visual_death()

func _visual_death() -> void:
	if _mesh and _mesh is MeshInstance3D:
		_mesh.rotation.x = deg_to_rad(90.0)
		_mesh.position.y = 0.32
	elif _mesh:
		_mesh.rotation.x = deg_to_rad(90.0)
		_mesh.position.y = 0.32
