extends Control

@export var new_game_btn_path: NodePath = ^"Center/VBox/NewGame"
@export var continue_btn_path: NodePath = ^"Center/VBox/Continue"
@export var mp_btn_path: NodePath = ^"Center/VBox/Multiplayer"
@export var settings_btn_path: NodePath = ^"Center/VBox/Settings"
@export var quit_btn_path: NodePath = ^"Center/VBox/Quit"
@export var title_path: NodePath = ^"Center/Title"
@export var bg_path: NodePath = ^"Background"
@export var bg_image_path: NodePath = ^"BgImage"
@export var bg_texture_path: String = "res://assets/loading/slide1.png"
@export var bg_zoom_amount: float = 0.06
@export var bg_zoom_time: float = 18.0

const SETTINGS_SCENE := preload("res://scenes/ui/settings_menu.tscn")
const MP_SCENE := preload("res://scenes/ui/multiplayer_menu.tscn")

var _title: Label
var _bg: ColorRect
var _bg_image: TextureRect
var _time: float = 0.0
var _buttons: Array = []
var _bg_tween: Tween

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_title = get_node_or_null(title_path) as Label
	_bg = get_node_or_null(bg_path) as ColorRect
	_bg_image = get_node_or_null(bg_image_path) as TextureRect
	_setup_background()
	_wire_buttons()
	_animate_intro()

func _setup_background() -> void:
	if _bg_image == null:
		return
	if ResourceLoader.exists(bg_texture_path):
		_bg_image.texture = load(bg_texture_path) as Texture2D
		_bg_image.visible = true
		_bg_image.modulate = Color(1, 1, 1, 1)
		_bg_image.pivot_offset = _bg_image.size * 0.5
		_start_bg_motion()
	else:
		_bg_image.visible = false

func _start_bg_motion() -> void:
	if _bg_image == null:
		return
	_bg_image.scale = Vector2(1.0, 1.0)
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()
	_bg_tween = create_tween().set_loops()
	_bg_tween.tween_property(_bg_image, "scale", Vector2(1.0 + bg_zoom_amount, 1.0 + bg_zoom_amount), bg_zoom_time * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(_bg_image, "scale", Vector2(1.0, 1.0), bg_zoom_time * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _wire_buttons() -> void:
	var ng := get_node_or_null(new_game_btn_path) as Button
	if ng:
		ng.pressed.connect(_new_game)
	var cont := get_node_or_null(continue_btn_path) as Button
	if cont:
		cont.pressed.connect(_continue)
		cont.disabled = not SaveManager.has_save()
	var mp := get_node_or_null(mp_btn_path) as Button
	if mp:
		mp.pressed.connect(_multiplayer)
	var st := get_node_or_null(settings_btn_path) as Button
	if st:
		st.pressed.connect(_settings)
	var q := get_node_or_null(quit_btn_path) as Button
	if q:
		q.pressed.connect(_quit)
	_buttons = [ng, cont, mp, st, q]
	for b in _buttons:
		if b == null:
			continue
		b.modulate = Color(1, 1, 1, 0)
		b.pivot_offset = b.size * 0.5
		b.mouse_entered.connect(_on_btn_hover.bind(b))
		b.mouse_exited.connect(_on_btn_unhover.bind(b))

func _animate_intro() -> void:
	if _title:
		_title.modulate = Color(1, 1, 1, 0)
		_title.scale = Vector2(0.85, 0.85)
		_title.pivot_offset = _title.size * 0.5
	var t := create_tween()
	t.set_parallel(true)
	if _title:
		t.tween_property(_title, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
		t.tween_property(_title, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _buttons.size():
		var b = _buttons[i]
		if b == null:
			continue
		var delay := 0.25 + i * 0.12
		t.tween_property(b, "modulate:a", 1.0, 0.35).set_delay(delay)

func _on_btn_hover(b: Button) -> void:
	var t := create_tween()
	t.tween_property(b, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_SINE)
	b.modulate = Color(1.0, 0.95, 0.8, 1.0)

func _on_btn_unhover(b: Button) -> void:
	var t := create_tween()
	t.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)
	b.modulate = Color(1, 1, 1, 1)

func _process(delta: float) -> void:
	_time += delta
	if _title:
		var pulse := 1.0 + sin(_time * 1.8) * 0.015
		_title.scale = Vector2(pulse, pulse)
	if _bg and (_bg_image == null or not _bg_image.visible):
		var c := Color(0.05, 0.07, 0.12)
		c.r += 0.02 + sin(_time * 0.6) * 0.015
		c.g += 0.03 + sin(_time * 0.4 + 1.0) * 0.02
		c.b += 0.06 + sin(_time * 0.5 + 2.0) * 0.03
		_bg.color = c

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
