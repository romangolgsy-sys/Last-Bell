extends Interactable
class_name DoorInteractable

## Дверь-заглушка. Пока просто открывает/закрывает куб-створку.
## Модель и анимацию руки добавим в конце.

@export var door_pivot_path: NodePath = ^"../DoorPivot"
@export var open_angle_deg: float = 95.0
@export var open_speed: float = 2.2

var _pivot: Node3D
var _is_open: bool = false
var _target_angle: float = 0.0
var _current_angle: float = 0.0

func _ready() -> void:
	_pivot = get_node_or_null(door_pivot_path) as Node3D
	interacted.connect(_on_interacted)

func _on_interacted(_player: Node3D) -> void:
	_is_open = not _is_open
	_target_angle = deg_to_rad(open_angle_deg) if _is_open else 0.0
	prompt = "Закрыть дверь" if _is_open else "Открыть дверь"

func _process(delta: float) -> void:
	if _pivot == null:
		return
	if not is_equal_approx(_current_angle, _target_angle):
		_current_angle = move_toward(_current_angle, _target_angle, open_speed * delta)
		_pivot.rotation.y = _current_angle
