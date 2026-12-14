extends Node

## Экран загрузки с 4 анимированными картинками и полосой прогресса.
## Картинки — Sprite2D, смена по таймеру, плавное появление.

const MAIN_SCENE := "res://scenes/world/main.tscn"
const MIN_BOOT_TIME := 1.6
const IMAGE_SWITCH_TIME := 0.45
const TIPS := [
	"Совет: не забывай есть — голод тикает сам.",
	"Совет: полиция гаснет по таймеру, если залечь на дно.",
	"Совет: сон на кровати сохраняет игру.",
	"Совет: колесо оружия — Tab, время замедляется.",
	"Совет: заправка и СТО держат машину на ходу."
]

@onready var progress_bar: ProgressBar = get_node_or_null("CanvasLayer/ProgressBar")
@onready var status_label: Label = get_node_or_null("CanvasLayer/StatusLabel")
@onready var tip_label: Label = get_node_or_null("CanvasLayer/TipLabel")
@onready var image_a: TextureRect = get_node_or_null("CanvasLayer/Slide/ImageA")
@onready var image_b: TextureRect = get_node_or_null("CanvasLayer/Slide/ImageB")
@onready var image_c: TextureRect = get_node_or_null("CanvasLayer/Slide/ImageC")
@onready var image_d: TextureRect = get_node_or_null("CanvasLayer/Slide/ImageD")

var _elapsed: float = 0.0
var _scene_path: String = MAIN_SCENE
var _images: Array = []
var _img_idx: int = 0
var _img_timer: float = 0.0
var _fade_tween: Tween

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if status_label:
		status_label.text = "Загрузка..."
	if tip_label:
		tip_label.text = TIPS[randi() % TIPS.size()]
	_images = [image_a, image_b, image_c, image_d]
	_show_image(0)
	ResourceLoader.load_threaded_request(_scene_path)

func _show_image(idx: int) -> void:
	for i in _images.size():
		var img = _images[i]
		if img:
			img.modulate.a = 1.0 if i == idx else 0.0
	_img_idx = idx

func _process(delta: float) -> void:
	_elapsed += delta
	_img_timer += delta
	if _img_timer >= IMAGE_SWITCH_TIME:
		_img_timer = 0.0
		_img_idx = (_img_idx + 1) % max(1, _images.size())
		_show_image(_img_idx)
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_scene_path, progress)
	var p := 0.0
	if progress.size() > 0:
		p = float(progress[0])
	if progress_bar:
		progress_bar.value = clampf(p * 100.0, 0.0, 100.0)
	if status == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= MIN_BOOT_TIME:
		if progress_bar:
			progress_bar.value = 100.0
		var packed := ResourceLoader.load_threaded_get(_scene_path) as PackedScene
		if packed:
			get_tree().change_scene_to_packed(packed)
