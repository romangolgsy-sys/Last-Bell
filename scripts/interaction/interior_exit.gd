extends Interactable
class_name InteriorExit

## Выход из интерьера на улицу. Возвращает в предыдущую сцену через SceneRouter.go_back().

@export var return_scene: String = "res://scenes/world/main.tscn"
@export var return_spawn: String = ""
@export var use_history: bool = false

func _ready() -> void:
	if prompt == "Взаимодействовать":
		prompt = "Выйти"
	interacted.connect(_on_interacted)

func _on_interacted(_player: Node3D) -> void:
	if use_history:
		SceneRouter.go_back()
		return
	SceneRouter.go_to(return_scene, return_spawn)
