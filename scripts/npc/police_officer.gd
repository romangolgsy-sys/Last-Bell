extends CharacterBody3D
class_name PoliceOfficer

## Полицейский-патруль. Идёт к игроку при розыске, стреляет когда близко.

@export var walk_speed: float = 2.0
@export var run_speed: float = 5.0
@export var shoot_range: float = 18.0
@export var shoot_rate: float = 0.7
@export var damage_per_shot: float = 8.0
@export var body_color: Color = Color(0.12, 0.2, 0.45)

var _target: Node3D = null
var _shoot_cd: float = 0.0
var _gravity: float = 18.0
var _active: bool = false

func _ready() -> void:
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

func _physics_process(delta: float) -> void:
	if not _active:
		return
	_apply_gravity(delta)
	_target = _find_player()
	if _target == null:
		move_and_slide()
		return
	var dist := global_position.distance_to(_target.global_position)
	var dir := _target.global_position - global_position
	dir.y = 0.0
	if dir.length() > 0.01:
		dir = dir.normalized()
	if dist > shoot_range:
		velocity.x = move_toward(velocity.x, dir.x * run_speed, 12.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * run_speed, 12.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		_shoot_cd -= delta
		if _shoot_cd <= 0.0:
			_shoot_cd = shoot_rate
			_shoot_at(_target)
	move_and_slide()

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
	var space := get_viewport().world_3d.direct_space_state
	var from := global_position + Vector3.UP * 1.4
	var q := PhysicsRayQueryParameters3D.create(from, from + to * shoot_range, 1 | 2)
	q.collide_with_areas = false
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col = hit.get("collider")
		if col and col.has_method("apply_damage"):
			col.apply_damage(damage_per_shot, to, hit.position)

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
