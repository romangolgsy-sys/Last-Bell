extends Area3D
class_name Interactable

## Зона взаимодействия. prompt, enabled, one_shot, hold_seconds.
## Условие доступности: requires_money, requires_item, requires_flag.

signal interacted(player: Node3D)
signal interaction_blocked(player: Node3D, reason: String)

@export var prompt: String = "Взаимодействовать"
@export var enabled: bool = true
@export var one_shot: bool = false
@export var hold_seconds: float = 0.0
@export var cooldown_seconds: float = 0.0
@export var requires_money: int = 0
@export var requires_item_id: String = ""
@export var requires_flag: String = ""
@export var blocked_prompt: String = ""

var _used: bool = false
var _cooldown_left: float = 0.0

func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)

func can_interact(player: Node3D = null) -> bool:
	if not enabled:
		return false
	if one_shot and _used:
		return false
	if _cooldown_left > 0.0:
		return false
	if player:
		if requires_money > 0 and Game.money < requires_money:
			return false
		if requires_item_id != "":
			var inv := player.get_node_or_null("Inventory") as Inventory
			if inv == null or not _has_item(inv, requires_item_id):
				return false
		if requires_flag != "" and not Game.unlocked_districts.has(requires_flag):
			return false
	return true

func _has_item(inv: Inventory, item_id: String) -> bool:
	for slot in inv.slots:
		if slot != null and slot.data != null and slot.data.id == item_id:
			return true
	return false

func interact(player: Node3D) -> void:
	if not can_interact(player):
		var reason := _block_reason(player)
		interaction_blocked.emit(player, reason)
		return
	_used = true
	_cooldown_left = cooldown_seconds
	interacted.emit(player)

func _block_reason(player: Node3D) -> String:
	if requires_money > 0 and Game.money < requires_money:
		return "Нужно $%d" % requires_money
	if requires_item_id != "":
		return "Нужен предмет: " + requires_item_id
	if requires_flag != "":
		return "Закрыто"
	return "Недоступно"

func get_prompt(player: Node3D = null) -> String:
	if not can_interact(player):
		return blocked_prompt if blocked_prompt != "" else prompt
	return prompt
