extends Node
class_name WeaponHolder

## Стрельба из активного оружия. Слушает Inventory, спавнит трассеры из пула.
## Пул трассеров — Node3D-менеджер, переиспользует меши.

signal fired(hit_position: Vector3, hit: bool)

@export var camera_path: NodePath = ^"../Head/CameraRig/SpringArm3D/Camera3D"
@export var player_path: NodePath = ^"../.."
@export var tracer_pool_size: int = 32
@export var fire_mask: int = 1  # мир + тела (StaticBody, RigidBody)
@export var hitscan_mask: int = 1 | 2

var _camera: Camera3D
var _inventory: Inventory
var _player: Node3D
var _weapon: WeaponData = null
var _cooldown: float = 0.0
var _space: PhysicsDirectSpaceState3D
var _tracer_pool: Array = []
var _tracer_idx: int = 0

func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	_player = get_node_or_null(player_path) as Node3D
	if _player:
		_inventory = _player.get_node_or_null("Inventory") as Inventory
	if _inventory:
		_inventory.active_changed.connect(_on_active_changed)
		_inventory.changed.connect(_refresh)
	_build_tracer_pool()
	_refresh()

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
		_weapon = data
	else:
		_weapon = null

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	_update_tracers(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_try_fire()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			# перезарядка — пока заглушка, в планах магазины
			pass

func _try_fire() -> void:
	if _weapon == null or _camera == null or _cooldown > 0.0:
		return
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return
	_cooldown = 1.0 / maxf(0.01, _weapon.fire_rate_rps)
	_fire_hitscan()

func _fire_hitscan() -> void:
	_space = get_viewport().world_3d.direct_space_state
	var from := _camera.global_position
	var dir := -_camera.global_transform.basis.z
	dir = _apply_spread(dir, _weapon.spread_deg)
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
			col.apply_damage(_weapon.damage, dir, hit.position)
	_spawn_tracer(from, end_point)
	if _player and _player.has_method("apply_recoil"):
		_player.apply_recoil(_weapon.recoil_kick, _weapon.recoil_pitch_deg)
	fired.emit(end_point, did_hit)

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
