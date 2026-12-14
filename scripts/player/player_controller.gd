extends CharacterBody3D
class_name PlayerController

@export var walk_speed: float = 4.2
@export var run_speed: float = 6.5
@export var sprint_speed: float = 8.8
@export var crouch_speed: float = 2.2
@export var jump_velocity: float = 6.8
@export var mouse_sensitivity: float = 0.0022
@export var accel_ground: float = 12.0
@export var accel_air: float = 3.5
@export var air_control: float = 0.35
@export var crouch_height: float = 1.0
@export var stand_height: float = 1.8
@export var max_pitch_deg: float = 82.0

@onready var head: Node3D = $Head
@onready var camera_rig: Node3D = $Head/CameraRig
@onready var camera: Camera3D = $Head/CameraRig/SpringArm3D/Camera3D
@onready var spring: SpringArm3D = $Head/CameraRig/SpringArm3D
@onready var collider: CollisionShape3D = $CollisionShape3D

var _pitch: float = 0.0
var _is_crouching: bool = false
var _camera_shake: float = 0.0
var _was_on_floor: bool = true
var _recoil_pitch_offset: float = 0.0
var _recoil_pitch_velocity: float = 0.0
var _recoil_yaw_offset: float = 0.0
var _recoil_yaw_velocity: float = 0.0

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if collider.shape is CapsuleShape3D:
		collider.shape = collider.shape.duplicate()
		collider.shape.height = stand_height

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity,
			deg_to_rad(-max_pitch_deg), deg_to_rad(max_pitch_deg))
		head.rotation.x = _pitch
	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_handle_crouch(delta)
	_handle_jump()
	_handle_movement(delta)
	move_and_slide()
	_update_camera_shake(delta)
	_update_recoil(delta)
	_was_on_floor = is_on_floor()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor() and not _is_crouching:
		velocity.y = jump_velocity

func _handle_crouch(delta: float) -> void:
	var want := Input.is_action_pressed("crouch")
	if want != _is_crouching:
		_is_crouching = want
		var target_height := crouch_height if _is_crouching else stand_height
		var capsule := collider.shape as CapsuleShape3D
		if capsule:
			capsule.height = target_height
		collider.position.y = target_height * 0.5
		head.position.y = target_height - 0.15

func _handle_movement(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var target_speed := walk_speed
	if _is_crouching:
		target_speed = crouch_speed
	elif Input.is_action_pressed("sprint"):
		target_speed = sprint_speed
	elif Input.is_action_pressed("move_forward"):
		target_speed = run_speed

	var target_vel := direction * target_speed
	var accel := accel_ground if is_on_floor() else accel_air
	if is_on_floor():
		velocity.x = move_toward(velocity.x, target_vel.x, accel * delta * 4.0)
		velocity.z = move_toward(velocity.z, target_vel.z, accel * delta * 4.0)
	else:
		velocity.x = move_toward(velocity.x, target_vel.x, accel_air * delta * air_control * 4.0)
		velocity.z = move_toward(velocity.z, target_vel.z, accel_air * delta * air_control * 4.0)

func _update_camera_shake(delta: float) -> void:
	if _camera_shake > 0.0:
		_camera_shake = maxf(0.0, _camera_shake - delta * 2.5)
		camera_rig.position = Vector3(
			randf_range(-1.0, 1.0) * _camera_shake * 0.05,
			randf_range(-1.0, 1.0) * _camera_shake * 0.05,
			0.0
		)
	else:
		camera_rig.position = Vector3.ZERO

func apply_recoil(kick: float, pitch_deg: float) -> void:
	_camera_shake = maxf(_camera_shake, kick)
	_recoil_pitch_velocity += deg_to_rad(pitch_deg) * 12.0
	_recoil_yaw_velocity += randf_range(-0.6, 0.6) * deg_to_rad(pitch_deg) * 6.0

func _update_recoil(delta: float) -> void:
	var stiff := 180.0
	var damp := 18.0
	_recoil_pitch_velocity += (-_recoil_pitch_offset * stiff - _recoil_pitch_velocity * damp) * delta
	_recoil_pitch_offset += _recoil_pitch_velocity * delta
	_recoil_yaw_velocity += (-_recoil_yaw_offset * stiff - _recoil_yaw_velocity * damp) * delta
	_recoil_yaw_offset += _recoil_yaw_velocity * delta
	var target_pitch := _pitch + _recoil_pitch_offset
	head.rotation.x = clampf(target_pitch, deg_to_rad(-max_pitch_deg - 8.0), deg_to_rad(max_pitch_deg + 8.0))
	rotate_y(_recoil_yaw_offset * delta)

func add_camera_shake(amount: float) -> void:
	_camera_shake = maxf(_camera_shake, amount)
