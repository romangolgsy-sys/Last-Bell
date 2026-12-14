extends Node
class_name PhoneManager

## Телефон. Открытие по P, вкладки, биржа (тикер), мессенджер, камера, карта, банк.
## Тикер крипты обновляется раз в 30 сек. Покупка/продажа по цене.

signal phone_opened()
signal phone_closed()
signal tab_changed(tab_id: String)
signal crypto_price_changed(symbol: String, price: float)
signal message_received(contact_id: String, text: String)

const TICKER_INTERVAL := 30.0
const TICKER_VOLATILITY := 0.04

var data: PhoneData
var is_open: bool = false
var current_tab: String = "home"
var _ticker_timer: float = 0.0

func _ready() -> void:
	data = PhoneData.new()
	_ticker_timer = TICKER_INTERVAL

func _process(delta: float) -> void:
	_ticker_timer -= delta
	if _ticker_timer <= 0.0:
		_ticker_timer = TICKER_INTERVAL
		_tick_crypto()

func _tick_crypto() -> void:
	for sym in data.crypto_prices.keys():
		var old_price: float = data.crypto_prices[sym]
		var change := randf_range(-TICKER_VOLATILITY, TICKER_VOLATILITY)
		var new_price: float = maxf(0.01, old_price * (1.0 + change))
		data.crypto_prices[sym] = new_price
		crypto_price_changed.emit(sym, new_price)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_P:
			toggle()

func toggle() -> void:
	if is_open:
		close()
	else:
		open()

func open() -> void:
	if is_open:
		return
	is_open = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	phone_opened.emit()

func close() -> void:
	if not is_open:
		return
	is_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	phone_closed.emit()

func set_tab(tab: String) -> void:
	if not is_open:
		return
	current_tab = tab
	tab_changed.emit(tab)

func buy_crypto(symbol: String, amount_usd: float) -> bool:
	if amount_usd <= 0.0 or not data.crypto_prices.has(symbol):
		return false
	if Game.money < int(amount_usd):
		return false
	var price: float = data.crypto_prices[symbol]
	var units := amount_usd / price
	Game.add_money(-int(amount_usd))
	data.crypto_holdings[symbol] = float(data.crypto_holdings.get(symbol, 0.0)) + units
	return true

func sell_crypto(symbol: String, units: float) -> bool:
	if units <= 0.0 or not data.crypto_prices.has(symbol):
		return false
	var held: float = float(data.crypto_holdings.get(symbol, 0.0))
	if held < units:
		return false
	var price: float = data.crypto_prices[symbol]
	Game.add_money(int(units * price))
	data.crypto_holdings[symbol] = held - units
	return true

func send_message(contact_id: String, text: String) -> void:
	if not data.messages.has(contact_id):
		data.messages[contact_id] = []
	data.messages[contact_id].append({"from": "player", "text": text})
	_auto_reply(contact_id)

func _auto_reply(contact_id: String) -> void:
	var replies := ["Ок.", "Понял.", "Скоро буду.", "Давай позже.", "Ага."]
	var text: String = replies[randi() % replies.size()]
	data.messages[contact_id].append({"from": contact_id, "text": text})
	message_received.emit(contact_id, text)

func take_photo(camera: Camera3D) -> bool:
	if camera == null:
		return false
	data.photos.append({"time": TimeManager.time_string(), "position": camera.global_position})
	return true
