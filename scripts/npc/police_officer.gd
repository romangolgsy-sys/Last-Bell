extends CharacterBody3D
class_name PoliceOfficer

signal died(officer: PoliceOfficer)

@export var walk_speed: float = 2.0
@export var run_speed: float = 5.4
@export var shoot_range: float = 18.0
@export var shoot_rate: float = 0.7
@export var damage_per_shot: float = 8.0
@export var max_health: float = 45.0
@export var body_color: Color = Color(0.12, 0.2, 0.45)
@export var cover_chance: float = 0.35
@export var cover_search_radius: float = 12.0
@export var model_paths: Array = [
	"res://assets/models/characters/character_male.glb"
]

var health: float = 45.0
var _target: Node3D = null
var _shoot_cd: float = 0.0
var _gravity: float = 18.0
var _active: bool = false
var _cover_position: Vector3
var _has_cover: bool = false
var _cover_timer: float = 0.0
var _mesh: Node3D = null
var _anim_ctrl: AnimationController = null

func _ready() -> void:
	health = max_health
	collision_layer = 1
	collision_mask = 1
	_build_body()

func _build_body() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	for p in model_paths:
		if ResourceLoader.exists(p):
			var s := load(p) as PackedScene
			if s:
				var inst := s.instantiate()
				var node := inst as Node3D
				if node:
					add_child(node)
					_mesh = node
					_attach_anim()
					return
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.34
	mesh.height = 1.8
	mi.mesh = mesh
	mi.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_color
	mi.material_override = mat
	add_child(mi)
	_mesh = mi

func _attach_anim() -> void:
	if _anim_ctrl:
		return
	_anim_ctrl = AnimationController.new()
	_anim_ctrl.name = "AnimController"
	_anim_ctrl.auto_bind = true
	add_child(_anim_ctrl)

func _play_anim(n: String) -> void:
	if _anim_ctrl:
		_anim_ctrl.play(n)

func _physics_process(delta: float) -> void:
	if not _active:
		return
	_apply_gravity(delta)
	_target = _find_player()
	if _target == null:
		move_and_slide()
		return
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	_cover_timer = maxf(0.0, _cover_timer - delta)
	var dist := global_position.distance_to(_target.global_position)
	if dist > shoot_range:
		_chase_target(delta)
		_play_anim("Running")
	else:
		_engage(delta)
	move_and_slide()

func _chase_target(delta: float) -> void:
	var dir := _target.global_position - global_position
	dir.y = 0.0
	if dir.length() > 0.01:
		dir = dir.normalized()
	velocity.x = move_toward(velocity.x, dir.x * run_speed, 12.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * run_speed, 12.0 * delta)
	if _has_cover and _cover_timer <= 0.0:
		_has_cover = false

func _engage(delta: float) -> void:
	if not _has_cover and _cover_timer <= 0.0 and randf() < cover_chance * delta * 2.0:
		_try_find_cover()
	if _has_cover:
		var to_cover := _cover_position - global_position
		to_cover.y = 0.0
		if to_cover.length() > 0.8:
			to_cover = to_cover.normalized()
			velocity.x = move_toward(velocity.x, to_cover.x * run_speed, 12.0 * delta)
			velocity.z = move_toward(velocity.z, to_cover.z * run_speed, 12.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	_play_anim("Shooting")
	if _shoot_cd <= 0.0 and global_position.distance_to(_target.global_position) <= shoot_range:
		_shoot_cd = shoot_rate
		_shoot_at(_target)

func _try_find_cover() -> void:
	var space := get_world_3d().direct_space_state
	for i in 6:
		var angle := randf() * TAU
		var r := randf_range(3.0, cover_search_radius)
		var candidate := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, candidate + Vector3.UP, 1)
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			_cover_position = hit.position + (global_position - hit.position).normalized() * 0.8
			_has_cover = true
			_cover_timer = 6.0
			return

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

func _shoot_at(target: Node3D) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() < 0.01:
		return
	to = to.normalized()
	var spread := Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.04), randf_range(-0.06, 0.06))
	var dir := (to + spread).normalized()
	var space := get_viewport().world_3d.direct_space_state
	var from := global_position + Vector3.UP * 1.4
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * shoot_range, 1 | 2)
	q.collide_with_areas = false
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col = hit.get("collider")
		if col and col.has_method("apply_damage"):
			col.apply_damage(damage_per_shot, dir, hit.position, false)

func _find_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null

func activate() -> void:
	_active = true

func deactivate() -> void:
	_active = false
	velocity = Vector3.ZERO

func apply_damage(amount: float, _dir: Vector3 = Vector3.ZERO, _hit_pos: Vector3 = Vector3.ZERO, _is_head: bool = false) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_die()

func _die() -> void:
	velocity = Vector3.ZERO
	set_physics_process(false)
	Game.add_wanted(1)
	died.emit(self)
	_play_anim("Death")
