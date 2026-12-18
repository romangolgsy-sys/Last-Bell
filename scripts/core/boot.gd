extends Node

const MAIN_SCENE := "res://scenes/world/main.tscn"
const MIN_BOOT_TIME := 4.5
const HOLD_TIME := 2.6
const FADE_TIME := 1.1
const IMAGE_PATHS := [
	"res://assets/loading/slide1.png",
	"res://assets/loading/slide2.png",
	"res://assets/loading/slide3.png",
	"res://assets/loading/slide4.png"
]
const TIPS := [
	"Совет: не забывай есть — голод тикает сам.",
	"Совет: полиция гаснет по таймеру, если залечь на дно.",
	"Совет: сон на кровати сохраняет игру.",
	"Совет: колесо оружия — Tab, время замедляется.",
	"Совет: заправка и СТО держат машину на ходу.",
	"Совет: в подъезде лифт возит по этажам."
]

@onready var progress_bar: ProgressBar = get_node_or_null("CanvasLayer/ProgressBar")
@onready var status_label: Label = get_node_or_null("CanvasLayer/StatusLabel")
@onready var tip_label: Label = get_node_or_null("CanvasLayer/TipLabel")
@onready var images_root: Control = get_node_or_null("CanvasLayer/Slide")

var _elapsed: float = 0.0
var _images: Array = []
var _idx: int = 0
var _slide_timer: float = 0.0
var _scene_path: String = MAIN_SCENE
var _loading_done: bool = false
var _busy: bool = false
var _zoom_tween: Tween

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if status_label:
		status_label.text = "Загрузка..."
	if tip_label:
		tip_label.text = TIPS[randi() % TIPS.size()]
	_collect_images()
	if _images.size() > 0:
		_start_slide(0)
	else:
		_loading_done = true
	ResourceLoader.load_threaded_request(_scene_path)

func _collect_images() -> void:
	_images.clear()
	if images_root == null:
		return
	var nodes: Array = []
	for c in images_root.get_children():
		if c is TextureRect:
			nodes.append(c)
	var count := min(nodes.size(), IMAGE_PATHS.size())
	for i in count:
		var img: TextureRect = nodes[i]
		var path: String = IMAGE_PATHS[i]
		img.modulate.a = 0.0
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex:
				img.texture = tex
				img.visible = true
				_images.append(img)
		img.pivot_offset = img.size * 0.5

func _start_slide(index: int) -> void:
	if _images.is_empty():
		return
	_idx = index
	var img: TextureRect = _images[_idx]
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	for i in _images.size():
		var other: TextureRect = _images[i]
		if i != _idx:
			var t_old := create_tween()
			t_old.tween_property(other, "modulate:a", 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
	img.modulate.a = 0.0
	img.scale = Vector2(1.12, 1.12)
	img.position = Vector2(-40, -20)
	var t_in := create_tween()
	t_in.tween_property(img, "modulate:a", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
	_zoom_tween = create_tween()
	_zoom_tween.set_parallel(true)
	_zoom_tween.tween_property(img, "scale", Vector2(1.0, 1.0), HOLD_TIME + FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(img, "position", Vector2(20, 10), HOLD_TIME + FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_slide_timer = HOLD_TIME

func _process(delta: float) -> void:
	_elapsed += delta
	if not _loading_done:
		var progress: Array = []
		var status := ResourceLoader.load_threaded_get_status(_scene_path, progress)
		var p := 0.0
		if progress.size() > 0:
			p = float(progress[0])
		if progress_bar:
			progress_bar.value = clampf(p * 100.0, 0.0, 100.0)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_loading_done = true
	if _loading_done and _elapsed >= MIN_BOOT_TIME and not _busy:
		_finish_boot()
		return
	if _images.size() > 1 and not _busy:
		_slide_timer -= delta
		if _slide_timer <= 0.0:
			_start_slide((_idx + 1) % _images.size())

func _finish_boot() -> void:
	_busy = true
	if progress_bar:
		progress_bar.value = 100.0
	if status_label:
		status_label.text = "Готово"
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 99
	add_child(fade_layer)
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.mouse_filter = 2
	fade_layer.add_child(rect)
	var t := create_tween()
	t.tween_property(rect, "color:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	await t.finished
	var packed := ResourceLoader.load_threaded_get(_scene_path) as PackedScene
	if packed:
		get_tree().change_scene_to_packed(packed)
	else:
		_busy = false
