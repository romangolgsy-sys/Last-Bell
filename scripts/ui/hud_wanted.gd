extends Control
class_name HudWanted

@export var stars_root_path: NodePath = ^"Stars"
@export var timer_label_path: NodePath = ^"TimerLabel"
@export var star_size: Vector2 = Vector2(28, 28)
@export var spacing: float = 4.0

var _stars: Array = []
var _timer_label: Label

func _ready() -> void:
	_timer_label = get_node_or_null(timer_label_path) as Label
	_build_stars()
	Game.wanted_changed.connect(_on_wanted)
	_on_wanted(Game.wanted_level)

func _build_stars() -> void:
	var root := get_node_or_null(stars_root_path)
	if root == null:
		return
	for c in root.get_children():
		c.queue_free()
	_stars.clear()
	for i in 6:
		var p := ColorRect.new()
		p.custom_minimum_size = star_size
		p.position = Vector2(i * (star_size.x + spacing), 0)
		p.color = Color(0.15, 0.15, 0.18, 0.6)
		p.size = star_size
		root.add_child(p)
		_stars.append(p)

func _on_wanted(level: int) -> void:
	for i in _stars.size():
		_stars[i].color = Color(1.0, 0.82, 0.2, 1.0) if i < level else Color(0.15, 0.15, 0.18, 0.6)
	if _timer_label:
		_timer_label.visible = level > 0

func _process(_delta: float) -> void:
	if Game.wanted_level <= 0 or _timer_label == null:
		return
	var interval := 60.0 * (1.0 + float(Game.wanted_level) * 0.5)
	var left := maxf(0.0, interval - Game.wanted_decay_acc)
	_timer_label.text = "%.0f сек" % left
