extends Control

## Подсказка «[E] Открыть дверь» и полоса удержания.
## Висит на HUD. Слушает InteractDetector через игрока.

@export var prompt_label_path: NodePath = ^"PromptLabel"
@export var progress_bar_path: NodePath = ^"ProgressBar"

var _label: Label
var _bar: ProgressBar
var _detector: InteractDetector

func _ready() -> void:
	_label = get_node_or_null(prompt_label_path) as Label
	_bar = get_node_or_null(progress_bar_path) as ProgressBar
	if _label:
		_label.visible = false
	if _bar:
		_bar.visible = false

func bind_detector(det: InteractDetector) -> void:
	if _detector and _detector.target_changed.is_connected(_on_target):
		_detector.target_changed.disconnect(_on_target)
	_detector = det
	if _detector:
		_detector.target_changed.connect(_on_target)

func _on_target(target: Interactable) -> void:
	if target == null:
		if _label: _label.visible = false
		if _bar: _bar.visible = false
		return
	if _label:
		_label.text = "[E]  " + target.prompt
		_label.visible = true
	if _bar:
		_bar.visible = target.hold_seconds > 0.0

func _process(_delta: float) -> void:
	if _bar and _bar.visible and _detector:
		_bar.value = _detector.get_progress() * 100.0
