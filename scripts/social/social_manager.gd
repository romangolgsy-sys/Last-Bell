extends Node
class_name SocialManager

## Отношения с семьёй и друзьями. Событие interaction меняет очки.
## При низком уровне — конфликты, при высоком — подарки/помощь.

signal relation_changed(person_id: String, value: float)
signal relationship_event(person_id: String, kind: String)

const MIN_REL := 0.0
const MAX_REL := 100.0
const MEET_BONUS := 5.0
const IGNORE_PENALTY := -2.0
const GIFT_BONUS := 10.0
const CONFLICT_THRESHOLD := 20.0

var data: SocialData
var _meet_cooldown: float = 0.0

func _ready() -> void:
	data = SocialData.new()

func _process(delta: float) -> void:
	_meet_cooldown = maxf(0.0, _meet_cooldown - delta)

func meet(person_id: String) -> bool:
	if _meet_cooldown > 0.0:
		return false
	if not data.relations.has(person_id):
		return false
	data.relations[person_id] = clampf(float(data.relations[person_id]) + MEET_BONUS, MIN_REL, MAX_REL)
	_meet_cooldown = 5.0
	relation_changed.emit(person_id, float(data.relations[person_id]))
	relationship_event.emit(person_id, "meet")
	return true

func give_gift(person_id: String, cost: int) -> bool:
	if not data.relations.has(person_id):
		return false
	if Game.money < cost:
		return false
	Game.add_money(-cost)
	data.relations[person_id] = clampf(float(data.relations[person_id]) + GIFT_BONUS, MIN_REL, MAX_REL)
	relation_changed.emit(person_id, float(data.relations[person_id]))
	relationship_event.emit(person_id, "gift")
	return true

func ignore(person_id: String) -> void:
	if not data.relations.has(person_id):
		return
	data.relations[person_id] = clampf(float(data.relations[person_id]) + IGNORE_PENALTY, MIN_REL, MAX_REL)
	relation_changed.emit(person_id, float(data.relations[person_id]))
	if float(data.relations[person_id]) < CONFLICT_THRESHOLD:
		relationship_event.emit(person_id, "conflict")

func get_relation(person_id: String) -> float:
	return float(data.relations.get(person_id, 0.0))

func get_status(person_id: String) -> String:
	var r := get_relation(person_id)
	if r >= 80.0:
		return "близкий"
	if r >= 50.0:
		return "дружеский"
	if r >= 30.0:
		return "нейтральный"
	if r >= 15.0:
		return "напряжённый"
	return "враждебный"
