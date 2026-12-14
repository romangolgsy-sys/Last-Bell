extends Interactable
class_name SchoolZone

## Зона входа в школу. E — войти. Внутри зона выхода.

@export var school_manager_path: NodePath = ^"/root/Main/SchoolManager"
@export var is_exit: bool = false

var _mgr: SchoolManager

func _ready() -> void:
	prompt = "Выйти" if is_exit else "Войти в школу"
	_mgr = get_node_or_null(school_manager_path) as SchoolManager
	interacted.connect(_on_interacted)

func _on_interacted(_player: Node3D) -> void:
	if _mgr == null:
		return
	if is_exit:
		_mgr.leave_school()
	else:
		_mgr.enter_school()
