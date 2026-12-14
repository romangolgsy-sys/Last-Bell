extends Control

## Панель слотов. Показывает 10 квадратов, активный подсвечен.
## Вес инвентаря и перегруз. Имя активного предмета.

@export var slots_root_path: NodePath = ^"Slots"
@export var slot_scene_size: Vector2 = Vector2(56, 56)
@export var spacing: float = 6.0
@export var weight_label_path: NodePath = ^"WeightLabel"
@export var active_label_path: NodePath = ^"ActiveLabel"

var _inventory: Inventory
var _slot_nodes: Array = []
var _weight_label: Label
var _active_label: Label

func _ready() -> void:
	_weight_label = get_node_or_null(weight_label_path) as Label
	_active_label = get_node_or_null(active_label_path) as Label
	_build_slots()

func _build_slots() -> void:
	var root := get_node_or_null(slots_root_path)
	if root == null:
		return
	for c in root.get_children():
		c.queue_free()
	_slot_nodes.clear()
	for i in 10:
		var panel := ColorRect.new()
		panel.custom_minimum_size = slot_scene_size
		panel.color = Color(0.1, 0.1, 0.12, 0.7)
		panel.position = Vector2(i * (slot_scene_size.x + spacing), 0)
		root.add_child(panel)
		var lbl := Label.new()
		lbl.anchor_right = 1.0
		lbl.anchor_bottom = 1.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.text = ""
		panel.add_child(lbl)
		var num := Label.new()
		num.text = str(i + 1)
		num.position = Vector2(2, 0)
		num.add_theme_font_size_override("font_size", 11)
		num.modulate = Color(0.7, 0.7, 0.7, 0.8)
		panel.add_child(num)
		_slot_nodes.append({"panel": panel, "label": lbl})

func bind_inventory(inv: Inventory) -> void:
	if _inventory and _inventory.changed.is_connected(_refresh):
		_inventory.changed.disconnect(_refresh)
	if _inventory and _inventory.active_changed.is_connected(_on_active):
		_inventory.active_changed.disconnect(_on_active)
	_inventory = inv
	if _inventory:
		_inventory.changed.connect(_refresh)
		_inventory.active_changed.connect(_on_active)
	_refresh()

func _on_active(_idx: int) -> void:
	_refresh()

func _refresh() -> void:
	if _inventory == null:
		return
	for i in _slot_nodes.size():
		var entry: Dictionary = _slot_nodes[i]
		var panel: ColorRect = entry.panel
		var lbl: Label = entry.label
		var slot = _inventory.slots[i] if i < _inventory.slots.size() else null
		if slot == null:
			lbl.text = ""
		else:
			var d: ItemData = slot.data
			lbl.text = d.display_name.substr(0, 6) + (" x%d" % slot.amount if d.stackable else "")
		var active := i == _inventory.active_index
		panel.color = Color(0.35, 0.55, 0.75, 0.9) if active else Color(0.1, 0.1, 0.12, 0.7)
	if _weight_label:
		var w := _inventory.total_weight()
		var over := _inventory.is_overburdened()
		_weight_label.text = "Вес: %.1f / %.1f кг%s" % [w, Inventory.MAX_WEIGHT, " (перегруз)" if over else ""]
		_weight_label.modulate = Color(1.0, 0.55, 0.4, 1.0) if over else Color(1, 1, 1, 1)
	if _active_label:
		var active_slot = _inventory.get_active()
		if active_slot.is_empty():
			_active_label.text = ""
		else:
			_active_label.text = active_slot.data.display_name
