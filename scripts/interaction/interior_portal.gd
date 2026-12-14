extends Interactable
class_name InteriorPortal

## Портал входа в интерьер. E — переход в сцену интерьера.
## Держит путь к сцене и имя точки спавна внутри.

@export var target_scene: String = ""
@export var target_spawn: String = "Entry"
@export var exit_position_offset: Vector3 = Vector3(0, 0, -2)

func _ready() -> void:
	if prompt == "Взаимодействовать":
		prompt = "Войти"
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	if target_scene == "":
		return
	SceneRouter.spawn_point_name = target_spawn
	SceneRouter.go_to(target_scene, target_spawn)
