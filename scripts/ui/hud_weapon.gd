extends Control

## Панель оружия: имя, патроны в магазине, индикатор перезарядки.
## Слушает WeaponHolder через bind.

@export var name_label_path: NodePath = ^"NameLabel"
@export var ammo_label_path: NodePath = ^"AmmoLabel"

var _name: Label
var _ammo: Label
var _holder: WeaponHolder

func _ready() -> void:
	_name = get_node_or_null(name_label_path) as Label
	_ammo = get_node_or_null(ammo_label_path) as Label
	visible = false

func bind_holder(h: WeaponHolder) -> void:
	if _holder and _holder.fired.is_connected(_on_fired):
		_holder.fired.disconnect(_on_fired)
	_holder = h
	if _holder:
		if _holder.has_signal("ammo_changed"):
			_holder.ammo_changed.connect(_on_ammo_changed)
		if _holder.has_signal("reload_started"):
			_holder.reload_started.connect(_on_reload_started)
		if _holder.has_signal("reload_finished"):
			_holder.reload_finished.connect(_on_reload_finished)

func _on_ammo_changed(ammo: int, mag: int) -> void:
	visible = true
	if _ammo:
		_ammo.text = "%d / %d" % [ammo, mag]
	if _name and _holder and _holder.get_weapon():
		_name.text = _holder.get_weapon().display_name

func _on_reload_started(w: WeaponData) -> void:
	if _ammo:
		_ammo.text = "перезарядка..."

func _on_reload_finished(w: WeaponData) -> void:
	if _ammo and _holder:
		_ammo.text = "%d / %d" % [_holder.get_ammo(), w.magazine_size]

func _on_fired(_pos: Vector3, _hit: bool) -> void:
	pass
