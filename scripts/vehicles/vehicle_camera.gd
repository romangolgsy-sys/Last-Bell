extends Node
class_name VehicleCamera

@export var vehicle: Vehicle
@export var player_path: NodePath = ^"../../.."

var _player_cam: Camera3D
var _vehicle_cam: Camera3D
var _player_controller: CharacterBody3D

func _ready() -> void:
	if vehicle == null:
		return
	vehicle.entered.connect(_on_entered)
	vehicle.exited.connect(_on_exited)
	_vehicle_cam = vehicle.get_node_or_null("VehicleCamera3D") as Camera3D
	if _vehicle_cam == null:
		_vehicle_cam = Camera3D.new()
		_vehicle_cam.name = "VehicleCamera3D"
		var bsize: Vector3 = vehicle.data.body_size if vehicle.data else Vector3(1.9, 1.2, 4.2)
		_vehicle_cam.position = Vector3(0.0, bsize.y + 1.2, -bsize.z * 1.3)
		_vehicle_cam.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
		_vehicle_cam.fov = 70.0
		_vehicle_cam.current = false
		vehicle.add_child(_vehicle_cam)

func _on_entered(player: Node3D) -> void:
	_player_controller = player as CharacterBody3D
	_player_cam = player.get_node_or_null("Head/CameraRig/SpringArm3D/Camera3D") as Camera3D
	if _player_controller:
		_player_controller.set_physics_process(false)
		_player_controller.collision_layer = 0
		_player_controller.collision_mask = 0
		var shape := _player_controller.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if shape:
			shape.disabled = true
		var seat := vehicle.driver_seat_offset if vehicle.data == null else vehicle.data.seat_offset
		_player_controller.global_position = vehicle.global_position + vehicle.global_transform.basis * seat
	if _player_cam:
		_player_cam.current = false
	if _vehicle_cam:
		_vehicle_cam.current = true

func _on_exited(player: Node3D) -> void:
	if _player_controller:
		_player_controller.set_physics_process(true)
		_player_controller.collision_layer = 2
		_player_controller.collision_mask = 1
		var shape := _player_controller.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if shape:
			shape.disabled = false
		var bsize: Vector3 = vehicle.data.body_size if vehicle.data else Vector3(1.9, 1.2, 4.2)
		_player_controller.global_position = vehicle.global_position + vehicle.global_transform.basis * Vector3(bsize.x + 0.5, 0.2, 0.0)
		_player_controller.velocity = Vector3.ZERO
	if _vehicle_cam:
		_vehicle_cam.current = false
	if _player_cam:
		_player_cam.current = true
	_player_controller = null
