extends Node
class_name DayNightCycle

## Вращает солнце, тонирует небо, включает фонари, гонит погоду.
## Слушает TimeManager (сезоны, погода).

@export var sun: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var street_lights_root: Node3D
@export var rain_particles: GPUParticles3D
@export var snow_particles: GPUParticles3D
@export var fog_volume_path: NodePath

@export var day_sun_energy: float = 1.15
@export var night_sun_energy: float = 0.06
@export var day_ambient_energy: float = 0.6
@export var night_ambient_energy: float = 0.1

const SKY_DAY_TOP := Color(0.32, 0.53, 0.78)
const SKY_DAY_TOP_WINTER := Color(0.45, 0.55, 0.68)
const SKY_DUSK_TOP := Color(0.78, 0.42, 0.28)
const SKY_NIGHT_TOP := Color(0.03, 0.05, 0.12)
const HORIZON_DAY := Color(0.65, 0.68, 0.75)
const HORIZON_DAY_WINTER := Color(0.72, 0.76, 0.82)
const HORIZON_DUSK := Color(0.9, 0.55, 0.35)
const HORIZON_NIGHT := Color(0.06, 0.08, 0.16)

var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _lights: Array[Light3D] = []
var _base_fog_density: float = 0.002
var _current_weather: String = "clear"
var _weather_blend: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if world_env and world_env.environment:
		_env = world_env.environment
		if _env.sky:
			_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
		_base_fog_density = _env.fog_density
	if street_lights_root:
		_collect_lights(street_lights_root)
	TimeManager.minute_passed.connect(_on_minute)
	TimeManager.weather_changed.connect(_on_weather_changed)
	_current_weather = TimeManager.current_weather
	_setup_weather_emitters()
	_apply()

func _collect_lights(root: Node) -> void:
	for c in root.get_children():
		if c is Light3D:
			_lights.append(c)
		_collect_lights(c)

func _setup_weather_emitters() -> void:
	if rain_particles:
		rain_particles.emitting = false
	if snow_particles:
		snow_particles.emitting = false

func _on_minute(_h: int, _m: int) -> void:
	_apply()

func _on_weather_changed(w: String) -> void:
	_current_weather = w
	_weather_blend = 0.0
	_update_weather_emitters()

func _update_weather_emitters() -> void:
	if rain_particles:
		rain_particles.emitting = _current_weather == "rain"
	if snow_particles:
		snow_particles.emitting = _current_weather == "snow"

func _apply() -> void:
	var day_frac := TimeManager.time_of_day / 86400.0
	var sun_angle := (day_frac - 0.25) * TAU
	var elevation := sin(sun_angle)
	if sun:
		sun.rotation = Vector3(-sun_angle, deg_to_rad(-35.0), 0.0)
		var t := clampf(elevation, 0.0, 1.0)
		var energy_mult := 1.0
		match _current_weather:
			"rain": energy_mult = 0.55
			"cloudy": energy_mult = 0.7
			"snow": energy_mult = 0.65
			"fog": energy_mult = 0.5
		sun.light_energy = lerpf(night_sun_energy, day_sun_energy * energy_mult, t)
		sun.light_color = _sun_color(elevation)
	if _env:
		var amb := clampf(elevation * 0.5 + 0.5, 0.0, 1.0)
		_env.ambient_light_energy = lerpf(night_ambient_energy, day_ambient_energy, amb)
		_update_fog()
	_update_sky(day_frac)
	_update_street_lights()
	_update_particles_visibility()

func _sun_color(elev: float) -> Color:
	var warm := Color(1.0, 0.55, 0.25)
	var white := Color(1.0, 0.96, 0.86)
	var base := warm.lerp(white, clampf(elev * 2.2, 0.0, 1.0))
	match _current_weather:
		"rain": return base.lerp(Color(0.7, 0.75, 0.85), 0.35)
		"snow": return base.lerp(Color(0.85, 0.9, 0.98), 0.3)
		"fog": return base.lerp(Color(0.8, 0.8, 0.82), 0.4)
	return base

func _update_fog() -> void:
	if _env == null:
		return
	var density := _base_fog_density
	var col := Color(0.7, 0.75, 0.82)
	match _current_weather:
		"rain":
			density = 0.006
			col = Color(0.52, 0.56, 0.62)
		"fog":
			density = 0.018
			col = Color(0.74, 0.76, 0.8)
		"snow":
			density = 0.01
			col = Color(0.86, 0.9, 0.94)
		"cloudy":
			density = 0.004
			col = Color(0.68, 0.72, 0.78)
	_env.fog_density = density
	_env.fog_light_color = col

func _update_sky(day_frac: float) -> void:
	if _sky_mat == null:
		return
	var elev := sin((day_frac - 0.25) * TAU)
	var season := TimeManager.get_season()
	var top_day := SKY_DAY_TOP_WINTER if season == "winter" else SKY_DAY_TOP
	var hor_day := HORIZON_DAY_WINTER if season == "winter" else HORIZON_DAY
	var horizon_t := clampf(elev * 2.0 + 0.3, 0.0, 1.0)
	var top_col: Color
	var hor_col: Color
	if elev > 0.0:
		top_col = SKY_DUSK_TOP.lerp(top_day, clampf(elev * 1.6, 0.0, 1.0))
		hor_col = HORIZON_DUSK.lerp(hor_day, horizon_t)
	else:
		top_col = SKY_NIGHT_TOP.lerp(SKY_DUSK_TOP, clampf((elev + 0.4) * 2.5, 0.0, 1.0))
		hor_col = HORIZON_NIGHT.lerp(HORIZON_DUSK, clampf((elev + 0.4) * 2.5, 0.0, 1.0))
	match _current_weather:
		"rain":
			top_col = top_col.lerp(Color(0.3, 0.33, 0.38), 0.5)
			hor_col = hor_col.lerp(Color(0.42, 0.45, 0.5), 0.5)
		"snow":
			top_col = top_col.lerp(Color(0.7, 0.74, 0.8), 0.35)
			hor_col = hor_col.lerp(Color(0.82, 0.85, 0.88), 0.35)
		"fog":
			top_col = top_col.lerp(Color(0.62, 0.64, 0.68), 0.45)
			hor_col = hor_col.lerp(Color(0.72, 0.74, 0.77), 0.45)
		"cloudy":
			top_col = top_col.lerp(Color(0.5, 0.53, 0.58), 0.25)
			hor_col = hor_col.lerp(Color(0.6, 0.62, 0.66), 0.25)
	_sky_mat.sky_top_color = top_col
	_sky_mat.sky_horizon_color = hor_col
	_sky_mat.ground_horizon_color = hor_col
	_sky_mat.ground_bottom_color = HORIZON_NIGHT

func _update_street_lights() -> void:
	var night := TimeManager.is_night()
	for l in _lights:
		l.visible = night

func _update_particles_visibility() -> void:
	if rain_particles:
		rain_particles.visible = _current_weather == "rain"
	if snow_particles:
		snow_particles.visible = _current_weather == "snow"
