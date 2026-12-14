extends Control

## Сцена настроек. Слайдеры громкости, выбор графики, полный экран, чувствительность.
## Сохраняет в SettingsManager.

signal closed()

@export var master_slider_path: NodePath = ^"Panel/VBox/MasterRow/MasterSlider"
@export var music_slider_path: NodePath = ^"Panel/VBox/MusicRow/MusicSlider"
@export var sfx_slider_path: NodePath = ^"Panel/VBox/SfxRow/SfxSlider"
@export var graphics_option_path: NodePath = ^"Panel/VBox/GraphicsRow/GraphicsOption"
@export var fullscreen_check_path: NodePath = ^"Panel/VBox/FullscreenCheck"
@export var sens_slider_path: NodePath = ^"Panel/VBox/SensRow/SensSlider"
@export var back_button_path: NodePath = ^"Panel/VBox/Back"

func _ready() -> void:
	var ms := get_node_or_null(master_slider_path) as HSlider
	if ms:
		ms.value = SettingsManager.master_volume * 100.0
		ms.value_changed.connect(_on_master)
	var mus := get_node_or_null(music_slider_path) as HSlider
	if mus:
		mus.value = SettingsManager.music_volume * 100.0
		mus.value_changed.connect(_on_music)
	var ss := get_node_or_null(sfx_slider_path) as HSlider
	if ss:
		ss.value = SettingsManager.sfx_volume * 100.0
		ss.value_changed.connect(_on_sfx)
	var go := get_node_or_null(graphics_option_path) as OptionButton
	if go:
		go.clear()
		go.add_item("Низкое")
		go.add_item("Среднее")
		go.add_item("Высокое")
		go.selected = SettingsManager.graphics_quality
		go.item_selected.connect(_on_graphics)
	var fc := get_node_or_null(fullscreen_check_path) as CheckBox
	if fc:
		fc.button_pressed = SettingsManager.fullscreen
		fc.toggled.connect(_on_fullscreen)
	var ssl := get_node_or_null(sens_slider_path) as HSlider
	if ssl:
		ssl.value = SettingsManager.mouse_sensitivity * 100.0
		ssl.value_changed.connect(_on_sens)
	var b := get_node_or_null(back_button_path) as Button
	if b:
		b.pressed.connect(_on_back)

func _on_master(v: float) -> void:
	SettingsManager.master_volume = clampf(v / 100.0, 0.0, 1.0)
	SettingsManager._apply_audio()
	SettingsManager.save_settings()

func _on_music(v: float) -> void:
	SettingsManager.music_volume = clampf(v / 100.0, 0.0, 1.0)
	SettingsManager._apply_audio()
	SettingsManager.save_settings()

func _on_sfx(v: float) -> void:
	SettingsManager.sfx_volume = clampf(v / 100.0, 0.0, 1.0)
	SettingsManager._apply_audio()
	SettingsManager.save_settings()

func _on_graphics(idx: int) -> void:
	SettingsManager.graphics_quality = clampi(idx, 0, 2)
	SettingsManager._apply_graphics()
	SettingsManager.save_settings()

func _on_fullscreen(pressed: bool) -> void:
	SettingsManager.fullscreen = pressed
	SettingsManager._apply_graphics()
	SettingsManager.save_settings()

func _on_sens(v: float) -> void:
	SettingsManager.mouse_sensitivity = clampf(v / 100.0, 0.1, 3.0)
	SettingsManager.save_settings()

func _on_back() -> void:
	closed.emit()
	queue_free()
