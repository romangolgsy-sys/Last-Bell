extends NPC
class_name InteriorNPC

## NPC внутри интерьера. Стоит на месте, у него диалог по E.
## Диалог — массив строк, показывается в HUD как субтитр.

@export var dialogue_lines: Array = []
@export var dialogue_repeat: bool = true
@export var role: String = "житель"

func _ready() -> void:
	super._ready()
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Поговорить"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.8, 1.0)
	col.shape = shape
	zone.add_child(col)
	zone.position.y = 1.0
	zone.interacted.connect(_on_talk)
	add_child(zone)

func _on_talk(_player: Node3D) -> void:
	if dialogue_lines.is_empty():
		return
	var line: String = String(dialogue_lines[0])
	var subtitle := get_tree().root.find_child("SubtitleLabel", true, false) as Label
	if subtitle:
		subtitle.text = "«%s»" % line
		subtitle.visible = true
		var t := create_tween()
		t.tween_interval(2.5)
		t.tween_callback(func(): subtitle.visible = false)
