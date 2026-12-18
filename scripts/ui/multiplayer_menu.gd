extends Control

## Меню мультиплеера: поля ник/репо/токен/код, создать комнату, подключиться.
## Настройки хранятся в user://net_config.json.

const CONFIG_PATH := "user://net_config.json"

@export var net_manager_path: NodePath = ^"../../NetManager"
@export var owner_input_path: NodePath = ^"Panel/VBox/OwnerInput"
@export var repo_input_path: NodePath = ^"Panel/VBox/RepoInput"
@export var token_input_path: NodePath = ^"Panel/VBox/TokenInput"
@export var code_input_path: NodePath = ^"Panel/VBox/CodeInput"
@export var create_button_path: NodePath = ^"Panel/VBox/Create"
@export var join_button_path: NodePath = ^"Panel/VBox/Join"
@export var leave_button_path: NodePath = ^"Panel/VBox/Leave"
@export var status_label_path: NodePath = ^"Panel/VBox/Status"

var _nm: NetManager
var _owner_in: LineEdit
var _repo_in: LineEdit
var _token_in: LineEdit
var _code_in: LineEdit
var _create_btn: Button
var _join_btn: Button
var _leave_btn: Button
var _status: Label
var _players_label: Label

func _ready() -> void:
	_nm = get_node_or_null(net_manager_path) as NetManager
	if _nm == null:
		_nm = get_tree().root.find_child("NetManager", true, false) as NetManager
	_owner_in = get_node_or_null(owner_input_path) as LineEdit
	_repo_in = get_node_or_null(repo_input_path) as LineEdit
	_token_in = get_node_or_null(token_input_path) as LineEdit
	_code_in = get_node_or_null(code_input_path) as LineEdit
	_create_btn = get_node_or_null(create_button_path) as Button
	_join_btn = get_node_or_null(join_button_path) as Button
	_leave_btn = get_node_or_null(leave_button_path) as Button
	_status = get_node_or_null(status_label_path) as Label
	if _create_btn:
		_create_btn.pressed.connect(_on_create)
	if _join_btn:
		_join_btn.pressed.connect(_on_join)
	if _leave_btn:
		_leave_btn.pressed.connect(_on_leave)
		_leave_btn.visible = false
	_players_label = Label.new()
	_players_label.position = Vector2(20, 200)
	_players_label.size = Vector2(420, 40)
	_players_label.add_theme_font_size_override("font_size", 16)
	add_child(_players_label)
	_load_config()
	if _nm:
		_nm.room_created.connect(_on_room_created)
		_nm.room_joined.connect(_on_room_joined)
		_nm.room_failed.connect(_on_room_failed)
		_nm.peer_connected.connect(_on_peer_connected)
		_nm.peer_disconnected.connect(_on_peer_disconnected)
	if _status:
		_status.text = ""

func _load_config() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if _owner_in:
		_owner_in.text = String(d.get("owner", "romangolgssy-sys"))
	if _repo_in:
		_repo_in.text = String(d.get("repo", "Last-Bell"))
	if _token_in:
		_token_in.text = String(d.get("token", ""))

func _save_config() -> void:
	var d := {
		"owner": _owner_in.text.strip_edges() if _owner_in else "romangolgssy-sys",
		"repo": _repo_in.text.strip_edges() if _repo_in else "Last-Bell",
		"token": _token_in.text.strip_edges() if _token_in else ""
	}
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d, "\t"))
	f.close()

func _apply_net_config() -> bool:
	if _nm == null:
		return false
	var owner_name := _owner_in.text.strip_edges() if _owner_in else "romangolgssy-sys"
	var repo := _repo_in.text.strip_edges() if _repo_in else "Last-Bell"
	var pat := _token_in.text.strip_edges() if _token_in else ""
	if owner_name == "" or repo == "" or pat == "":
		if _status:
			_status.text = "Заполни ник, репо и токен"
		return false
	_nm.configure(owner_name, repo, pat)
	_save_config()
	return true

func _on_create() -> void:
	if not _apply_net_config():
		return
	if _status:
		_status.text = "Создаю комнату..."
	if _create_btn:
		_create_btn.disabled = true
	_nm.host_game()

func _on_join() -> void:
	if not _apply_net_config():
		return
	var code := _code_in.text.strip_edges() if _code_in else ""
	if _status:
		_status.text = "Ищу комнату " + code + "..."
	if _join_btn:
		_join_btn.disabled = true
	_nm.join_game(code)

func _on_leave() -> void:
	if _nm:
		_nm.leave_game()
	if _status:
		_status.text = "Отключено"
	if _leave_btn:
		_leave_btn.visible = false
	if _create_btn:
		_create_btn.disabled = false
	if _join_btn:
		_join_btn.disabled = false
	_players_label.text = ""

func _on_room_created(code: String) -> void:
	if _status:
		_status.text = "Комната создана. Код: " + code
	if _code_in:
		_code_in.text = code
	if _leave_btn:
		_leave_btn.visible = true
	if _create_btn:
		_create_btn.disabled = true
	if _join_btn:
		_join_btn.disabled = true
	_players_label.text = "Игроки: 1 / 4"

func _on_room_joined() -> void:
	if _status:
		_status.text = "Подключаюсь..."
	if _leave_btn:
		_leave_btn.visible = true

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
		_players_label.text = "Игроки: %d / 4" % (1 + multiplayer.get_peers().size())
		if _status:
			_status.text = "Игрок подключился"

func _on_peer_disconnected(_peer_id: int) -> void:
	if _nm and _nm.is_host():
		_players_label.text = "Игроки: %d / 4" % (1 + multiplayer.get_peers().size())
