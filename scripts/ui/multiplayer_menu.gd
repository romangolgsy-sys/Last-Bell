extends Control

## Меню мультиплеера. Создать комнату / Присоединиться по коду.
## Слушает NetManager.

@export var net_manager_path: NodePath = ^"../../NetManager"
@export var create_button_path: NodePath = ^"Panel/VBox/Create"
@export var code_input_path: NodePath = ^"Panel/VBox/CodeInput"
@export var join_button_path: NodePath = ^"Panel/VBox/Join"
@export var leave_button_path: NodePath = ^"Panel/VBox/Leave"
@export var status_label_path: NodePath = ^"Panel/VBox/Status"

var _nm: NetManager
var _status: Label

func _ready() -> void:
	_nm = get_node_or_null(net_manager_path) as NetManager
	_status = get_node_or_null(status_label_path) as Label
	var cb := get_node_or_null(create_button_path) as Button
	if cb:
		cb.pressed.connect(_on_create)
	var jb := get_node_or_null(join_button_path) as Button
	if jb:
		jb.pressed.connect(_on_join)
	var lb := get_node_or_null(leave_button_path) as Button
	if lb:
		lb.pressed.connect(_on_leave)
		lb.visible = false
	if _nm:
		_nm.room_created.connect(_on_room_created)
		_nm.room_joined.connect(_on_room_joined)
		_nm.room_failed.connect(_on_room_failed)

func _on_create() -> void:
	if _nm:
		_nm.host_game()

func _on_join() -> void:
	var inp := get_node_or_null(code_input_path) as LineEdit
	if inp and _nm:
		_nm.join_game(inp.text.strip_edges())

func _on_leave() -> void:
	if _nm:
		_nm.leave_game()
		if _status:
			_status.text = "Отключено"
	visible = false

func _on_room_created(code: String) -> void:
	if _status:
		_status.text = "Комната создана. Код: " + code
	var lb := get_node_or_null(leave_button_path) as Button
	if lb:
		lb.visible = true

func _on_room_joined() -> void:
	if _status:
		_status.text = "Подключено. Ждём сервер..."
	var lb := get_node_or_null(leave_button_path) as Button
	if lb:
		lb.visible = true

func _on_room_failed(reason: String) -> void:
	if _status:
		_status.text = "Ошибка: " + reason
