extends CharacterBody3D
class_name PlayerController

signal view_mode_changed(is_fps: bool)
signal stamina_changed(value: float)
signal footstep(position: Vector3, loud: bool)
signal landed(impact_speed: float)

@export_group("Скорости")
@export var walk_speed: float = 4.2
@export var run_speed: float = 6.5
@export var sprint_speed: float = 9.0
@export var crouch_speed: float = 2.0
@export var slide_speed: float = 11.0
@export var slide_duration: float = 0.55
@export var slide_cooldown: float = 0.6

@export_group("Прыжок")
@export var jump_velocity: float = 6.8
@export var coyote_time: float = 0.12
@export var jump_buffer: float = 0.12

@export_group("Капсула")
@export var crouch_height: float = 1.0
@export var stand_height: float = 1.8
@export var capsule_radius: float = 0.35
@export var ceiling_check_extra: float = 0.05

@export_group("Камера")
@export var mouse_sensitivity: float = 0.0022
@export var max_pitch_deg: float = 82.0
@export var tps_distance: float = 3.0
@export var fps_distance: float = 0.0
@export var head_bob_amplitude: float = 0.035
@export var head_bob_frequency: float = 1.8
@export var slope_tilt_max_deg: float = 12.0

@export_group("Физика")
@export var accel_ground: float = 14.0
@export var accel_air: float = 4.5
@export var air_control: float = 0.4
@export var friction_ground: float = 16.0

@export_group("Стамина")
@export var stamina_max: float = 100.0
@export var stamina_drain_sprint: float = 14.0
@export var stamina_regen: float = 10.0
@export var stamina_regen_delay: float = 0.8
@export var stamina_min_to_sprint: float = 5.0

@export_group("Звук")
@export var footstep_interval_walk: float = 0.55
@export var footstep_interval_run: float = 0.38
@export var footstep_interval_sprint: float = 0.28
@export var footstep_sounds: Array = [
	"res://assets/audio/sfx/step_walk_1.wav",
	"res://assets/audio/sfx/step_walk_2.wav",
	"res://assets/audio/sfx/step_walk_3.wav"
]

@export_group("Модель и анимации")
@export var use_body_model: bool = true
@export var body_model_paths: Array = [
	"res://assets/models/characters/character_male.glb",
	"res://assets/models/characters/character_female.glb"
]
@export var anim_idle: String = "Idle"
@export var anim_walk: String = "Walking"
@export var anim_run: String = "Running"
@export var anim_jump: String = "Jump"
@export var anim_slide: String = "Running"

@onready var head: Node3D = $Head
@onready var camera_rig: Node3D = $Head/CameraRig
@onready var spring: SpringArm3D = $Head/CameraRig/SpringArm3D
@onready var camera: Camera3D = $Head/CameraRig/SpringArm3D/Camera3D
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var footstep_player: AudioStreamPlayer3D = get_node_or_null("Head/FootstepPlayer")

var _pitch: float = 0.0
var _is_crouching: bool = false
var _is_sliding: bool = false
var _slide_timer: float = 0.0
var _slide_cooldown_timer: float = 0.0
var _slide_direction: Vector3 = Vector3.ZERO
var _camera_shake: float = 0.0
var _is_fps: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _stamina: float = 100.0
var _stamina_regen_timer: float = 0.0
var _step_timer: float = 0.0
var _bob_time: float = 0.0
var _recoil_pitch_offset: float = 0.0
var _recoil_pitch_velocity: float = 0.0
var _recoil_yaw_offset: float = 0.0
var _recoil_yaw_velocity: float = 0.0
var _last_velocity_y: float = 0.0
var _was_on_floor: bool = true
var _slope_tilt: float = 0.0
var _footstep_streams: Array = []
var _body_model: Node3D = null
var _anim_ctrl: AnimationController = null
var _last_anim: String = ""
var _was_in_air: bool = false

func _ready() -> void:
	_stamina = stamina_max
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if collider.shape is CapsuleShape3D:
		collider.shape = collider.shape.duplicate()
		collider.shape.radius = capsule_radius
		collider.shape.height = stand_height
		_apply_capsule(stand_height)
	_load_footsteps()
	_build_body_model()
	_set_view_mode(false)

func _load_footsteps() -> void:
	_footstep_streams.clear()
	for p in footstep_sounds:
		if ResourceLoader.exists(p):
			var s := load(p) as AudioStream
			if s:
				_footstep_streams.append(s)

func _build_body_model() -> void:
	if not use_body_model:
		return
	for p in body_model_paths:
		if ResourceLoader.exists(p):
			var s := load(p) as PackedScene
			if s:
				var inst := s.instantiate()
				var node := inst as Node3D
				if node:
					add_child(node)
					_body_model = node
					_anim_ctrl = AnimationController.new()
					_anim_ctrl.name = "AnimController"
					_anim_ctrl.auto_bind = true
					add_child(_anim_ctrl)
					return

func _apply_capsule(height: float) -> void:
	var capsule := collider.shape as CapsuleShape3D
	if capsule:
		capsule.height = height
	collider.position.y = height * 0.5
	head.position.y = height - 0.15

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens := mouse_sensitivity * SettingsManager.mouse_sensitivity
		var yaw_delta := -event.relative.x * sens
		var pitch_delta := -event.relative.y * sens
		if SettingsManager.invert_y:
			pitch_delta = -pitch_delta
		rotate_y(yaw_delta)
		_pitch = clampf(_pitch + pitch_delta,
			deg_to_rad(-max_pitch_deg), deg_to_rad(max_pitch_deg))
		head.rotation.x = _pitch
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_V:
				_set_view_mode(not _is_fps)
			KEY_ESCAPE:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _set_view_mode(fps: bool) -> void:
	_is_fps = fps
	if spring:
		spring.spring_length = fps_distance if fps else tps_distance
	if _body_model:
		_body_model.visible = not fps
	view_mode_changed.emit(fps)

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_apply_gravity(delta)
	_handle_crouch()
	_handle_slide(delta)
	_handle_jump()
	_handle_movement(delta)
	_handle_stamina(delta)
	var pre_y := velocity.y
	move_and_slide()
	_detect_landing(pre_y)
	_update_slope_tilt(delta)
	_update_camera_shake(delta)
	_update_recoil(delta)
	_update_head_bob(delta)
	_update_footsteps(delta)
	_update_animation()
	_coyote_update()
	_was_on_floor = is_on_floor()

func _update_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_slide_cooldown_timer = maxf(0.0, _slide_cooldown_timer - delta)
	if _is_sliding:
		_slide_timer -= delta
		if _slide_timer <= 0.0:
			_end_slide()

func _apply_gravity(delta: float) -> void:
	var grav: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	if not is_on_floor():
		velocity.y -= grav * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

func _coyote_update() -> void:
	if is_on_floor():
		_coyote_timer = coyote_time

func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not _is_crouching and not _is_sliding:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

func _handle_crouch() -> void:
	var want := Input.is_action_pressed("crouch")
	if want == _is_crouching:
		return
	if not want:
		if _has_ceiling():
			return
	_is_crouching = want
	var target := crouch_height if _is_crouching else stand_height
	_apply_capsule(target)

func _has_ceiling() -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.1
	var to := global_position + Vector3.UP * (stand_height + ceiling_check_extra)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.collide_with_areas = false
	q.exclude = [self.get_rid()]
	var hit := space.intersect_ray(q)
	return not hit.is_empty()

func _handle_slide(delta: float) -> void:
	if _is_sliding:
		var fwd := _slide_direction
		var target_speed := lerpf(slide_speed, walk_speed, 1.0 - (_slide_timer / slide_duration))
		velocity.x = fwd.x * target_speed
		velocity.z = fwd.z * target_speed
		if not Input.is_action_pressed("crouch"):
			_end_slide()
		return
	if Input.is_action_just_pressed("crouch") and _slide_cooldown_timer <= 0.0 and is_on_floor() and velocity.length() > walk_speed * 1.2:
		_start_slide()

func _start_slide() -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if horizontal.length() < 0.5:
		return
	_is_sliding = true
	_slide_timer = slide_duration
	_slide_cooldown_timer = slide_cooldown
	_slide_direction = horizontal.normalized()
	_is_crouching = true
	_apply_capsule(crouch_height)

func _end_slide() -> void:
	_is_sliding = false
	if not _has_ceiling():
		_is_crouching = false
		_apply_capsule(stand_height)

func _handle_movement(delta: float) -> void:
	if _is_sliding:
		return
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
	elif _can_sprint() and Input.is_action_pressed("sprint"):
		target_speed = sprint_speed
	elif Input.is_action_pressed("move_forward"):
		target_speed = run_speed
	var inv := get_node_or_null("Inventory") as Inventory
	if inv and inv.is_overburdened():
		target_speed *= Inventory.OVERWEIGHT_SPEED_MULT
	var target_vel := direction * target_speed
	if is_on_floor():
		if target_vel.length() < 0.01:
			velocity.x = move_toward(velocity.x, 0.0, friction_ground * delta)
			velocity.z = move_toward(velocity.z, 0.0, friction_ground * delta)
		else:
			velocity.x = move_toward(velocity.x, target_vel.x, accel_ground * delta)
			velocity.z = move_toward(velocity.z, target_vel.z, accel_ground * delta)
	else:
		velocity.x = move_toward(velocity.x, target_vel.x, accel_air * air_control * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, accel_air * air_control * delta)

func _can_sprint() -> bool:
	return _stamina > stamina_min_to_sprint and not _is_crouching

func _handle_stamina(delta: float) -> void:
	var draining := Input.is_action_pressed("sprint") and is_on_floor() and velocity.length() > run_speed * 0.95 and not _is_crouching
	if draining:
		_stamina = maxf(0.0, _stamina - stamina_drain_sprint * delta)
		_stamina_regen_timer = stamina_regen_delay
		stamina_changed.emit(_stamina)
	else:
		_stamina_regen_timer = maxf(0.0, _stamina_regen_timer - delta)
		if _stamina_regen_timer <= 0.0 and _stamina < stamina_max:
			_stamina = minf(stamina_max, _stamina + stamina_regen * delta)
			stamina_changed.emit(_stamina)

func _detect_landing(pre_y: float) -> void:
	if is_on_floor() and not _was_on_floor:
		var impact := absf(pre_y)
		if impact > 3.0:
			add_camera_shake(clampf(impact / 10.0, 0.2, 1.5))
			landed.emit(impact)

func _update_slope_tilt(delta: float) -> void:
	if not is_on_floor():
		_slope_tilt = move_toward(_slope_tilt, 0.0, 60.0 * delta)
		return
	var normal := get_floor_normal()
	var right := global_transform.basis.x
	var tilt := atan2(normal.dot(right), normal.dot(global_transform.basis.y))
	tilt = clampf(tilt, deg_to_rad(-slope_tilt_max_deg), deg_to_rad(slope_tilt_max_deg))
	_slope_tilt = move_toward(_slope_tilt, tilt, 90.0 * delta)
	head.rotation.z = _slope_tilt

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

func _update_head_bob(delta: float) -> void:
	var speed := Vector3(velocity.x, 0.0, velocity.z).length()
	var on_ground := is_on_floor()
	if on_ground and speed > 0.5:
		_bob_time += delta * speed * head_bob_frequency
		var bob_y := sin(_bob_time * 2.0) * head_bob_amplitude * clampf(speed / run_speed, 0.3, 1.5)
		var bob_x := cos(_bob_time) * head_bob_amplitude * 0.6 * clampf(speed / run_speed, 0.3, 1.5)
		camera_rig.position += Vector3(bob_x, bob_y, 0.0)
	else:
		_bob_time = 0.0

func _update_footsteps(delta: float) -> void:
	if not is_on_floor() or _is_sliding:
		_step_timer = 0.0
		return
	var speed := Vector3(velocity.x, 0.0, velocity.z).length()
	if speed < 1.0:
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		var interval := footstep_interval_walk
		var loud := false
		if speed > sprint_speed * 0.9:
			interval = footstep_interval_sprint
			loud = true
		elif speed > run_speed * 0.9:
			interval = footstep_interval_run
		_step_timer = interval
		footstep.emit(global_position, loud)
		_play_footstep(loud)

func _play_footstep(loud: bool) -> void:
	if footstep_player == null:
		return
	if _footstep_streams.size() > 0:
		footstep_player.stream = _footstep_streams[randi() % _footstep_streams.size()]
	footstep_player.pitch_scale = randf_range(0.9, 1.1)
	footstep_player.volume_db = -4.0 if loud else -10.0
	footstep_player.play()

func _update_animation() -> void:
	if _anim_ctrl == null:
		return
	var on_floor := is_on_floor()
	var speed := Vector3(velocity.x, 0.0, velocity.z).length()
	var target := anim_idle
	if not on_floor:
		target = anim_jump
	elif _is_sliding:
		target = anim_slide
	elif speed > sprint_speed * 0.9:
		target = anim_run
	elif speed > walk_speed * 0.6:
		target = anim_run if speed > run_speed * 0.8 else anim_walk
	if _is_crouching and speed > 0.5:
		target = anim_walk
	if target != _last_anim:
		_last_anim = target
		var spd := 1.0
		if target == anim_run and speed > 0.1:
			spd = clampf(speed / run_speed, 0.7, 1.4)
		elif target == anim_walk and speed > 0.1:
			spd = clampf(speed / walk_speed, 0.7, 1.3)
		_anim_ctrl.play(target, 0.15, spd)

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
	head.rotation.x = clampf(target_pitch,
		deg_to_rad(-max_pitch_deg - 8.0), deg_to_rad(max_pitch_deg + 8.0))
	rotate_y(_recoil_yaw_offset * delta)

func add_camera_shake(amount: float) -> void:
	_camera_shake = maxf(_camera_shake, amount)

func apply_damage(amount: float, _dir: Vector3 = Vector3.ZERO, _hit_pos: Vector3 = Vector3.ZERO) -> void:
	Game.apply_damage(amount, "урон")
	add_camera_shake(clampf(amount / 15.0, 0.2, 1.0))

func get_stamina() -> float:
	return _stamina

func is_fps_view() -> bool:
	return _is_fps
