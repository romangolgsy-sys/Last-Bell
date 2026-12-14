extends Node3D
class_name InteriorGenerator

## Наполняет интерьер-комнату: пол, потолок, стены, свет, NPC, зоны.
## Тип интерьера: shop, cafe, bank, hospital, police.

enum InteriorKind { SHOP, CAFE, BANK, HOSPITAL, POLICE }

@export var kind: InteriorKind = InteriorKind.SHOP
@export var room_size: Vector3 = Vector3(10, 3.2, 10)
@export var exit_scene: String = "res://scenes/world/main.tscn"
@export var exit_spawn: String = "spalnya"

var _npcs: Array = []

func _ready() -> void:
	_build_room()
	_build_lights()
	_build_exit()
	_build_npcs()
	_build_props()

func _build_room() -> void:
	if get_node_or_null("Shell") != null:
		return
	var root := Node3D.new()
	root.name = "Shell"
	add_child(root)
	var mat_floor := StandardMaterial3D.new()
	mat_floor.albedo_color = Color(0.35, 0.33, 0.3)
	mat_floor.roughness = 0.9
	var mat_wall := StandardMaterial3D.new()
	mat_wall.albedo_color = Color(0.55, 0.55, 0.58)
	mat_wall.roughness = 0.85
	_add_box(root, Vector3(room_size.x, 0.2, room_size.z), Vector3(0, -0.1, 0), mat_floor, true)
	_add_box(root, Vector3(room_size.x, 0.2, room_size.z), Vector3(0, room_size.y, 0), mat_wall, false)
	_add_box(root, Vector3(room_size.x, room_size.y, 0.2), Vector3(0, room_size.y * 0.5, room_size.z * 0.5), mat_wall, true)
	_add_box(root, Vector3(room_size.x, room_size.y, 0.2), Vector3(0, room_size.y * 0.5, -room_size.z * 0.5), mat_wall, true)
	_add_box(root, Vector3(0.2, room_size.y, room_size.z), Vector3(room_size.x * 0.5, room_size.y * 0.5, 0), mat_wall, true)
	_add_box(root, Vector3(0.2, room_size.y, room_size.z), Vector3(-room_size.x * 0.5, room_size.y * 0.5, 0), mat_wall, true)

func _add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide: bool) -> void:
	var node: Node3D
	if collide:
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		node = b
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		b.add_child(col)
	else:
		node = Node3D.new()
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	node.add_child(mi)
	node.position = pos
	parent.add_child(node)

func _build_lights() -> void:
	if get_node_or_null("Lights") != null:
		return
	var root := Node3D.new()
	root.name = "Lights"
	add_child(root)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.93, 0.82)
	l.light_energy = 2.0
	l.omni_range = 12.0
	l.position = Vector3(0, room_size.y - 0.4, 0)
	root.add_child(l)

func _build_exit() -> void:
	if get_node_or_null("ExitDoor") != null:
		return
	var exit := Node3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(0, 1.1, room_size.z * 0.5 - 0.3)
	add_child(exit)
	var zone := Interactable.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = true
	zone.prompt = "Выйти"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.2, 0.4)
	col.shape = shape
	zone.add_child(col)
	zone.interacted.connect(_on_exit)
	exit.add_child(zone)

func _on_exit(_player: Node3D) -> void:
	SceneRouter.go_to(exit_scene, exit_spawn)

func _build_npcs() -> void:
	var npc_scene := load("res://scenes/npc/npc.tscn") as PackedScene
	if npc_scene == null:
		return
	var count := 1
	match kind:
		InteriorKind.SHOP: count = 1
		InteriorKind.CAFE: count = 1
		InteriorKind.BANK: count = 2
		InteriorKind.HOSPITAL: count = 2
		InteriorKind.POLICE: count = 2
	for i in count:
		var inst := npc_scene.instantiate()
		var npc := inst as NPC
		if npc == null:
			continue
		npc.position = Vector3(-2.5 + i * 2.5, 0.0, -2.5)
		add_child(npc)
		_npcs.append(npc)

func _build_props() -> void:
	if get_node_or_null("Props") != null:
		return
	var root := Node3D.new()
	root.name = "Props"
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.28, 0.24)
	mat.roughness = 0.9
	match kind:
		InteriorKind.SHOP:
			for i in 3:
				_add_box(root, Vector3(0.9, 0.9, 2.5), Vector3(-2.8 + i * 2.8, 0.45, -3.6), mat, true)
		InteriorKind.CAFE:
			for i in 3:
				_add_box(root, Vector3(1.0, 0.75, 1.0), Vector3(-2.5 + i * 2.5, 0.4, 1.0), mat, true)
		InteriorKind.BANK:
			_add_box(root, Vector3(4.0, 1.0, 0.8), Vector3(0, 0.5, -3.5), mat, true)
		InteriorKind.HOSPITAL:
			for i in 2:
				_add_box(root, Vector3(0.9, 0.6, 2.0), Vector3(-2.8 + i * 5.6, 0.3, -3.0), mat, true)
		InteriorKind.POLICE:
			_add_box(root, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, -3.5), mat, true)
