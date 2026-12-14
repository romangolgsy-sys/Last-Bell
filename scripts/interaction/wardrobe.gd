extends Interactable
class_name Wardrobe

## Шкаф. E — циклично меняет цвет тела игрока.
## Реально — экипирует ClothingData из инвентаря или случайный цвет.

signal outfit_changed(color: Color)

@export var outfit_colors: Array = [
	Color(0.55, 0.62, 0.72),
	Color(0.7, 0.3, 0.3),
	Color(0.3, 0.55, 0.35),
	Color(0.35, 0.35, 0.4),
	Color(0.8, 0.7, 0.35)
]

var _current_idx: int = 0

func _ready() -> void:
	prompt = "Переодеться"
	interacted.connect(_on_interacted)

func _on_interacted(player: Node3D) -> void:
	_current_idx = (_current_idx + 1) % outfit_colors.size()
	var col: Color = outfit_colors[_current_idx]
	_apply_to_player(player, col)
	outfit_changed.emit(col)

func _apply_to_player(player: Node3D, color: Color) -> void:
	var mesh := player.get_node_or_null("BodyMesh") as MeshInstance3D
	if mesh == null:
		mesh = MeshInstance3D.new()
		mesh.name = "BodyMesh"
		var cm := CapsuleMesh.new()
		cm.radius = 0.32
		cm.height = 1.7
		mesh.mesh = cm
		mesh.position.y = 0.85
		player.add_child(mesh)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
