extends Node
class_name AnimationController

## Вешается на персонажа/модель. Грузит .fbx-анимации и играет по имени.
## Если файла нет — не падает, работает без анимации.

@export var anim_sources: Dictionary = {
	"Idle": "res://assets/anims/idle.fbx",
	"Walking": "res://assets/anims/walking.fbx",
	"Running": "res://assets/anims/running.fbx",
	"Shooting": "res://assets/anims/shooting.fbx",
	"Death": "res://assets/anims/death.fbx"
}
@export var anim_player_path: NodePath = ^"../AnimationPlayer"
@export var auto_bind: bool = true

var _player: AnimationPlayer
var _loaded: Dictionary = {}

func _ready() -> void:
	if auto_bind:
		_player = get_node_or_null(anim_player_path) as AnimationPlayer
		if _player == null:
			_player = _find_anim_player(get_parent())
		_load_anims()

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
					if not _player.has_animation(anim_name):
						_player.add_animation_library(anim_name, _make_lib(anim_name, anim))
		inst.queue_free()

func _make_lib(lib_name: String, anim: Animation) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation(lib_name, anim)
	return lib

func play(anim_name: String, blend: float = 0.15) -> void:
	if _player == null:
		return
	if not _player.has_animation(anim_name):
		return
	if _player.current_animation == anim_name and _player.is_playing():
		return
	_player.play(anim_name, blend)
