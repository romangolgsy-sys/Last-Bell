extends Control

## Меню мультиплеера: создать комнату, скопировать код, присоединиться,
## статус, отключиться. Комнаты до 4 игроков, код 6 цифр.

@export var net_manager_path: NodePath = ^"../../NetManager"
@export var create_button_path: NodePath = ^"Panel/VBox/Create"
@export var copy_button_path: NodePath = ^"Panel/VBox/Copy"
@export var code_input_path: NodePath = ^"Panel/VBox/CodeInput"
@export var join_button_path: NodePath = ^"Panel/VBox/Join"
@export var leave_button_path: NodePath = ^"Panel/VBox/Leave"
@export var status_label_path: NodePath = ^"Panel/VBox/Status"
@export var code_label_path: NodePath = ^"Panel/VBox/RoomCode"

var _nm: NetManager
var _status: Label
var _code_label: Label
var _code_input: LineEdit
var _join_btn: Button
var _create_btn: Button
var _leave_btn: Button
var _copy_btn: Button
var _players_label: Label

func _ready() -> void:
	_nm = get_node_or_null(net_manager_path) as NetManager
	if _nm == null:
		_nm = get_tree().root.find_child("NetManager", true, false) as NetManager
	_status = get_node_or_null(status_label_path) as Label
	_code_label = get_node_or_null(code_label_path) as Label
	_code_input = get_node_or_null(code_input_path) as LineEdit
	_join_btn = get_node_or_null(join_button_path) as Button
	_create_btn = get_node_or_null(create_button_path) as Button
	_leave_btn = get_node_or_null(leave_button_path) as Button
	_copy_btn = get_node_or_null(copy_button_path) as Button
	if _create_btn:
		_create_btn.pressed.connect(_on_create)
	if _join_btn:
		_join_btn.pressed.connect(_on_join)
	if _leave_btn:
		_leave_btn.pressed.connect(_on_leave)
		_leave_btn.visible = false
	if _copy_btn:
		_copy_btn.pressed.connect(_on_copy)
		_copy_btn.visible = false
	_players_label = Label.new()
	_players_label.position = Vector2(20, 180)
	_players_label.size = Vector2(400, 40)
	_players_label.add_theme_font_size_override("font_size", 16)
	add_child(_players_label)
	if _nm:
		_nm.room_created.connect(_on_room_created)
		_nm.room_joined.connect(_on_room_joined)
		_nm.room_failed.connect(_on_room_failed)
		_nm.peer_connected.connect(_on_peer_connected)
		_nm.peer_disconnected.connect(_on_peer_disconnected)
	if _code_label:
		_code_label.text = ""

func _on_create() -> void:
	if _nm:
		_nm.host_game()

func _on_join() -> void:
	if _nm and _code_input:
		_nm.join_game(_code_input.text.strip_edges())

func _on_leave() -> void:
	if _nm:
		_nm.leave_game()
	if _status:
		_status.text = "Отключено"
	if _code_label:
		_code_label.text = ""
	if _leave_btn:
		_leave_btn.visible = false
	if _copy_btn:
		_copy_btn.visible = false
	if _create_btn:
		_create_btn.disabled = false
	if _join_btn:
		_join_btn.disabled = false
	_players_label.text = ""

func _on_copy() -> void:
	if _code_label:
		DisplayServer.clipboard_set(_code_label.text)
		if _status:
			_status.text = "Код скопирован в буфер"

func _on_room_created(code: String) -> void:
	if _status:
		_status.text = "Комната создана. Ждём игроков..."
	if _code_label:
		_code_label.text = "Код: " + code
	if _leave_btn:
		_leave_btn.visible = true
	if _copy_btn:
		_copy_btn.visible = true
	if _create_btn:
		_create_btn.disabled = true
	if _join_btn:
		_join_btn.disabled = true
	_players_label.text = "Игроки: 1 / 4"

func _on_room_joined() -> void:
	if _status:
		_status.text = "Подключение..."
	if _leave_btn:
		_leave_btn.visible = true
	if _create_btn:
		_create_btn.disabled = true
	if _join_btn:
		_join_btn.disabled = true

func _on_room_failed(reason: String) -> void:
	if _status:
		_status.text = "Ошибка: " + reason
	if _create_btn:
		_create_btn.disabled = false
	if _join_btn:
		_join_btn.disabled = false
	if _leave_btn:
		_leave_btn.visible = false

func _on_peer_connected(_peer_id: int) -> void:
	if _nm and _nm.is_host():
		var count := 1 + multiplayer.get_peers().size()
		_players_label.text = "Игроки: %d / 4" % count
		if _status:
			_status.text = "Игрок подключился"

func _on_peer_disconnected(_peer_id: int) -> void:
	if _nm and _nm.is_host():
		var count := 1 + multiplayer.get_peers().size()
		_players_label.text = "Игроки: %d / 4" % count
