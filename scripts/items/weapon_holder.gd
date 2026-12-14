extends Node
class_name WeaponHolder

signal fired(hit_position: Vector3, hit: bool)
signal reload_started(weapon: WeaponData)
signal reload_finished(weapon: WeaponData)
signal ammo_changed(ammo: int, magazine_size: int)
signal empty_click()

@export var camera_path: NodePath = ^"../Head/CameraRig/SpringArm3D/Camera3D"
@export var player_path: NodePath = ^"../.."
@export var tracer_pool_size: int = 32
@export var hitscan_mask: int = 1 | 2

const SHOT_SOUNDS := {
	WeaponData.WeaponType.PISTOL: "res://assets/audio/sfx/gunshot_pistol.wav",
	WeaponData.WeaponType.RIFLE: "res://assets/audio/sfx/gunshot_rifle.wav",
	WeaponData.WeaponType.SHOTGUN: "res://assets/audio/sfx/gunshot_shotgun.wav"
}

var _camera: Camera3D
var _inventory: Inventory
var _player: Node3D
var _weapon: WeaponData = null
var _cooldown: float = 0.0
var _space: PhysicsDirectSpaceState3D
var _tracer_pool: Array = []
var _tracer_idx: int = 0
var _shell_pool: ShellPool
var _ammo_in_mag: int = 0
var _reloading: bool = false
var _reload_timer: float = 0.0
var _current_spread: float = 0.0
var _is_auto_held: bool = false
var _weapon_key: int = 0
var _shot_player: AudioStreamPlayer
var _reload_player: AudioStreamPlayer
var _empty_player: AudioStreamPlayer

func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	_player = get_node_or_null(player_path) as Node3D
	if _player:
		_inventory = _player.get_node_or_null("Inventory") as Inventory
	if _inventory:
		_inventory.active_changed.connect(_on_active_changed)
		_inventory.changed.connect(_refresh)
	_shell_pool = ShellPool.new()
	_shell_pool.name = "ShellPool"
	add_child(_shell_pool)
	_build_audio()
	_build_tracer_pool()
	_refresh()

func _build_audio() -> void:
	_shot_player = AudioStreamPlayer.new()
	_shot_player.name = "ShotPlayer"
	_shot_player.bus = "SFX"
	add_child(_shot_player)
	_reload_player = AudioStreamPlayer.new()
	_reload_player.name = "ReloadPlayer"
	_reload_player.bus = "SFX"
	add_child(_reload_player)
	_empty_player = AudioStreamPlayer.new()
	_empty_player.name = "EmptyPlayer"
	_empty_player.bus = "SFX"
	if ResourceLoader.exists("res://assets/audio/sfx/empty_click.wav"):
		_empty_player.stream = load("res://assets/audio/sfx/empty_click.wav") as AudioStream
	add_child(_empty_player)

func _play_sfx(player: AudioStreamPlayer, path: String, db: float = 0.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	player.stream = stream
	player.volume_db = db
	player.pitch_scale = randf_range(0.95, 1.05)
	player.play()

func _on_active_changed(_idx: int) -> void:
	_refresh()

func _refresh() -> void:
	if _inventory == null:
		_weapon = null
		return
	var active := _inventory.get_active()
	if active.is_empty():
		_weapon = null
		return
	var data: ItemData = active.data
	if data is WeaponData:
		var new_key := int(active.data.get_instance_id())
		if new_key != _weapon_key:
			_weapon_key = new_key
			_weapon = data
			_ammo_in_mag = _weapon.magazine_size
			_reloading = false
			_reload_timer = 0.0
			_current_spread = 0.0
		ammo_changed.emit(_ammo_in_mag, _weapon.magazine_size)
	else:
		_weapon = null

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
	_update_tracers(delta)
	_current_spread = move_toward(_current_spread, 0.0, _weapon_spread_decay() * delta)

func _weapon_spread_decay() -> float:
	if _weapon == null:
		return 0.0
	return _weapon.spread_max_deg * 1.5

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_is_auto_held = true
				_try_fire()
			else:
				_is_auto_held = false
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			_try_reload()

func _try_fire() -> void:
	if _weapon == null or _camera == null or _cooldown > 0.0 or _reloading:
		return
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return
	if _ammo_in_mag <= 0:
		empty_click.emit()
		if _empty_player and _empty_player.stream:
			_empty_player.play()
		_try_reload()
		return
	_cooldown = 1.0 / maxf(0.01, _weapon.fire_rate_rps)
	_ammo_in_mag -= 1
	ammo_changed.emit(_ammo_in_mag, _weapon.magazine_size)
	var shot_path: String = SHOT_SOUNDS.get(_weapon.weapon_type, "res://assets/audio/sfx/gunshot_pistol.wav")
	_play_sfx(_shot_player, shot_path)
	for i in _weapon.pellets:
		_fire_one()
	_eject_shell()

func _fire_one() -> void:
	_space = get_viewport().world_3d.direct_space_state
	var from := _camera.global_position
	var dir := -_camera.global_transform.basis.z
	var total_spread := _weapon.spread_deg + _current_spread
	dir = _apply_spread(dir, total_spread)
	var to := from + dir * _weapon.range_m
	var q := PhysicsRayQueryParameters3D.create(from, to, hitscan_mask)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	var hit := _space.intersect_ray(q)
	var end_point := to
	var did_hit := false
	if not hit.is_empty():
		end_point = hit.position
		did_hit = true
		var col = hit.get("collider")
		if col and col.has_method("apply_damage"):
			var dmg := _weapon.damage
			var is_head := false
			if col.has_method("is_head_position"):
				is_head = col.is_head_position(hit.position)
			if is_head:
				dmg *= _weapon.headshot_mult
			col.apply_damage(dmg, dir, hit.position, is_head)
	_spawn_tracer(from, end_point)
	if _player and _player.has_method("apply_recoil"):
		_player.apply_recoil(_weapon.recoil_kick, _weapon.recoil_pitch_deg)
	_current_spread = minf(_weapon.spread_max_deg, _current_spread + _weapon.spread_growing_per_shot)
	fired.emit(end_point, did_hit)

func _eject_shell() -> void:
	if _weapon == null or not _weapon.shell_eject or _camera == null:
		return
	var from := _camera.global_position - _camera.global_transform.basis.z * 0.2 + _camera.global_transform.basis.x * 0.15 - _camera.global_transform.basis.y * 0.12
	var dir := _camera.global_transform.basis.x * 0.6 + _camera.global_transform.basis.y * 0.4 - _camera.global_transform.basis.z * 0.1
	_shell_pool.eject(from, dir.normalized())

func _try_reload() -> void:
	if _weapon == null or _reloading:
		return
	if _ammo_in_mag >= _weapon.magazine_size:
		return
	if _inventory == null:
		return
	var idx := _inventory.active_index
	var slot = _inventory.slots[idx]
	if slot == null or slot.data == null:
		return
	_reloading = true
	_reload_timer = _weapon.reload_time
	reload_started.emit(_weapon)
	_play_sfx(_reload_player, "res://assets/audio/sfx/reload_pistol.wav")

func _finish_reload() -> void:
	if _weapon == null:
		_reloading = false
		return
	_ammo_in_mag = _weapon.magazine_size
	ammo_changed.emit(_ammo_in_mag, _weapon.magazine_size)
	reload_finished.emit(_weapon)
	_reloading = false

func _apply_spread(dir: Vector3, spread_deg: float) -> Vector3:
	if spread_deg <= 0.0:
		return dir
	var rad := deg_to_rad(spread_deg)
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3.RIGHT
	var side := dir.cross(up).normalized()
	var up2 := side.cross(dir).normalized()
	var a := randf_range(-rad, rad)
	var b := randf_range(-rad, rad)
	return (dir + side * a + up2 * b).normalized()

func _build_tracer_pool() -> void:
	for i in tracer_pool_size:
		var mi := MeshInstance3D.new()
		mi.visible = false
		mi.top_level = true
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.85, 0.45, 0.9)
		mi.material_override = mat
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.02
		cyl.bottom_radius = 0.02
		cyl.height = 1.0
		cyl.radial_segments = 6
		cyl.rings = 1
		mi.mesh = cyl
		add_child(mi)
		_tracer_pool.append({"node": mi, "life": 0.0, "mat": mat})
		mi.set_meta("active", false)

func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var entry: Dictionary = _tracer_pool[_tracer_idx % _tracer_pool.size()]
	_tracer_idx += 1
	var mi: MeshInstance3D = entry.node
	var length := from.distance_to(to)
	if length < 0.05:
		return
	var mid := (from + to) * 0.5
	var dir := (to - from).normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.99:
		up = Vector3.RIGHT
	var basis := Basis.looking_at(dir, up)
	basis = basis.rotated(Vector3.RIGHT, deg_to_rad(90.0))
	mi.global_transform = Transform3D(basis, mid)
	mi.scale = Vector3(_weapon.tracer_width / 0.02, length, _weapon.tracer_width / 0.02)
	entry.mat.albedo_color = Color(_weapon.tracer_color.r, _weapon.tracer_color.g, _weapon.tracer_color.b, 0.85)
	entry.life = _weapon.tracer_life
	mi.visible = true
	mi.set_meta("active", true)

func _update_tracers(delta: float) -> void:
	for entry in _tracer_pool:
		if not entry.node.get_meta("active", false):
			continue
		entry.life -= delta
		if entry.life <= 0.0:
			entry.node.visible = false
			entry.node.set_meta("active", false)

func is_reloading() -> bool:
	return _reloading

func get_ammo() -> int:
	return _ammo_in_mag

func get_weapon() -> WeaponData:
	return _weapon
