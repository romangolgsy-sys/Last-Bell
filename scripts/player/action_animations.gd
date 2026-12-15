extends Node
class_name ActionAnimations

## Привязка действий к клавишам и анимациям.
## Клавиша — анимация. Повторное нажатие — сброс в Idle.
## Работает поверх player_controller, требует AnimationController в модели.

signal action_started(action_id: String)
signal action_ended(action_id: String)

@export var player_path: NodePath = ^".."
@export var bindings: Dictionary = {
	KEY_Z: "Smoke",
	KEY_X: "Eat",
	KEY_C: "Drink",
	KEY_B: "Sit",
	KEY_N: "Sleep",
	KEY_M: "Dance",
	KEY_T: "Talk",
	KEY_Y: "Wave",
	KEY_U: "Point",
	KEY_I: "Laugh",
	KEY_O: "Cry",
	KEY_H: "Scared",
	KEY_J: "Kneel",
	KEY_K: "Pray",
	KEY_L: "Clap",
	KEY_COMMA: "Cheer",
	KEY_PERIOD: "PhoneIdle",
	KEY_SEMICOLON: "Intimidated"
}

var _player: Node3D
var _anim_ctrl: AnimationController
var _current_action: String = ""
var _action_timer: float = 0.0
var _is_held: bool = false

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	if _player == null:
		_player = get_parent() as Node3D
	_bind()

func _bind() -> void:
	if _player == null:
		return
	_anim_ctrl = _player.get_node_or_null("AnimController") as AnimationController
	if _anim_ctrl == null:
		for c in _player.get_children():
			if c is AnimationController:
				_anim_ctrl = c
				break

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _player and _player.is_in_group("vehicle_driver"):
			return
		var code: int = event.physical_keycode
		if bindings.has(code):
			var anim_name: String = bindings[code]
			_toggle_action(anim_name)

func _toggle_action(anim_name: String) -> void:
	if _anim_ctrl == null:
		_bind()
	if _anim_ctrl == null:
		return
	if _current_action == anim_name:
		_end_action()
		return
	_current_action = anim_name
	_is_held = true
	_anim_ctrl.play(anim_name, 0.15)
	action_started.emit(anim_name)

func _end_action() -> void:
	if _current_action != "":
		var old := _current_action
		_current_action = ""
		_is_held = false
		action_ended.emit(old)
		if _anim_ctrl:
			_anim_ctrl.play("Idle", 0.15)

func _process(delta: float) -> void:
	if _current_action == "":
		return
	var pc := _player as PlayerController
	if pc == null:
		return
	var speed := Vector3(pc.velocity.x, 0.0, pc.velocity.z).length()
	if speed > 1.5 or not pc.is_on_floor():
		_end_action()
		return
	_action_timer += delta
	if _action_timer > 8.0:
		_end_action()

func get_current_action() -> String:
	return _current_action
