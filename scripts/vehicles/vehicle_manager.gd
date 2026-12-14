extends Node
class_name VehicleManager

## Держит список машин, регистрирует их в группе, связывает HUD.
## Вешается на Main.

@export var hud_vehicle_path: NodePath
var _hud: HudVehicle = null

func _ready() -> void:
	_hud = get_node_or_null(hud_vehicle_path) as HudVehicle
	_register_existing()

func _register_existing() -> void:
	for v in get_tree().get_nodes_in_group("vehicle"):
		_register_vehicle(v as Vehicle)

func _register_vehicle(v: Vehicle) -> void:
	if v == null:
		return
	if not v.is_in_group("vehicle"):
		v.add_to_group("vehicle")
	if _hud:
		_hud.bind_vehicle(v)
	v.entered.connect(_on_vehicle_entered)
	v.exited.connect(_on_vehicle_exited)

func _on_vehicle_entered(player: Node3D) -> void:
	var v := get_tree().get_first_node_in_group("vehicle")
	player.add_to_group("vehicle_driver")
	var seat := _find_vehicle_of(player)
	if seat:
		seat.add_to_group("vehicle_driver")

func _on_vehicle_exited(player: Node3D) -> void:
	player.remove_from_group("vehicle_driver")

func _find_vehicle_of(_player: Node3D) -> Vehicle:
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v is Vehicle and (v as Vehicle).driver != null:
			return v as Vehicle
	return null
