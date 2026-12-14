extends Node
class_name DeathHandler

## Слушает Game.killed_player. Затемнение, респавн в больнице, штраф.
## Респавн: Game.revive_in_hospital() + перенос в точку больницы.

signal death_started(cause: String)
signal respawned()

const FADE_TIME := 1.2
const RESPAWN_DELAY := 2.5
const HOSPITAL_SPAWN := "spalnya"

var _fade_rect: ColorRect
var _fade_layer: CanvasLayer
var _busy: bool = false
var _message: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 95
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.anchor_right = 1.0
	_fade_rect.anchor_bottom = 1.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)
	_message = Label.new()
	_message.anchor_right = 1.0
	_message.anchor_bottom = 1.0
	_message.anchor_left = 0.5
	_message.anchor_top = 0.5
	_message.offset_left = -300.0
	_message.offset_top = -40.0
	_message.offset_right = 300.0
	_message.offset_bottom = 40.0
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 28)
	_message.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3, 1))
	_message.visible = false
	_fade_layer.add_child(_message)
	Game.killed_player.connect(_on_killed)

func _on_killed(cause: String) -> void:
	if _busy:
		return
	_busy = true
	death_started.emit(cause)
	_message.text = "Вы погибли: " + cause
	_message.visible = true
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_fade_rect, "color:a", 1.0, FADE_TIME)
	await t.finished
	await get_tree().create_timer(RESPAWN_DELAY).timeout
	_respawn()

func _respawn() -> void:
	Game.revive_in_hospital()
	var player := get_tree().get_first_node_in_group("player")
	if player and player is CharacterBody3D:
		var world := get_tree().current_scene
		var dm := world.find_child("DistrictManager", true, false) as DistrictManager
		var pos := Vector3(0, 1.0, 0)
		if dm:
			pos = dm.get_spawn_global(HOSPITAL_SPAWN)
		player.global_position = pos
		player.velocity = Vector3.ZERO
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_fade_rect, "color:a", 0.0, FADE_TIME)
	await t.finished
	_message.visible = false
	_busy = false
	respawned.emit()
