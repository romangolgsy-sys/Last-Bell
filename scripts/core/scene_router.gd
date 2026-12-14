extends Node
## Переходы сцен с затемнением, стеком и отложенной загрузкой.

signal scene_changed(scene_path: String)
signal transition_started(scene_path: String)

const FADE_TIME := 0.35

var current_scene_path: String = ""
var spawn_point_name: String = ""
var _fade_rect: ColorRect
var _fade_layer: CanvasLayer
var _busy: bool = false
var _history: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.anchor_right = 1.0
	_fade_rect.anchor_bottom = 1.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)

func go_to(scene_path: String, spawn: String = "") -> void:
	if _busy:
		return
	_busy = true
	spawn_point_name = spawn
	transition_started.emit(scene_path)
	await _fade(1.0)
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneRouter: не удалось загрузить " + scene_path)
		_busy = false
		await _fade(0.0)
		return
	await get_tree().process_frame
	if current_scene_path != "":
		_history.append(current_scene_path)
	current_scene_path = scene_path
	scene_changed.emit(scene_path)
	await _fade(0.0)
	_busy = false

func go_back() -> void:
	if _history.is_empty():
		return
	var prev: String = _history.pop_back()
	go_to(prev)

func go_to_main_menu() -> void:
	_history.clear()
	go_to("res://scenes/ui/main_menu.tscn")

func _fade(target_alpha: float) -> void:
	var t := create_tween()
	t.tween_property(_fade_rect, "color:a", target_alpha, FADE_TIME)
	await t.finished

func is_busy() -> bool:
	return _busy
