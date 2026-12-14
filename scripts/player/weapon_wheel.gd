extends CanvasLayer
class_name WeaponWheel

## Колесо оружия. Tab (удержание) — замедление времени, затемнение,
## сетка слотов с подсветкой. Мышь/колесо выбирают слот. Отпустил — выбор.

signal wheel_opened()
signal wheel_closed()
signal slot_selected(index: int)

@export var player_path: NodePath = ^".."
@export var slowmo_scale: float = 0.25
@export var dim_alpha: float = 0.55
@export var slot_size: float = 56.0
@export var slot_spacing: float = 8.0

var _inventory: Inventory
var _open: bool = false
var _dim: ColorRect
var _root: Control
var _slot_nodes: Array = []
var _selected: int = 0
var _orig_time_scale: float = 1.0

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p := get_node_or_null(player_path) as Node
	if p == null:
		p = get_parent()
	if p:
		_inventory = p.get_node_or_null("Inventory") as Inventory
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.0)
	_dim.anchor_right = 1.0
	_dim.anchor_bottom = 1.0
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.visible = false
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	_build_slots()
	visible = false

func _build_slots() -> void:
	var center := CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	_root.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", int(slot_spacing))
	grid.add_theme_constant_override("v_separation", int(slot_spacing))
	center.add_child(grid)
	_slot_nodes.clear()
	for i in 10:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(slot_size, slot_size)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.12, 0.15, 0.85)
		style.border_width_all = 2
		style.border_color = Color(0.3, 0.3, 0.35, 0.8)
		panel.add_theme_stylebox_override("panel", style)
		grid.add_child(panel)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		panel.add_child(lbl)
		_slot_nodes.append({"panel": panel, "label": lbl, "style": style})

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_TAB:
		if event.pressed and not event.echo:
			_open_wheel()
		elif not event.pressed:
			_close_wheel()
		return
	if not _open:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move_selection(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move_selection(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
			_selected = event.physical_keycode - KEY_1
			_refresh_slots()

func _move_selection(dir: int) -> void:
	_selected = (_selected + dir + 10) % 10
	_refresh_slots()

func _open_wheel() -> void:
	if _open:
		return
	_open = true
	_orig_time_scale = Engine.time_scale
	Engine.time_scale = slowmo_scale
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if _inventory:
		_selected = _inventory.active_index
	visible = true
	_dim.visible = true
	_root.visible = true
	_refresh_slots()
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_dim, "color:a", dim_alpha, 0.15)
	wheel_opened.emit()

func _close_wheel() -> void:
	if not _open:
		return
	_open = false
	Engine.time_scale = _orig_time_scale
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if _inventory:
		_inventory.set_active(_selected)
	slot_selected.emit(_selected)
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_dim, "color:a", 0.0, 0.12)
	t.tween_callback(func(): _dim.visible = false; _root.visible = false; visible = false)
	wheel_closed.emit()

func _refresh_slots() -> void:
	if _inventory == null:
		return
	for i in _slot_nodes.size():
		var entry = _slot_nodes[i]
		var slot = _inventory.slots[i] if i < _inventory.slots.size() else null
		var lbl: Label = entry.label
		var style: StyleBoxFlat = entry.style
		if slot == null:
			lbl.text = ""
		else:
			var d: ItemData = slot.data
			lbl.text = d.display_name.substr(0, 8) + ("\nx%d" % slot.amount if d.stackable else "")
		if i == _selected:
			style.border_color = Color(0.9, 0.75, 0.25, 1.0)
			style.bg_color = Color(0.22, 0.2, 0.14, 0.95)
		else:
			style.border_color = Color(0.3, 0.3, 0.35, 0.8)
			style.bg_color = Color(0.12, 0.12, 0.15, 0.85)
		entry.panel.queue_redraw()
