extends Interactable
class_name RobberyPoint

## Точка ограбления. E — начать взлом с таймером.
## Типы: apartment, bank, jewelry. Для apartment нужна отмычка (item_id = "lockpick").

@export var kind: String = "apartment"
@export var requires_lockpick: bool = false
@export var alarm_light_path: NodePath
@export var glass_windows: Array = []

var _alarm_on: bool = false
var _alarm_light: OmniLight3D
var _mgr: RobberyManager

func _ready() -> void:
	prompt = _make_prompt()
	if requires_lockpick:
		requires_item_id = "lockpick"
		blocked_prompt = "Нужна отмычка"
	interacted.connect(_on_interacted)
	_mgr = get_tree().root.find_child("RobberyManager", true, false) as RobberyManager
	_alarm_light = get_node_or_null(alarm_light_path) as OmniLight3D
	if _alarm_light:
		_alarm_light.visible = false

func _make_prompt() -> String:
	match kind:
		"apartment": return "Взломать квартиру"
		"bank": return "Ограбить банк"
		"jewelry": return "Ограбить ювелирку"
	return "Ограбить"

func _on_interacted(player: Node3D) -> void:
	if _mgr == null:
		_mgr = get_tree().root.find_child("RobberyManager", true, false) as RobberyManager
	if _mgr == null:
		return
	_mgr.start_robbery(kind, self, player)

func trigger_alarm() -> void:
	_alarm_on = true
	if _alarm_light:
		_alarm_light.visible = true
	if _mgr:
		_mgr._try_trigger_alarm()
