extends Node
class_name SettingsManager

## Настройки игры. Сохраняет в user://settings.json. Автозагрузка.
## Звук (master/music/sfx), графика, разрешение, чувствительность.

const SETTINGS_PATH := "user://settings.json"

signal settings_changed()

var master_volume: float = 0.8
var music_volume: float = 0.6
var sfx_volume: float = 0.9
var graphics_quality: int = 1
var shadow_quality: int = 1
var fullscreen: bool = false
var mouse_sensitivity: float = 1.0
var show_subtitles: bool = true
var invert_y: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_apply_audio()

func _load() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	master_volume = clampf(float(d.get("master_volume", 0.8)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", 0.6)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.9)), 0.0, 1.0)
	graphics_quality = clampi(int(d.get("graphics_quality", 1)), 0, 2)
	shadow_quality = clampi(int(d.get("shadow_quality", 1)), 0, 2)
	fullscreen = bool(d.get("fullscreen", false))
	mouse_sensitivity = clampf(float(d.get("mouse_sensitivity", 1.0)), 0.1, 3.0)
	show_subtitles = bool(d.get("show_subtitles", true))
	invert_y = bool(d.get("invert_y", false))

func save_settings() -> void:
	var data := {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"graphics_quality": graphics_quality,
		"shadow_quality": shadow_quality,
		"fullscreen": fullscreen,
		"mouse_sensitivity": mouse_sensitivity,
		"show_subtitles": show_subtitles,
		"invert_y": invert_y
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	settings_changed.emit()

func apply_all() -> void:
	_apply_audio()
	_apply_graphics()
	settings_changed.emit()

func _apply_audio() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)

func _ensure_bus(name: String) -> void:
	if AudioServer.get_bus_index(name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, name)
		AudioServer.set_bus_send(idx, "Master")

func _set_bus_volume(name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))

func _apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(want_mode)
	var vp := get_viewport()
	if vp:
		match graphics_quality:
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			1:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			2:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	var sun := get_tree().root.find_child("Sun", true, false) as DirectionalLight3D
	if sun:
		match shadow_quality:
			0: sun.shadow_enabled = false
			1:
				sun.shadow_enabled = true
				sun.directional_shadow_max_distance = 50.0
			2:
				sun.shadow_enabled = true
				sun.directional_shadow_max_distance = 90.0
