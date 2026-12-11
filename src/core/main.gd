extends Node3D
## OVERHAUL entry scene: sunset environment, the voxel drift circuit, and the
## game flow — Garage (customize the car) → countdown → time attack with lap
## timing and drift scoring. Quality presets and saves work as before.

const START_POS := Vector3(77.0, 4.2, 48.0)
const START_HEADING := PI

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _chunks: ChunkManager
var _car: VoxelCar
var _cam: RacingCamera
var _hud: RaceHud
var _timer: LapTimer
var _garage: GarageUI
var _race_touch: TouchRaceControls
var _state := "garage"
var _countdown := 0.0

func _ready() -> void:
	add_to_group("main_flow")
	_setup_light_and_sky()
	TimeManager.running = false
	TimeManager.set_time(18.2)

	_chunks = ChunkManager.new()
	_chunks.name = "VoxelChunks"
	add_child(_chunks)

	var track := TrackBuilder.new(_chunks)
	track.name = "Circuit"
	add_child(track)
	track.build()

	_car = VoxelCar.new()
	_car.name = "Car"
	_car.config_node = CarConfig
	add_child(_car)

	_timer = LapTimer.new()
	_timer.name = "LapTimer"
	_timer.car = _car
	add_child(_timer)

	_cam = RacingCamera.new()
	_cam.name = "RaceCamera"
	_cam.target = _car
	add_child(_cam)

	_hud = RaceHud.new()
	_hud.name = "RaceHud"
	_hud.bind(_car, _timer)
	add_child(_hud)

	_garage = GarageUI.new()
	_garage.name = "Garage"
	_garage.drive_pressed.connect(start_race)
	add_child(_garage)

	_race_touch = TouchRaceControls.new()
	_race_touch.name = "RaceTouch"
	add_child(_race_touch)

	_timer.lap_completed.connect(_on_lap)

	_add_safety_floor()
	enter_garage()

	QualityManager.preset_changed.connect(_apply_quality)
	QualityManager.set_preset(QualityManager.current)

	if SaveManager.has_save():
		SaveManager.apply_loaded()
	_car.refresh_config()

func enter_garage() -> void:
	_state = "garage"
	Controls.reset_race_input()
	Controls.input_enabled = false
	_timer.stop()
	_car.reset_at(START_POS, START_HEADING)
	_car.refresh_config()
	_cam.garage_orbit = true
	_garage.visible = true
	_race_touch.visible = false
	_hud.show_countdown("")
	_hud.toast("")

func start_race() -> void:
	if _state != "garage":
		return
	_state = "countdown"
	_countdown = 3.999
	_garage.visible = false
	_cam.garage_orbit = false
	_car.reset_at(START_POS, START_HEADING)
	_cam.snap_behind()
	_hud.show_countdown("3")

func _process(delta: float) -> void:
	if _state == "countdown":
		_countdown -= delta
		if _countdown <= 0.0:
			_state = "race"
			Controls.input_enabled = true
			_timer.start()
			_race_touch.visible = DisplayServer.is_touchscreen_available()
			_hud.show_countdown("GO!")
			get_tree().create_timer(0.7).timeout.connect(
				func() -> void:
					if _state == "race":
						_hud.show_countdown(""))
		else:
			_hud.show_countdown(str(int(ceil(_countdown))))

func _on_lap(time_sec: float, is_best: bool) -> void:
	_hud.toast("LAP %s%s" % [_fmt(time_sec), "  —  NEW BEST!" if is_best else ""])
	get_tree().create_timer(2.0).timeout.connect(
		func() -> void:
			if _state == "race":
				_hud.toast(""))

func _fmt(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]

func _setup_light_and_sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.23, 0.18, 0.36)
	sky_mat.sky_horizon_color = Color(0.99, 0.60, 0.34)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.12, 0.10, 0.13)
	sky_mat.ground_horizon_color = Color(0.95, 0.54, 0.30)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.15

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.93, 0.56, 0.36)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.2

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-14.0, 115.0, 0.0)
	_sun.light_color = Color(1.0, 0.72, 0.50)
	_sun.light_energy = 1.25
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)

func _apply_quality(_preset: String, settings: Dictionary) -> void:
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = float(settings.get("render_scale", 1.0))
		vp.msaa_3d = int(settings.get("msaa_3d", 0))
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.glow_enabled = bool(settings.get("glow", true))
		_world_env.environment.fog_enabled = bool(settings.get("fog", true))
	if _sun != null:
		_sun.shadow_enabled = bool(settings.get("shadows", true))

func _add_safety_floor() -> void:
	var body := StaticBody3D.new()
	body.name = "SafetyFloor"
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	body.add_child(col)
	add_child(body)
