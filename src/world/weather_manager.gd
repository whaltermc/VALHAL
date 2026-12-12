class_name WeatherManager
extends Node
## Drives time-of-day lighting (tropical midday -> afternoon -> sunset -> night
## keyframes) and weather states (clear / cloudy / rain) with a wet-street
## response in the shared voxel shader. Rain particles are gated by the quality
## preset so Mali devices can run the visual mood without them.

const TIME_KEYFRAMES := [
	{"hour": 12.0, "top": Color(0.28, 0.50, 0.85), "horizon": Color(0.78, 0.88, 0.95),
		"sun": Color(1.0, 0.97, 0.90), "sun_energy": 1.25, "pitch": -55.0,
		"fog": Color(0.80, 0.88, 0.90), "fog_density": 0.0022},
	{"hour": 15.0, "top": Color(0.27, 0.47, 0.83), "horizon": Color(0.85, 0.90, 0.93),
		"sun": Color(1.0, 0.95, 0.85), "sun_energy": 1.2, "pitch": -38.0,
		"fog": Color(0.82, 0.88, 0.89), "fog_density": 0.0026},
	{"hour": 17.5, "top": Color(0.30, 0.42, 0.72), "horizon": Color(0.94, 0.82, 0.62),
		"sun": Color(1.0, 0.90, 0.74), "sun_energy": 1.15, "pitch": -20.0,
		"fog": Color(0.86, 0.83, 0.76), "fog_density": 0.0030},
	{"hour": 18.5, "top": Color(0.20, 0.18, 0.36), "horizon": Color(0.92, 0.62, 0.42),
		"sun": Color(1.0, 0.78, 0.58), "sun_energy": 1.0, "pitch": -14.0,
		"fog": Color(0.72, 0.60, 0.52), "fog_density": 0.0038},
	{"hour": 19.5, "top": Color(0.14, 0.12, 0.28), "horizon": Color(0.72, 0.44, 0.38),
		"sun": Color(1.0, 0.66, 0.50), "sun_energy": 0.75, "pitch": -24.0,
		"fog": Color(0.44, 0.36, 0.40), "fog_density": 0.0055},
	{"hour": 20.5, "top": Color(0.09, 0.09, 0.20), "horizon": Color(0.38, 0.28, 0.38),
		"sun": Color(0.80, 0.74, 0.95), "sun_energy": 0.55, "pitch": -38.0,
		"fog": Color(0.26, 0.24, 0.34), "fog_density": 0.0075},
	{"hour": 21.5, "top": Color(0.07, 0.09, 0.18), "horizon": Color(0.26, 0.22, 0.34),
		"sun": Color(0.62, 0.70, 0.95), "sun_energy": 0.45, "pitch": -55.0,
		"fog": Color(0.14, 0.14, 0.24), "fog_density": 0.009},
]

const WEATHERS := {
	"clear": {"sun_mult": 1.0, "fog_add": 0.0, "dim": 1.0, "wet": 0.0},
	"cloudy": {"sun_mult": 0.65, "fog_add": 0.002, "dim": 0.85, "wet": 0.15},
	"rain": {"sun_mult": 0.42, "fog_add": 0.005, "dim": 0.7, "wet": 1.0},
}

signal weather_changed(id: String)

var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ProceduralSkyMaterial
var _chunks: ChunkManager
var _rain: GPUParticles3D

var _weather := "clear"
var _weather_target := "clear"
var _blend := 1.0
var _wetness := 0.0

func _ready() -> void:
	add_to_group("weather")

func setup(env: Environment, sun: DirectionalLight3D, sky_mat: ProceduralSkyMaterial,
		chunks: ChunkManager) -> void:
	_env = env
	_sun = sun
	_sky_mat = sky_mat
	_chunks = chunks
	_build_rain()

func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 400
	_rain.lifetime = 1.3
	_rain.emitting = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.15, -1.0, 0.1)
	mat.spread = 1.5
	mat.initial_velocity_min = 20.0
	mat.initial_velocity_max = 24.0
	mat.gravity = Vector3.ZERO
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(28.0, 1.0, 28.0)
	_rain.process_material = mat
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.55, 0.03)
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.albedo_color = Color(0.65, 0.70, 0.80, 0.35)
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mesh_mat
	_rain.draw_pass_1 = mesh
	add_child(_rain)

func set_weather(id: String) -> void:
	if not WEATHERS.has(id) or id == _weather_target:
		return
	_weather_target = id
	_blend = 0.0
	weather_changed.emit(id)

func get_weather() -> String:
	return _weather

func apply_quality(settings: Dictionary) -> void:
	var rain_allowed := bool(settings.get("rain", true))
	_rain.amount = 0 if not rain_allowed else (300 if QualityManager.current == "medium" else 550)

func _process(delta: float) -> void:
	if _blend < 1.0:
		_blend = minf(_blend + delta / 5.0, 1.0)
	_weather = _weather_target if _blend >= 1.0 else _weather

	var w_now: Dictionary = WEATHERS[_weather]
	var w_next: Dictionary = WEATHERS[_weather_target]
	var t := smoothstep(0.0, 1.0, _blend)

	var sun_mult: float = lerpf(w_now["sun_mult"], w_next["sun_mult"], t)
	var fog_add: float = lerpf(w_now["fog_add"], w_next["fog_add"], t)
	var dim: float = lerpf(w_now["dim"], w_next["dim"], t)
	var wet_target: float = lerpf(w_now["wet"], w_next["wet"], t)

	var base := _sample_time(TimeManager.get_hours())
	_sky_mat.sky_top_color = _dim_color(base["top"], dim)
	_sky_mat.sky_horizon_color = _dim_color(base["horizon"], dim)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
	_sun.light_color = base["sun"]
	_sun.light_energy = base["sun_energy"] * sun_mult
	_sun.rotation_degrees.x = base["pitch"]
	_env.fog_light_color = base["fog"]
	_env.fog_density = base["fog_density"] + fog_add

	_wetness = move_toward(_wetness, wet_target, delta * 0.2)
	if _chunks != null:
		_chunks.set_wetness(_wetness)

	_rain.emitting = wet_target > 0.5 and _rain.amount > 0
	if _rain.emitting:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_rain.global_position = cam.global_position + Vector3(0.0, 20.0, 0.0)

func _dim_color(c: Color, dim: float) -> Color:
	return c * dim

func _sample_time(hours: float) -> Dictionary:
	var frames := TIME_KEYFRAMES
	if hours <= frames[0]["hour"]:
		return frames[0]
	for i in range(frames.size() - 1):
		var a: Dictionary = frames[i]
		var b: Dictionary = frames[i + 1]
		if hours <= float(b["hour"]):
			var t := inverse_lerp(float(a["hour"]), float(b["hour"]), hours)
			return {
				"top": (a["top"] as Color).lerp(b["top"], t),
				"horizon": (a["horizon"] as Color).lerp(b["horizon"], t),
				"sun": (a["sun"] as Color).lerp(b["sun"], t),
				"sun_energy": lerpf(a["sun_energy"], b["sun_energy"], t),
				"pitch": lerpf(a["pitch"], b["pitch"], t),
				"fog": (a["fog"] as Color).lerp(b["fog"], t),
				"fog_density": lerpf(a["fog_density"], b["fog_density"], t),
			}
	return frames[frames.size() - 1]
