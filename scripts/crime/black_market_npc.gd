extends NPC
class_name BlackMarketNPC

## Барыга: стоит в переулке, E — открыть чёрный рынок.

@export var black_market_path: NodePath = ^"/root/Main/BlackMarket"

var _bm: BlackMarket

func _ready() -> void:
	super._ready()
	_bm = get_node_or_null(black_market_path) as BlackMarket
	_attach_trade_zone()

func _attach_trade_zone() -> void:
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Чёрный рынок"
	zone.interacted.connect(_on_trade)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.0, 1.4)
	col.shape = shape
	zone.add_child(col)
	zone.position.y = 1.0
	add_child(zone)

func _on_trade(player: Node3D) -> void:
	if _bm == null:
		_bm = get_tree().root.find_child("BlackMarket", true, false) as BlackMarket
	if _bm == null:
		return
	_bm.open_menu(player)
