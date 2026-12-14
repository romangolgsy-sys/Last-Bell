extends Control

## Панель слотов инвентаря. Показывает 10 квадратов, активный подсвечен.
## Слушает Inventory через bind.

@export var slots_root_path: NodePath = ^"Slots"
@export var slot_scene_size: Vector2 = Vector2(56, 56)
@export var spacing: float = 6.0

var _inventory: Inventory
var _slot_nodes: Array = []
var _active_label: Label

func _ready() -> void:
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
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.text = ""
		panel.add_child(lbl)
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
		panel.color = Color(0.35, 0.55, 0.75, 0.85) if active else Color(0.1, 0.1, 0.12, 0.7)
