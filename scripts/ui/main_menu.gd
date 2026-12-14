extends Control

@export var new_game_btn_path: NodePath = ^"Center/VBox/NewGame"
@export var continue_btn_path: NodePath = ^"Center/VBox/Continue"
@export var mp_btn_path: NodePath = ^"Center/VBox/Multiplayer"
@export var settings_btn_path: NodePath = ^"Center/VBox/Settings"
@export var quit_btn_path: NodePath = ^"Center/VBox/Quit"

const SETTINGS_SCENE := preload("res://scenes/ui/settings_menu.tscn")
const MP_SCENE := preload("res://scenes/ui/multiplayer_menu.tscn")

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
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
