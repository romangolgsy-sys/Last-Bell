extends Node
class_name Inventory

## Инвентарь на 10 слотов. Слот = {data: ItemData, amount: int}.
## Вешается на игрока. Активный слот — индекс, рука берёт из него.

signal changed()
signal active_changed(index: int)

const SLOTS := 10

var slots: Array = []
var active_index: int = 0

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
					changed.emit()
					return true
	for i in SLOTS:
		if slots[i] == null:
			slots[i] = {"data": data, "amount": amount}
			changed.emit()
			return true
	return false

func remove_item_at(index: int, amount: int = 1) -> bool:
	if index < 0 or index >= SLOTS or slots[index] == null:
		return false
	slots[index].amount -= amount
	if slots[index].amount <= 0:
		slots[index] = null
	changed.emit()
	return true

func get_active() -> Dictionary:
	if active_index < 0 or active_index >= SLOTS:
		return {}
	var s = slots[active_index]
	if s == null:
		return {}
	return s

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
