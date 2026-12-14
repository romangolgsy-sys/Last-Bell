extends Node
class_name ConditionGate

## Гейт: слушает Interactable.interaction_blocked и показывает причину в HUD.
## Вешается на Main. Просто пробрасывает причину в UI.

@export var hud_message_label_path: NodePath

var _label: Label
var _timer: float = 0.0

func _ready() -> void:
	_label = get_node_or_null(hud_message_label_path) as Label
	if _label:
		_label.visible = false
	_scan_interactables(get_tree().root)

func _scan_interactables(root: Node) -> void:
	for c in root.get_children():
		if c is Interactable:
			(c as Interactable).interaction_blocked.connect(_on_blocked)
		_scan_interactables(c)

func _on_blocked(_player: Node3D, reason: String) -> void:
	if _label == null:
		return
	_label.text = reason
	_label.visible = true
	_timer = 2.5

func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0 and _label:
			_label.visible = false
