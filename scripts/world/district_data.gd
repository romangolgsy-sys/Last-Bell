extends Resource
class_name DistrictData

## Описание района: тип, размеры сетки, палитра, плотность, точки спавна.
## Используется генератором зданий, скаттерами и менеджером районов.

enum Kind {
	DOWNTOWN,
	INDUSTRIAL,
	SPALNYA,
	PORT,
	AIRPORT,
	RED_LIGHT,
	CASINO,
	PARK,
	SLUMS,
	EMBANKMENT,
	VILLAGE,
	FOREST
}

@export var id: String = "downtown"
@export var display_name: String = "Даунтаун"
@export var kind: Kind = Kind.DOWNTOWN
@export var grid_size: int = 8
@export var block_size: float = 20.0
@export var building_min_height: float = 8.0
@export var building_max_height: float = 40.0
@export var building_footprint: float = 0.7
@export var road_width: float = 6.0
@export var ground_color: Color = Color(0.32, 0.34, 0.36)
@export var building_color: Color = Color(0.45, 0.47, 0.52)
@export var building_density: float = 0.7
@export var tree_density: float = 0.0
@export var spawn_point: Vector3 = Vector3.ZERO
@export var npc_count: int = 0
@export var vehicle_count: int = 0

func _init() -> void:
	pass
