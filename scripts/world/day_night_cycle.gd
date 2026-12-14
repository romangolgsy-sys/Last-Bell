extends Node
class_name DayNightCycle

## Вращает солнце по игровому времени, тонирует небо, включает фонари.
## Вешается на Main, работает с WorldEnvironment/Sun из main.tscn.

@export var sun: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var street_lights_root: Node3D

@export var day_sun_energy: float = 1.15
@export var night_sun_energy: float = 0.08
@export var day_ambient_energy: float = 0.6
@export var night_ambient_energy: float = 0.12

const SKY_DAY_TOP := Color(0.32, 0.53, 0.78)
const SKY_DUSK_TOP := Color(0.78, 0.42, 0.28)
const SKY_NIGHT_TOP := Color(0.03, 0.05, 0.12)
const HORIZON_DAY := Color(0.65, 0.68, 0.75)
const HORIZON_DUSK := Color(0.9, 0.55, 0.35)
const HORIZON_NIGHT := Color(0.06, 0.08, 0.16)

var _sky_mat: ProceduralSkyMaterial
var _lights: Array[Light3D] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if world_env and world_env.environment and world_env.environment.sky:
		_sky_mat = world_env.environment.sky.sky_material as ProceduralSkyMaterial
	if street_lights_root:
		_collect_lights(street_lights_root)
	TimeManager.minute_passed.connect(_on_minute)
	_apply()

func _collect_lights(root: Node) -> void:
	for c in root.get_children():
		if c is Light3D:
			_lights.append(c)
		_collect_lights(c)

func _on_minute(_h: int, _m: int) -> void:
	_apply()

func _apply() -> void:
	var day_frac := TimeManager.time_of_day / 86400.0
	var sun_angle := (day_frac - 0.25) * TAU
	if sun:
		sun.rotation = Vector3(-sun_angle, deg_to_rad(-35.0), 0.0)
		var elevation := sin(sun_angle)
		var t := clampf(elevation, 0.0, 1.0)
		sun.light_energy = lerpf(night_sun_energy, day_sun_energy, t)
		sun.light_color = _sun_color(elevation)
	if world_env and world_env.environment:
		var env := world_env.environment
		var amb := clampf(sin(sun_angle) * 0.5 + 0.5, 0.0, 1.0)
		env.ambient_light_energy = lerpf(night_ambient_energy, day_ambient_energy, amb)
	_update_sky(day_frac)
	_update_street_lights()

func _sun_color(elev: float) -> Color:
	var warm := Color(1.0, 0.55, 0.25)
	var white := Color(1.0, 0.96, 0.86)
	return warm.lerp(white, clampf(elev * 2.2, 0.0, 1.0))

func _update_sky(day_frac: float) -> void:
	if _sky_mat == null:
		return
	var elev := sin((day_frac - 0.25) * TAU)
	var horizon_t := clampf(elev * 2.0 + 0.3, 0.0, 1.0)
	var top_col: Color
	var hor_col: Color
	if elev > 0.0:
		top_col = SKY_DUSK_TOP.lerp(SKY_DAY_TOP, clampf(elev * 1.6, 0.0, 1.0))
		hor_col = HORIZON_DUSK.lerp(HORIZON_DAY, horizon_t)
	else:
		top_col = SKY_NIGHT_TOP.lerp(SKY_DUSK_TOP, clampf((elev + 0.4) * 2.5, 0.0, 1.0))
		hor_col = HORIZON_NIGHT.lerp(HORIZON_DUSK, clampf((elev + 0.4) * 2.5, 0.0, 1.0))
	_sky_mat.sky_top_color = top_col
	_sky_mat.sky_horizon_color = hor_col
	_sky_mat.ground_horizon_color = hor_col
	_sky_mat.ground_bottom_color = HORIZON_NIGHT

func _update_street_lights() -> void:
	var on := TimeManager.is_night()
	for l in _lights:
		l.visible = on
