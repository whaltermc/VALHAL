extends Node3D
## Milestone 1 entry scene. Wires up sky/sun/environment, builds the voxel street
## block, starts the threaded chunk mesher, sets up the cinematic camera and HUD,
## and applies quality presets. Player, controls and gameplay arrive in Milestone 2.

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _rig: CinematicCamera
var _chunks: ChunkManager
var _hud: HudOverlay
var _weather: WeatherManager
var _director: ChapterDirector
var _neda: Npc
var _kiko: Npc

func _ready() -> void:
	_register_actions()
	_setup_light_and_sky()

	_chunks = ChunkManager.new()
	_chunks.name = "VoxelChunks"
	add_child(_chunks)

	var builder := WorldBuilder.new(_chunks)
	builder.name = "StreetBlock"
	add_child(builder)
	builder.build()

	var focus := Marker3D.new()
	focus.name = "CameraFocus"
	focus.position = Vector3(48.0, 4.5, 47.0)
	add_child(focus)

	_rig = CinematicCamera.new()
	_rig.name = "CameraRig"
	add_child(_rig)

	var player := Player.new()
	player.name = "Player"
	player.position = Vector3(48.0, 6.0, 46.0)
	add_child(player)
	_rig.target = player
	Controls.input_enabled = false
	_rig.intro_finished.connect(func() -> void: Controls.input_enabled = true)
	_rig.play_intro_shot()

	_spawn_npcs()

	var interactions := InteractionManager.new()
	interactions.name = "Interactions"
	add_child(interactions)

	var dialogue := DialogueUI.new()
	dialogue.name = "Dialogue"
	add_child(dialogue)

	_hud = HudOverlay.new()
	_hud.name = "Hud"
	_hud.chunk_manager = _chunks
	add_child(_hud)

	var touch := TouchControls.new()
	touch.name = "TouchControls"
	add_child(touch)

	var phone := PhoneUI.new()
	phone.name = "Phone"
	add_child(phone)

	var host := MinigameHost.new()
	host.name = "MinigameHost"
	add_child(host)

	var director := ChapterDirector.new()
	director.name = "Chapter1"
	add_child(director)
	_director = director
	director.register_target("neda", _neda)
	director.register_target("kiko", _kiko)

	var shed := Hotspot.new()
	shed.name = "ShedHotspot"
	shed.setup("shed", "Tap to listen", "", "signal")
	shed.position = Vector3(80.0, 4.0, 53.5)
	add_child(shed)
	director.register_hotspot(shed, ["shed"])
	director.register_target("shed", shed)

	var flicker := OmniLight3D.new()
	flicker.position = Vector3(80.0, 6.2, 53.5)
	flicker.light_color = Color(0.95, 0.85, 0.55)
	flicker.omni_range = 9.0
	flicker.light_energy = 0.0
	add_child(flicker)
	var blink := flicker.create_tween().set_loops()
	blink.tween_property(flicker, "light_energy", 2.2, 0.07)
	blink.tween_interval(0.5)
	blink.tween_property(flicker, "light_energy", 0.4, 0.05)
	blink.tween_interval(0.9)

	var door := Hotspot.new()
	door.name = "HomeHotspot"
	door.setup("home", "Tap to go home", "letter", "")
	door.position = Vector3(83.0, 4.0, 40.5)
	add_child(door)
	director.register_hotspot(door, ["home"])
	director.register_target("home", door)

	director.load_chapter("res://data/story/chapter1.json")

	_add_safety_floor()

	QualityManager.preset_changed.connect(_apply_quality)
	QualityManager.set_preset(QualityManager.current)

	if SaveManager.has_save():
		SaveManager.apply_loaded()

func _spawn_npcs() -> void:
	var neda := Npc.new()
	neda.name = "AlingNeda"
	neda.setup("Aling Neda", "aling_neda", {
		"skin": Color(0.88, 0.68, 0.55),
		"hair": Color(0.62, 0.60, 0.58),
		"top": Color(0.85, 0.55, 0.62),
		"bottom": Color(0.45, 0.30, 0.38),
		"hair_bun": true,
	}, PI)
	neda.position = Vector3(9.5, 4.0, 54.5)
	add_child(neda)
	_neda = neda

	var kiko := Npc.new()
	kiko.name = "Kiko"
	kiko.setup("Kiko", "kiko", {
		"skin": Color(0.82, 0.62, 0.48),
		"hair": Color(0.10, 0.09, 0.09),
		"top": Color(0.18, 0.18, 0.20),
		"bottom": Color(0.30, 0.33, 0.38),
		"satchel": true,
	}, 0.0)
	kiko.position = Vector3(50.0, 4.0, 43.5)
	add_child(kiko)
	_kiko = kiko

func _add_safety_floor() -> void:
	var body := StaticBody3D.new()
	body.name = "SafetyFloor"
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	body.add_child(col)
	add_child(body)

func _register_actions() -> void:
	_ensure_action("toggle_overlay", [KEY_TAB])
	_ensure_action("cycle_quality", [KEY_F])
	_ensure_action("toggle_phone", [KEY_P])
	_ensure_action("cycle_weather", [KEY_G])

const WEATHER_ORDER := ["clear", "cloudy", "rain"]
var _weather_idx := 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_weather") and _weather != null:
		_weather_idx = (_weather_idx + 1) % WEATHER_ORDER.size()
		_weather.set_weather(WEATHER_ORDER[_weather_idx])

func _ensure_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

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
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.2

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-18.0, 130.0, 0.0)
	_sun.light_color = Color(1.0, 0.72, 0.50)
	_sun.light_energy = 1.3
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)

	_weather = WeatherManager.new()
	_weather.name = "Weather"
	_weather.setup(env, _sun, sky_mat, _chunks)
	add_child(_weather)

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
	if _weather != null:
		_weather.apply_quality(settings)
