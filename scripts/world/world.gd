extends Node3D
class_name WorldRoot

signal player_spawned(player: Node3D)
signal district_entered(district_id: String)

const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"

var player: Node3D = null
var detector: InteractDetector = null
var inventory: Inventory = null
var weapon_holder: WeaponHolder = null
var npc_spawner: NpcSpawner = null
var district_manager: DistrictManager = null

func _ready() -> void:
	district_manager = find_child("DistrictManager", true, false) as DistrictManager
	_spawn_player()
	_wire_npc()
	_wire_gunshots()
	_wire_weapon_drawn()
	_bind_hud()

func _spawn_player() -> void:
	var packed: PackedScene = load(PLAYER_SCENE_PATH)
	if packed == null:
		push_error("WorldRoot: не найден player.tscn")
		return
	var inst := packed.instantiate()
	player = inst as Node3D
	if player == null:
		push_error("WorldRoot: player.tscn не Node3D")
		return
	add_child(player)
	player.add_to_group("player")
	detector = player.get_node_or_null("InteractDetector") as InteractDetector
	inventory = player.get_node_or_null("Inventory") as Inventory
	weapon_holder = player.get_node_or_null("WeaponHolder") as WeaponHolder
	var pos := Vector3(0, 1.0, 0)
	if district_manager:
		var req := SceneRouter.spawn_point_name
		if req == "":
			req = "spalnya"
		pos = district_manager.get_spawn_global(req)
	player.global_position = pos
	player_spawned.emit(player)

func _wire_npc() -> void:
	npc_spawner = find_child("NpcSpawner", true, false) as NpcSpawner

func _wire_gunshots() -> void:
	if weapon_holder == null:
		return
	if weapon_holder.has_signal("fired"):
		weapon_holder.fired.connect(_on_gunshot_fired)

func _wire_weapon_drawn() -> void:
	if inventory == null:
		return
	inventory.active_changed.connect(_on_active_changed)

func _on_active_changed(_idx: int) -> void:
	if inventory == null or npc_spawner == null or player == null:
		return
	var active = inventory.get_active()
	if active.is_empty():
		return
	if active.data is WeaponData:
		npc_spawner.notify_weapon_drawn(player)

func _on_gunshot_fired(hit_position: Vector3, _hit: bool) -> void:
	if npc_spawner:
		npc_spawner.notify_gunshot(player.global_position if player else hit_position)

func _bind_hud() -> void:
	if detector:
		var hud_interact := get_node_or_null("HUD/InteractBox") as Control
		if hud_interact and hud_interact.has_method("bind_detector"):
			hud_interact.bind_detector(detector)
	if inventory:
		var hud_inv := get_node_or_null("HUD/InventoryPanel") as Control
		if hud_inv and hud_inv.has_method("bind_inventory"):
			hud_inv.bind_inventory(inventory)
	if weapon_holder:
		var hud_weap := get_node_or_null("HUD/WeaponPanel") as Control
		if hud_weap and hud_weap.has_method("bind_holder"):
			hud_weap.bind_holder(weapon_holder)
	var sm := get_node_or_null("SchoolManager") as SchoolManager
	var jm := get_node_or_null("JobManager") as JobManager
	var hud_school := get_node_or_null("HUD/SchoolHUD") as Control
	if hud_school and hud_school.has_method("bind_school") and sm:
		hud_school.bind_school(sm)
	if hud_school and hud_school.has_method("bind_jobs") and jm:
		hud_school.bind_jobs(jm)
