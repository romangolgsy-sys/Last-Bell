extends Node
## Загрузочная сцена. Короткая пауза и переход в мир.
## Позже здесь будет экран загрузки с 4 картинками и полосой прогресса.

const BOOT_MIN_TIME := 0.5
const MAIN_SCENE := "res://scenes/world/main.tscn"

func _ready() -> void:
	await get_tree().create_timer(BOOT_MIN_TIME).timeout
	SceneRouter.go_to(MAIN_SCENE, "StartSpawn")
