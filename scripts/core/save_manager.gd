extends Node
class_name SaveManager

const SAVE_DIR := "user://saves/"
const SAVE_VERSION := 2
const SLOT_COUNT := 4

signal saved(slot: int)
signal loaded(slot: int)
signal slot_changed(slot: int)

var active_slot: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_dir()

func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(SAVE_DIR)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))

func _slot_path(slot: int) -> String:
	return SAVE_DIR + "slot_%d.json" % slot

func save_game(slot: int = -1) -> bool:
	if slot < 0:
		slot = active_slot
	var data := _gather()
	var f := FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: не открыть файл")
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	active_slot = slot
	saved.emit(slot)
	return true

func load_game(slot: int = -1) -> bool:
	if slot < 0:
		slot = active_slot
	var p := _slot_path(slot)
	if not FileAccess.file_exists(p):
		return false
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_apply(parsed)
	active_slot = slot
	loaded.emit(slot)
	return true

func delete_save(slot: int) -> void:
	var p := _slot_path(slot)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	slot_changed.emit(slot)

func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(_slot_path(slot))

func list_slots() -> Array:
	var result: Array = []
	for i in SLOT_COUNT:
		var exists := has_save(i)
		var summary := ""
		if exists:
			var f := FileAccess.open(_slot_path(i), FileAccess.READ)
			if f:
				var parsed = JSON.parse_string(f.get_as_text())
				f.close()
				if typeof(parsed) == TYPE_DICTIONARY:
					summary = "Ур. %d · $%d · день %d" % [
						int(parsed.get("age_days", 0)) / 365 + 10,
						int(parsed.get("money", 0)),
						int(parsed.get("day_counter", 0))
					]
		result.append({"slot": i, "exists": exists, "summary": summary})
	return result

func _gather() -> Dictionary:
	var inv_data := _gather_inventory()
	var player := get_tree().get_first_node_in_group("player")
	var ppos := Vector3.ZERO
	if player and player is Node3D:
		ppos = (player as Node3D).global_position
	return {
		"version": SAVE_VERSION,
		"money": Game.money,
		"wanted_level": Game.wanted_level,
		"age_days": Game.age_days,
		"hunger": Game.hunger,
		"health": Game.health,
		"stamina": Game.stamina,
		"reputation": Game.reputation,
		"unlocked_districts": Game.unlocked_districts,
		"time_of_day": TimeManager.time_of_day,
		"day_counter": TimeManager.day_counter,
		"weather": TimeManager.current_weather,
		"inventory": inv_data,
		"player_pos": [ppos.x, ppos.y, ppos.z]
	}

func _gather_inventory() -> Array:
	var result: Array = []
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return result
	var inv := player.get_node_or_null("Inventory") as Inventory
	if inv == null:
		return result
	for s in inv.slots:
		if s == null or s.data == null:
			result.append(null)
		else:
			result.append({
				"id": s.data.id,
				"name": s.data.display_name,
				"kind": int(s.data.kind),
				"amount": s.amount,
				"weight": s.data.weight,
				"stackable": s.data.stackable,
				"max_stack": s.data.max_stack,
				"mesh_size": [s.data.mesh_size.x, s.data.mesh_size.y, s.data.mesh_size.z],
				"mesh_color": [s.data.mesh_color.r, s.data.mesh_color.g, s.data.mesh_color.b, s.data.mesh_color.a]
			})
	return result

func _apply(d: Dictionary) -> void:
	Game.money = int(d.get("money", Game.START_MONEY))
	Game.set_wanted(int(d.get("wanted_level", 0)))
	Game.age_days = int(d.get("age_days", 0))
	Game.set_stat("hunger", float(d.get("hunger", 100.0)))
	Game.set_stat("health", float(d.get("health", 100.0)))
	Game.set_stat("stamina", float(d.get("stamina", 100.0)))
	var rep = d.get("reputation", {})
	if typeof(rep) == TYPE_DICTIONARY:
		Game.reputation = rep
	var dist = d.get("unlocked_districts", [])
	if typeof(dist) == TYPE_ARRAY:
		Game.unlocked_districts = dist
	TimeManager.time_of_day = float(d.get("time_of_day", 8.0 * 3600.0))
	TimeManager.day_counter = int(d.get("day_counter", 0))
	TimeManager.current_weather = String(d.get("weather", "clear"))
	_apply_inventory(d.get("inventory", []))
	var pos = d.get("player_pos", null)
	if pos is Array and pos.size() == 3:
		var player := get_tree().get_first_node_in_group("player")
		if player and player is Node3D:
			(player as Node3D).global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))

func _apply_inventory(arr) -> void:
	if typeof(arr) != TYPE_ARRAY:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var inv := player.get_node_or_null("Inventory") as Inventory
	if inv == null:
		return
	for i in inv.slots.size():
		inv.slots[i] = null
	for i in arr.size():
		if i >= inv.slots.size():
			break
		var e = arr[i]
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var data := ItemData.new()
		data.id = String(e.get("id", "item"))
		data.display_name = String(e.get("name", "Предмет"))
		data.kind = int(e.get("kind", 0))
		data.weight = float(e.get("weight", 0.5))
		data.stackable = bool(e.get("stackable", false))
		data.max_stack = int(e.get("max_stack", 1))
		var ms = e.get("mesh_size", [0.2, 0.2, 0.2])
		if ms is Array and ms.size() == 3:
			data.mesh_size = Vector3(float(ms[0]), float(ms[1]), float(ms[2]))
		var mc = e.get("mesh_color", [0.6, 0.55, 0.4, 1.0])
		if mc is Array and mc.size() >= 3:
			data.mesh_color = Color(float(mc[0]), float(mc[1]), float(mc[2]))
		inv.slots[i] = {"data": data, "amount": int(e.get("amount", 1))}
	inv.changed.emit()
