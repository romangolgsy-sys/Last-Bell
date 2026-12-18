extends Node

const MAIN_SCENE := "res://scenes/world/main.tscn"
const MIN_BOOT_TIME := 1.8
const IMAGE_SWITCH_TIME := 0.9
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
var _img_timer: float = 0.0
var _img_idx: int = 0
var _images: Array = []
var _scene_path: String = MAIN_SCENE

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if status_label:
		status_label.text = "Загрузка..."
	if tip_label:
		tip_label.text = TIPS[randi() % TIPS.size()]
	if images_root:
		for c in images_root.get_children():
			if c is TextureRect:
				_images.append(c)
	_show_image(0)
	ResourceLoader.load_threaded_request(_scene_path)

func _show_image(idx: int) -> void:
	for i in _images.size():
		var img: TextureRect = _images[i]
		img.modulate.a = 1.0 if i == idx else 0.0
	_img_idx = idx

func _process(delta: float) -> void:
	_elapsed += delta
	_img_timer += delta
	if _img_timer >= IMAGE_SWITCH_TIME and _images.size() > 1:
		_img_timer = 0.0
		_img_idx = (_img_idx + 1) % _images.size()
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
