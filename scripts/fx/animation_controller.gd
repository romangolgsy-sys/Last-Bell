extends Node
class_name AnimationController

## Вешается на персонажа. Грузит .fbx-анимации из Mixamo и играет по имени.
## Если файла нет — не падает. Автопоиск AnimationPlayer в модели.

@export var anim_sources: Dictionary = {
	"Idle": "res://assets/anims/idle.fbx",
	"Walking": "res://assets/anims/walking.fbx",
	"Running": "res://assets/anims/running.fbx",
	"Shooting": "res://assets/anims/shooting.fbx",
	"Death": "res://assets/anims/death.fbx",
	"Jump": "res://assets/anims/jump.fbx"
}
@export var anim_player_path: NodePath = ^""
@export var auto_bind: bool = true
@export var debug_log: bool = false

var _player: AnimationPlayer
var _loaded: Dictionary = {}

func _ready() -> void:
	if anim_player_path != NodePath(""):
		_player = get_node_or_null(anim_player_path) as AnimationPlayer
	if _player == null and auto_bind:
		_player = _find_anim_player(get_parent())
	_load_anims()
	if _player == null and debug_log:
		push_warning("AnimationController: AnimationPlayer не найден у " + str(get_parent().name))

func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for c in root.get_children():
		var a := _find_anim_player(c)
		if a:
			return a
	return null

func _load_anims() -> void:
	if _player == null:
		return
	for anim_name in anim_sources.keys():
		var path: String = anim_sources[anim_name]
		if not ResourceLoader.exists(path):
			continue
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var inst := scene.instantiate()
		if inst is AnimationPlayer:
			var ap := inst as AnimationPlayer
			for lib_name in ap.get_animation_library_list():
				var lib := ap.get_animation_library(lib_name)
				for a_name in lib.get_animation_list():
					var anim := lib.get_animation(a_name)
					if anim and not _player.has_animation(anim_name):
						var new_lib := AnimationLibrary.new()
						var copy := anim.duplicate()
						copy.loop_mode = Animation.LOOP_LINEAR
						new_lib.add_animation(anim_name, copy)
						_player.add_animation_library(anim_name, new_lib)
					elif anim and not _player.has_animation(a_name):
						var new_lib2 := AnimationLibrary.new()
						var copy2 := anim.duplicate()
						copy2.loop_mode = Animation.LOOP_LINEAR
						new_lib2.add_animation(a_name, copy2)
						_player.add_animation_library(a_name, new_lib2)
		inst.queue_free()

func has(anim_name: String) -> bool:
	if _player == null:
		return false
	return _player.has_animation(anim_name)

func play(anim_name: String, blend: float = 0.15, speed: float = 1.0) -> void:
	if _player == null or not _player.has_animation(anim_name):
		return
	_player.speed_scale = speed
	if _player.current_animation == anim_name and _player.is_playing():
		return
	_player.play(anim_name, blend)

func stop() -> void:
	if _player:
		_player.stop()

func get_current() -> String:
	if _player:
		return _player.current_animation
	return ""
