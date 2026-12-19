extends Control

const SETTINGS_SCENE := preload("res://scenes/ui/settings_menu.tscn")
const MP_SCENE := preload("res://scenes/ui/multiplayer_menu.tscn")
const BG_CANDIDATES := [
	"res://assets/loading/slide1.png",
	"res://assets/loading/slide1.jpg",
	"res://assets/loading/slide1.jpeg",
	"res://assets/loading/slide1.webp"
]

var _title: Label
var _bg_image: TextureRect
var _time: float = 0.0
var _bg_tween: Tween

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_title = find_child("Title", true, false) as Label
	_bg_image = find_child("BgImage", true, false) as TextureRect
	_setup_background()
	_wire_buttons()

func _setup_background() -> void:
	if _bg_image == null:
		return
	var tex := _load_first_texture(BG_CANDIDATES)
	if tex:
		_bg_image.texture = tex
		_bg_image.visible = true
		_bg_image.modulate = Color(1, 1, 1, 1)
		_bg_image.pivot_offset = _bg_image.size * 0.5
		_start_bg_motion()
	else:
		_bg_image.visible = false

func _load_first_texture(paths: Array) -> Texture2D:
	for p in paths:
		if ResourceLoader.exists(p):
			var t := load(p) as Texture2D
			if t:
				return t
		if FileAccess.file_exists(p):
			var img := Image.load_from_file(ProjectSettings.globalize_path(p))
			if img:
				return ImageTexture.create_from_image(img)
	return null

func _start_bg_motion() -> void:
	if _bg_image == null:
		return
	_bg_image.scale = Vector2(1.0, 1.0)
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()
	_bg_tween = create_tween().set_loops()
	_bg_tween.tween_property(_bg_image, "scale", Vector2(1.06, 1.06), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(_bg_image, "scale", Vector2(1.0, 1.0), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _wire_buttons() -> void:
	var ng := find_child("NewGame", true, false) as Button
	if ng:
		ng.disabled = false
		ng.mouse_filter = Control.MOUSE_FILTER_STOP
		ng.pressed.connect(_new_game)
	var cont := find_child("Continue", true, false) as Button
	if cont:
		cont.mouse_filter = Control.MOUSE_FILTER_STOP
		cont.pressed.connect(_continue)
		cont.disabled = not SaveManager.has_save()
	var mp := find_child("Multiplayer", true, false) as Button
	if mp:
		mp.disabled = false
		mp.mouse_filter = Control.MOUSE_FILTER_STOP
		mp.pressed.connect(_multiplayer)
	var st := find_child("Settings", true, false) as Button
	if st:
		st.disabled = false
		st.mouse_filter = Control.MOUSE_FILTER_STOP
		st.pressed.connect(_settings)
	var q := find_child("Quit", true, false) as Button
	if q:
		q.disabled = false
		q.mouse_filter = Control.MOUSE_FILTER_STOP
		q.pressed.connect(_quit)
	for b in [ng, cont, mp, st, q]:
		if b is Button:
			b.modulate = Color(1, 1, 1, 1)

func _process(delta: float) -> void:
	_time += delta
	if _title:
		var pulse := 1.0 + sin(_time * 1.8) * 0.015
		_title.scale = Vector2(pulse, pulse)

func _new_game() -> void:
	Game.reset_for_new_game()
	TimeManager.time_of_day = 8.0 * 3600.0
	TimeManager.day_counter = 0
	SceneRouter.go_to("res://scenes/boot/boot.tscn")

func _continue() -> void:
	if SaveManager.load_game():
		SceneRouter.go_to("res://scenes/boot/boot.tscn")

func _multiplayer() -> void:
	var inst := MP_SCENE.instantiate()
	add_child(inst)

func _settings() -> void:
	var inst := SETTINGS_SCENE.instantiate()
	add_child(inst)

func _quit() -> void:
	get_tree().quit()
