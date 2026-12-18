extends Control

@export var phone_manager_path: NodePath = ^"../../PhoneManager"
@export var home_panel_path: NodePath = ^"Panel/Tabs/Home"
@export var bank_panel_path: NodePath = ^"Panel/Tabs/Bank"
@export var crypto_panel_path: NodePath = ^"Panel/Tabs/Crypto"
@export var messenger_panel_path: NodePath = ^"Panel/Tabs/Messenger"
@export var map_panel_path: NodePath = ^"Panel/Tabs/Map"
@export var camera_panel_path: NodePath = ^"Panel/Tabs/Camera"

var _pm: PhoneManager
var _panel: Control
var _tabs: Control
var _money_label: Label
var _crypto_labels: Dictionary = {}
var _contact_list: VBoxContainer
var _chat_label: RichTextLabel
var _contact_input: LineEdit
var _selected_contact: String = "mom"
var _tab_buttons: Dictionary = {}
var _phone_cam: PhoneCamera
var _photo_label: Label
var _map_widget: PhoneMap

func _ready() -> void:
	_pm = get_node_or_null(phone_manager_path) as PhoneManager
	_panel = get_node_or_null("Panel") as Control
	_tabs = get_node_or_null("Panel/Tabs") as Control
	if _panel:
		_panel.visible = false
	if _pm:
		_pm.phone_opened.connect(_on_open)
		_pm.phone_closed.connect(_on_close)
		_pm.tab_changed.connect(_on_tab)
	_phone_cam = PhoneCamera.new()
	_phone_cam.name = "PhoneCamera"
	add_child(_phone_cam)
	_build_tabs()
	_build_bank()
	_build_crypto()
	_build_messenger()
	_build_map()
	_build_camera()

func _build_tabs() -> void:
	if _tabs == null:
		return
	var ids := ["home", "bank", "crypto", "messenger", "map", "camera"]
	var names := ["Меню", "Банк", "Крипта", "Чаты", "Карта", "Камера"]
	for i in ids.size():
		var btn := Button.new()
		btn.text = names[i]
		btn.position = Vector2(8 + i * 92, 4)
		btn.size = Vector2(86, 32)
		btn.pressed.connect(_pm.set_tab.bind(ids[i]) if _pm else Callable())
		_tabs.get_parent().add_child(btn)
		_tab_buttons[ids[i]] = btn

func _on_open() -> void:
	if _panel:
		_panel.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_close() -> void:
	if _panel:
		_panel.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_tab(tab_id: String) -> void:
	for c in get_node("Panel/Tabs").get_children():
		c.visible = c.name.to_lower() == tab_id
	if tab_id == "bank" and _money_label:
		_money_label.text = "Баланс: $%d" % Game.money
	if tab_id == "map" and _map_widget:
		_map_widget.visible = true
	if tab_id == "camera" and _photo_label:
		_photo_label.text = "Фото: %d" % _pm.data.photos.size() if _pm else "Фото: 0"

func _build_bank() -> void:
	var bank := get_node_or_null(bank_panel_path)
	if bank == null:
		return
	_money_label = Label.new()
	_money_label.text = "Баланс: $%d" % Game.money
	_money_label.position = Vector2(20, 20)
	_money_label.add_theme_font_size_override("font_size", 22)
	bank.add_child(_money_label)
	var deposit_btn := Button.new()
	deposit_btn.text = "Снять $100"
	deposit_btn.position = Vector2(20, 80)
	deposit_btn.size = Vector2(160, 36)
	deposit_btn.pressed.connect(_on_withdraw)
	bank.add_child(deposit_btn)

func _on_withdraw() -> void:
	if Game.money >= 100:
		Game.add_money(-100)
		if _money_label:
			_money_label.text = "Баланс: $%d (снято $100 наличными)" % Game.money

func _build_crypto() -> void:
	var crypto := get_node_or_null(crypto_panel_path)
	if crypto == null:
		return
	var y := 16.0
	for sym in ["BTC", "ETH", "DOGE"]:
		var row := HBoxContainer.new()
		row.position = Vector2(20, y)
		row.size = Vector2(800, 40)
		crypto.add_child(row)
		var lbl := Label.new()
		lbl.text = sym
		lbl.custom_minimum_size = Vector2(80, 0)
		row.add_child(lbl)
		var price := Label.new()
		price.text = "$%.2f" % 0.0
		price.custom_minimum_size = Vector2(140, 0)
		row.add_child(price)
		var buy := Button.new()
		buy.text = "Купить $100"
		buy.pressed.connect(_on_buy.bind(sym, 100.0))
		row.add_child(buy)
		var sell := Button.new()
		sell.text = "Продать всё"
		sell.pressed.connect(_on_sell_all.bind(sym))
		row.add_child(sell)
		var hold := Label.new()
		hold.text = "0.0000"
		hold.custom_minimum_size = Vector2(100, 0)
		row.add_child(hold)
		_crypto_labels[sym] = {"price": price, "hold": hold}
		y += 44.0

func _on_buy(sym: String, usd: float) -> void:
	if _pm:
		_pm.buy_crypto(sym, usd)
	_refresh_crypto()

func _on_sell_all(sym: String) -> void:
	if _pm:
		var held: float = float(_pm.data.crypto_holdings.get(sym, 0.0))
		_pm.sell_crypto(sym, held)
	_refresh_crypto()

func _refresh_crypto() -> void:
	if _pm == null:
		return
	for sym in _crypto_labels.keys():
		var entry = _crypto_labels[sym]
		entry.price.text = "$%.2f" % float(_pm.data.crypto_prices.get(sym, 0.0))
		entry.hold.text = "%.4f" % float(_pm.data.crypto_holdings.get(sym, 0.0))

func _build_messenger() -> void:
	var messenger := get_node_or_null(messenger_panel_path)
	if messenger == null:
		return
	var left := VBoxContainer.new()
	left.position = Vector2(16, 16)
	left.size = Vector2(220, 480)
	messenger.add_child(left)
	for c in (_pm.data.contacts if _pm else []):
		var btn := Button.new()
		btn.text = String(c.name)
		btn.custom_minimum_size = Vector2(200, 32)
		btn.pressed.connect(_on_contact_select.bind(String(c.id)))
		left.add_child(btn)
	_chat_label = RichTextLabel.new()
	_chat_label.position = Vector2(260, 16)
	_chat_label.size = Vector2(560, 400)
	_chat_label.bbcode_enabled = true
	_chat_label.scroll_following = true
	messenger.add_child(_chat_label)
	_contact_input = LineEdit.new()
	_contact_input.position = Vector2(260, 424)
	_contact_input.size = Vector2(460, 32)
	_contact_input.placeholder_text = "Сообщение..."
	messenger.add_child(_contact_input)
	var send := Button.new()
	send.text = "Отправить"
	send.position = Vector2(730, 424)
	send.size = Vector2(120, 32)
	send.pressed.connect(_on_send)
	messenger.add_child(send)
	_render_chat()

func _on_contact_select(cid: String) -> void:
	_selected_contact = cid
	_render_chat()

func _on_send() -> void:
	if _pm == null or _contact_input == null:
		return
	var txt := _contact_input.text.strip_edges()
	if txt == "":
		return
	_pm.send_message(_selected_contact, txt)
	_contact_input.text = ""
	_render_chat()

func _render_chat() -> void:
	if _chat_label == null or _pm == null:
		return
	var arr: Array = _pm.data.messages.get(_selected_contact, [])
	var bb := ""
	for m in arr:
		var who := "Ты" if String(m.from) == "player" else _contact_name(_selected_contact)
		bb += "[b]%s:[/b] %s\n" % [who, String(m.text)]
	_chat_label.text = bb

func _contact_name(cid: String) -> String:
	if _pm == null:
		return cid
	for c in _pm.data.contacts:
		if String(c.id) == cid:
			return String(c.name)
	return cid

func _build_map() -> void:
	var map := get_node_or_null(map_panel_path)
	if map == null:
		return
	_map_widget = PhoneMap.new()
	_map_widget.name = "PhoneMap"
	_map_widget.position = Vector2(0, 0)
	_map_widget.size = Vector2(820, 460)
	map.add_child(_map_widget)

func _build_camera() -> void:
	var cam := get_node_or_null(camera_panel_path)
	if cam == null:
		return
	_photo_label = Label.new()
	_photo_label.position = Vector2(20, 20)
	_photo_label.add_theme_font_size_override("font_size", 18)
	_photo_label.text = "Фото: 0"
	cam.add_child(_photo_label)
	var snap := Button.new()
	snap.text = "Снять фото"
	snap.position = Vector2(20, 60)
	snap.size = Vector2(180, 40)
	snap.pressed.connect(_on_snap)
	cam.add_child(snap)

func _on_snap() -> void:
	if _pm == null:
		return
	var ok := _phone_cam.take_photo(_pm)
	if ok and _photo_label:
		_photo_label.text = "Фото: %d" % _pm.data.photos.size()

func _process(_delta: float) -> void:
	if _pm == null:
		return
	if _pm.is_open and _pm.current_tab == "crypto":
		_refresh_crypto()
