extends Node
class_name VehicleCamera

## Переключает камеру игрока на вид из машины.
## Слушает Vehicle.entered / exited. Камера — child машины.

@export var vehicle: Vehicle
@export var player_path: NodePath = ^"../../.."

var _player_cam: Camera3D
var _vehicle_cam: Camera3D
var _player_head: Node3D
var _player_controller: Node

func _ready() -> void:
	if vehicle == null:
		return
	vehicle.entered.connect(_on_entered)
	vehicle.exited.connect(_on_exited)
	_vehicle_cam = vehicle.get_node_or_null("VehicleCamera3D") as Camera3D
	if _vehicle_cam == null:
		_vehicle_cam = Camera3D.new()
		_vehicle_cam.name = "VehicleCamera3D"
		_vehicle_cam.position = Vector3(0.0, 2.2, -5.5)
		_vehicle_cam.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
		_vehicle_cam.fov = 70.0
		_vehicle_cam.current = false
		vehicle.add_child(_vehicle_cam)

func _on_entered(player: Node3D) -> void:
	_player_controller = player
	_player_head = player.get_node_or_null("Head") as Node3D
	_player_cam = player.get_node_or_null("Head/CameraRig/SpringArm3D/Camera3D") as Camera3D
	if _player_controller and _player_controller is CharacterBody3D:
		_player_controller.set_physics_process(false)
		_player_controller.collision_layer = 0
		_player_controller.collision_mask = 0
		var shape := _player_controller.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if shape:
			shape.disabled = true
	if _player_cam:
		_player_cam.current = false
	if _vehicle_cam:
		_vehicle_cam.current = true
	var seat_pos := vehicle.global_position + vehicle.global_transform.basis * vehicle.driver_seat_offset
	if _player_controller:
		_player_controller.global_position = seat_pos

func _on_exited(player: Node3D) -> void:
	if _player_controller and _player_controller is CharacterBody3D:
		_player_controller.set_physics_process(true)
		_player_controller.collision_layer = 2
		_player_controller.collision_mask = 1
		var shape := _player_controller.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if shape:
			shape.disabled = false
	var exit_pos := vehicle.global_position + vehicle.global_transform.basis * Vector3(1.6, 0.1, 0.0)
	if _player_controller:
		_player_controller.global_position = exit_pos
		_player_controller.velocity = Vector3.ZERO
	if _vehicle_cam:
		_vehicle_cam.current = false
	if _player_cam:
		_player_cam.current = true
	_player_controller = null
