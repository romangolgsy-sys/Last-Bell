extends Node
class_name Inventory

## Инвентарь на 10 слотов. Вес, стеки, быстрые слоты 1-9.
## use_item: расходник применяет use_effect. Экипировка шлёт signal.

signal changed()
signal active_changed(index: int)
signal overburdened(is_over: bool)
signal item_used(data: ItemData)
signal equipped(data: ItemData, slot: String)

const SLOTS := 10
const MAX_WEIGHT := 25.0
const OVERWEIGHT_SPEED_MULT := 0.65

var slots: Array = []
var active_index: int = 0
var _overburdened: bool = false
var equipped_clothing: ItemData = null

func _ready() -> void:
	slots.resize(SLOTS)
	for i in SLOTS:
		slots[i] = null

func add_item(data: ItemData, amount: int = 1) -> bool:
	if data == null:
		return false
	if data.stackable:
		for i in SLOTS:
			if slots[i] != null and slots[i].data == data and slots[i].amount < data.max_stack:
				var space := data.max_stack - slots[i].amount
				var take := min(space, amount)
				slots[i].amount += take
				amount -= take
				if amount <= 0:
					_emit_changed()
					return true
	for i in SLOTS:
		if slots[i] == null:
			slots[i] = {"data": data, "amount": amount}
			_emit_changed()
			return true
	return false

func remove_item_at(index: int, amount: int = 1) -> bool:
	if index < 0 or index >= SLOTS or slots[index] == null:
		return false
	slots[index].amount -= amount
	if slots[index].amount <= 0:
		slots[index] = null
	_emit_changed()
	return true

func get_active() -> Dictionary:
	if active_index < 0 or active_index >= SLOTS:
		return {}
	var s = slots[active_index]
	return {} if s == null else s

func set_active(index: int) -> void:
	if index < 0 or index >= SLOTS:
		return
	active_index = index
	active_changed.emit(active_index)

func cycle_active(dir: int) -> void:
	var i := active_index
	for step in SLOTS:
		i = (i + dir + SLOTS) % SLOTS
		if slots[i] != null:
			set_active(i)
			return

func use_active() -> bool:
	var s = get_active()
	if s.is_empty():
		return false
	var data: ItemData = s.data
	if data == null or not data.can_use:
		return false
	if data.kind == ItemData.Kind.CLOTHING:
		equip_clothing(data)
		remove_item_at(active_index, 1)
		return true
	for key in data.use_effect.keys():
		var val = data.use_effect[key]
		if key == "hunger":
			Game.add_stat("hunger", float(val))
		elif key == "health":
			Game.add_stat("health", float(val))
	item_used.emit(data)
	remove_item_at(active_index, 1)
	return true

func equip_clothing(data: ItemData) -> void:
	equipped_clothing = data
	equipped.emit(data, "body")

func total_weight() -> float:
	var total := 0.0
	for s in slots:
		if s != null and s.data != null:
			total += s.data.weight * s.amount
	return total

func is_overburdened() -> bool:
	return total_weight() > MAX_WEIGHT

func _emit_changed() -> void:
	var over := is_overburdened()
	if over != _overburdened:
		_overburdened = over
		overburdened.emit(over)
	changed.emit()

func find_item_index(item_id: String) -> int:
	for i in SLOTS:
		if slots[i] != null and slots[i].data != null and slots[i].data.id == item_id:
			return i
	return -1

func count_item(item_id: String) -> int:
	var n := 0
	for i in SLOTS:
		if slots[i] != null and slots[i].data != null and slots[i].data.id == item_id:
			n += slots[i].amount
	return n
