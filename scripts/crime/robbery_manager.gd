extends Node
class_name RobberyManager

## Менеджер ограблений. Взлом с таймером, заложники, газ, разбивание стекла.
## Работает через Interactable: игрок жмёт E на точке ограбления.

signal robbery_started(kind: String, point: Node3D)
signal robbery_completed(kind: String, loot: int)
signal robbery_failed(kind: String, reason: String)
signal hostage_taken(npc: NPC)
signal glass_broken(position: Vector3)

const ROBBERY_KINDS := {
	"apartment": {"loot": 120, "time": 8.0, "alarm": 25.0, "need_lockpick": true},
	"bank": {"loot": 900, "time": 18.0, "alarm": 10.0, "hostages": true},
	"jewelry": {"loot": 450, "time": 12.0, "alarm": 15.0, "gas": true}
}

var active_robbery: Dictionary = {}
var _timer: float = 0.0
var _alarm_timer: float = 0.0
var _active_point: Node3D = null
var _hostages: Array = []
var _player: Node3D = null
var _hud_label: Label
var _glass_break_stream: AudioStream

func _ready() -> void:
	_hud_label = Label.new()
	_hud_label.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_hud_label.position = Vector2(20, 100)
	_hud_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(_hud_label)
	if ResourceLoader.exists("res://assets/audio/sfx/glass_break.wav"):
		_glass_break_stream = load("res://assets/audio/sfx/glass_break.wav") as AudioStream

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_H and active_robbery.is_empty():
			_try_break_glass()

func _try_break_glass() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var fwd := -_player.global_transform.basis.z
	var space := _player.get_world_3d().direct_space_state
	var from := _player.global_position + Vector3.UP * 1.5
	var to := from + fwd * 3.5
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var col = hit.get("collider")
	if col and col.has_meta("breakable_glass"):
		_break_glass(hit.position)
	else:
		_play_glass_sound(hit.position)

func _break_glass(pos: Vector3) -> void:
	glass_broken.emit(pos)
	_play_glass_sound(pos)
	ParticleFX.spawn(get_tree().current_scene, "dust", pos, Vector3.UP)
	Game.add_wanted(1)

func _play_glass_sound(pos: Vector3) -> void:
	if _glass_break_stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _glass_break_stream
	p.bus = "SFX"
	p.unit_size = 8.0
	p.max_distance = 30.0
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.play()
	var t := get_tree().create_timer(2.0)
	t.timeout.connect(func(): if is_instance_valid(p): p.queue_free())

func start_robbery(kind: String, point: Node3D, player: Node3D) -> bool:
	if not ROBBERY_KINDS.has(kind):
		return false
	if not active_robbery.is_empty():
		robbery_failed.emit(kind, "Уже идёт другое ограбление")
		return false
	var cfg: Dictionary = ROBBERY_KINDS[kind].duplicate()
	active_robbery = cfg
	active_robbery["kind"] = kind
	active_robbery["point"] = point
	_timer = float(cfg.time)
	_alarm_timer = 0.0
	_active_point = point
	_player = player
	_hud_label.visible = true
	_hostages.clear()
	if cfg.get("hostages", false):
		_take_hostages(player)
	robbery_started.emit(kind, point)
	if cfg.get("alarm", 0.0) > 0.0:
		_alarm_timer = float(cfg.alarm)
	return true

func _take_hostages(player: Node3D) -> void:
	var npcs := get_tree().get_nodes_in_group("npc")
	var count := 0
	for n in npcs:
		if n is NPC and (n as NPC).state != NPC.State.DEAD:
			var dist := player.global_position.distance_to((n as NPC).global_position)
			if dist < 14.0:
				(n as NPC)._set_state(NPC.State.PANIC)
				(n as NPC)._panic_timer = 999.0
				_hostages.append(n)
				hostage_taken.emit(n as NPC)
				count += 1
				if count >= 3:
					break

func _process(delta: float) -> void:
	if active_robbery.is_empty():
		_hud_label.visible = false
		return
	_timer -= delta
	_alarm_timer -= delta
	var kind: String = active_robbery.kind
	_hud_label.text = "Ограбление: %s — %.1f сек" % [_kind_ru(kind), maxf(0.0, _timer)]
	if _alarm_timer <= 0.0 and active_robbery.get("alarm", 0.0) > 0.0:
		active_robbery["alarm"] = 0.0
		Game.add_wanted(2)
		_try_trigger_alarm()
	if _timer <= 0.0:
		_complete_robbery()

func _try_trigger_alarm() -> void:
	if _active_point and _active_point.has_method("trigger_alarm"):
		_active_point.trigger_alarm()

func _complete_robbery() -> void:
	var kind: String = active_robbery.kind
	var loot: int = int(active_robbery.loot)
	Game.add_money(loot)
	Game.add_wanted(1)
	for h in _hostages:
		if is_instance_valid(h) and h is NPC:
			(h as NPC)._panic_timer = 2.0
	_hostages.clear()
	robbery_completed.emit(kind, loot)
	active_robbery = {}
	_active_point = null
	_hud_label.visible = false

func cancel_robbery() -> void:
	if active_robbery.is_empty():
		return
	var kind: String = active_robbery.kind
	robbery_failed.emit(kind, "Отменено")
	active_robbery = {}
	_active_point = null
	_hostages.clear()
	_hud_label.visible = false

func _kind_ru(kind: String) -> String:
	match kind:
		"apartment": return "квартира"
		"bank": return "банк"
		"jewelry": return "ювелирка"
	return kind
