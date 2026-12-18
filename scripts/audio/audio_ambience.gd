extends Node
class_name AudioAmbience

## Фоновая атмосфера и музыка: город, ветер, дождь, музыка в меню.
## Лупы грузятся по путям, плавно затухают при смене погоды/сцены.

@export var city_loop_path: String = "res://assets/audio/sfx/city_ambience.wav"
@export var wind_loop_path: String = "res://assets/audio/sfx/wind_loop.wav"
@export var rain_loop_path: String = "res://assets/audio/sfx/rain_loop.wav"
@export var menu_music_path: String = "res://assets/audio/music/menu_music.ogg"
@export var city_db: float = -14.0
@export var wind_db: float = -18.0
@export var rain_db: float = -12.0
@export var menu_db: float = -10.0

var _city: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _menu: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_city = _make_loop(city_loop_path, city_db, "Ambience")
	_wind = _make_loop(wind_loop_path, wind_db, "Ambience")
	_rain = _make_loop(rain_loop_path, rain_db, "SFX")
	_menu = _make_loop(menu_music_path, menu_db, "Music")
	TimeManager.weather_changed.connect(_on_weather)
	SceneRouter.scene_changed.connect(_on_scene_changed)
	_on_weather(TimeManager.current_weather)
	_on_scene_changed(SceneRouter.current_scene_path)

func _make_loop(path: String, db: float, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = db
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStream
		if s:
			if s is AudioStreamWAV:
				(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			elif s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			p.stream = s
	add_child(p)
	return p

func _on_weather(w: String) -> void:
	_set_playing(_rain, w == "rain")
	_set_playing(_city, true)
	_set_playing(_wind, w == "fog" or w == "snow" or w == "rain")

func _on_scene_changed(path: String) -> void:
	var in_menu := path.find("main_menu") >= 0
	_set_playing(_menu, in_menu)
	if in_menu:
		_set_playing(_city, false)
		_set_playing(_wind, false)
		_set_playing(_rain, false)
	else:
		_on_weather(TimeManager.current_weather)

func _set_playing(p: AudioStreamPlayer, on: bool) -> void:
	if p == null or p.stream == null:
		return
	if on:
		if not p.playing:
			p.play()
	else:
		if p.playing:
			p.stop()
