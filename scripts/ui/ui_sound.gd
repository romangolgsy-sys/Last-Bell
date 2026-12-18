extends Node
class_name UISound

## Глобальные звуки UI: наведение и клик по кнопкам. Автозагрузка или на Main.
## Подключается к дереву и ловит hover/pressed у всех Button.

@export var click_sound_path: String = "res://assets/audio/sfx/ui_click.wav"
@export var hover_sound_path: String = "res://assets/audio/sfx/ui_hover.wav"
@export var click_db: float = -4.0
@export var hover_db: float = -12.0

var _click_stream: AudioStream
var _hover_stream: AudioStream
var _click_player: AudioPlayer
var _hover_player: AudioPlayer

func _ready() -> void:
	if ResourceLoader.exists(click_sound_path):
		_click_stream = load(click_sound_path) as AudioStream
	if ResourceLoader.exists(hover_sound_path):
		_hover_stream = load(hover_sound_path) as AudioStream
	_click_player = _make_player()
	_hover_player = _make_player()
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_hook_all")

func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	add_child(p)
	return p

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node as BaseButton)

func _hook_all() -> void:
	_hook_recursive(get_tree().root)

func _hook_recursive(root: Node) -> void:
	if root is BaseButton:
		_hook_button(root as BaseButton)
	for c in root.get_children():
		_hook_recursive(c)

func _hook_button(btn: BaseButton) -> void:
	if not btn.pressed.is_connected(_on_pressed):
		btn.pressed.connect(_on_pressed)
	if not btn.mouse_entered.is_connected(_on_hover):
		btn.mouse_entered.connect(_on_hover)

func _on_pressed() -> void:
	if _click_stream and _click_player:
		_click_player.stream = _click_stream
		_click_player.volume_db = click_db
		_click_player.play()

func _on_hover() -> void:
	if _hover_stream and _hover_player:
		_hover_player.stream = _hover_stream
		_hover_player.volume_db = hover_db
		_hover_player.play()
