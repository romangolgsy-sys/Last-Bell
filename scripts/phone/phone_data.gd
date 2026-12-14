extends Resource
class_name PhoneData

## Состояние телефона: контакты, сообщения, крипта, фото.

@export var contacts: Array = []
@export var messages: Dictionary = {}
@export var crypto_holdings: Dictionary = {}
@export var crypto_prices: Dictionary = {}
@export var photos: Array = []

func _init() -> void:
	contacts = [
		{"id": "mom", "name": "Мама", "relation": "family"},
		{"id": "dad", "name": "Папа", "relation": "family"},
		{"id": "friend1", "name": "Друг Артём", "relation": "friend"},
		{"id": "friend2", "name": "Подруга Лиза", "relation": "friend"},
		{"id": "school", "name": "Школа", "relation": "system"},
		{"id": "bank", "name": "Банк", "relation": "system"}
	]
	messages = {
		"mom": [{"from": "mom", "text": "Ты где? Ужин на столе."}],
		"friend1": [{"from": "friend1", "text": "Го вечером на район?"}]
	}
	crypto_prices = {
		"BTC": 64000.0,
		"ETH": 3200.0,
		"DOGE": 0.15
	}
	crypto_holdings = {"BTC": 0.0, "ETH": 0.0, "DOGE": 0.0}
