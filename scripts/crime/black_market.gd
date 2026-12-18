extends Node
class_name BlackMarket

## Чёрный рынок: покупка отмычек, фальшивых прав, подделка документов.
## Менеджер + Interactable-зона у барыги. Всё за наличные.

signal item_bought(item_id: String, cost: int)
signal doc_forged(doc_type: String)
signal deal_failed(reason: String)

const CATALOG := {
	"lockpick": {"name": "Отмычка", "cost": 60, "kind": "item"},
	"fake_license": {"name": "Фальшивые права", "cost": 250, "kind": "doc"},
	"fake_passport": {"name": "Поддельный паспорт", "cost": 600, "kind": "doc"},
	"clean_plate": {"name": "Чистые номера", "cost": 180, "kind": "doc"},
	"silencer": {"name": "Глушитель", "cost": 320, "kind": "item"}
}

var _player: Node3D = null
var _hud: Label
var _menu_open: bool = false
var _panel: PanelContainer
var _list: VBoxContainer
var _selected_index: int = 0

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 18
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -260.0
	_panel.offset_top = -200.0
	_panel.offset_right = 260.0
	_panel.offset_bottom = 200.0
	layer.add_child(_panel)
	var vbox := VBoxContainer.new()
	_panel.add_child(vbox)
	var title := Label.new()
	title.text = "Чёрный рынок"
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	_list = VBoxContainer.new()
	vbox.add_child(_list)
	var hint := Label.new()
	hint.text = "Esc — закрыть"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)
	_hud = Label.new()
	_hud.visible = false
	_hud.position = Vector2(20, 130)
	_hud.add_theme_font_size_override("font_size", 18)
	layer.add_child(_hud)

func _unhandled_input(event: InputEvent) -> void:
	if not _menu_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			close_menu()
			return
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
			_buy_by_index(event.physical_keycode - KEY_1)

func open_menu(player: Node3D) -> void:
	if _menu_open:
		return
	_player = player
	_menu_open = true
	_panel.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_rebuild_list()

func close_menu() -> void:
	_menu_open = false
	_panel.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _rebuild_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	var idx := 1
	for id in CATALOG.keys():
		var info: Dictionary = CATALOG[id]
		var btn := Button.new()
		btn.text = "%d. %s — $%d" % [idx, info.name, info.cost]
		btn.pressed.connect(_buy_by_index.bind(idx - 1))
		_list.add_child(btn)
		idx += 1

func _buy_by_index(index: int) -> void:
	var keys: Array = CATALOG.keys()
	if index < 0 or index >= keys.size():
		return
	var id: String = keys[index]
	var info: Dictionary = CATALOG[id]
	var cost: int = int(info.cost)
	if Game.money < cost:
		deal_failed.emit("Не хватает денег")
		_flash_hud("Не хватает денег")
		return
	Game.add_money(-cost)
	var kind: String = info.kind
	if kind == "item":
		_give_item(id, info.name)
		item_bought.emit(id, cost)
	elif kind == "doc":
		_forge_doc(id)
		doc_forged.emit(id)
	_flash_hud("Куплено: %s" % info.name)
	close_menu()

func _give_item(id: String, display: String) -> void:
	if _player == null:
		return
	var inv := _player.get_node_or_null("Inventory") as Inventory
	if inv == null:
		return
	var data := ItemData.new()
	data.id = id
	data.display_name = display
	data.kind = ItemData.Kind.TOOL
	data.stackable = false
	data.max_stack = 1
	data.weight = 0.3
	data.mesh_size = Vector3(0.08, 0.08, 0.25)
	data.mesh_color = Color(0.25, 0.25, 0.28)
	inv.add_item(data, 1)

func _forge_doc(doc_type: String) -> void:
	match doc_type:
		"fake_license":
			Game.unlock_district("license")
			Game.add_reputation("police", -5)
		"fake_passport":
			Game.unlock_district("passport")
			Game.set_wanted(max(0, Game.wanted_level - 1))
		"clean_plate":
			Game.unlock_district("clean_plate")
			Game.set_wanted(0)

func _flash_hud(text: String) -> void:
	_hud.text = text
	_hud.visible = true
	var t := create_tween()
	t.tween_interval(2.0)
	t.tween_callback(func(): _hud.visible = false)
