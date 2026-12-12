extends Node3D
## OVERHAUL — San Vicente exploration mode. Builds the whole town map of
## San Vicente, Camarines Norte (4609) as a voxel world, and runs a cinematic
## exploration game: walk out from the Daet road, discover ten landmark
## plaques, chat with townsfolk, and watch the day turn to night over the
## valley. Golden-hour lighting, wadeable river, ambient wildlife.

const SPAWN := Vector3(730.0, 4.5, 768.0)
const LANDMARKS := [
	{"id": "welcome", "title": "Welcome Arch — Daet Road",
		"body": "Nine kilometers west of Daet, the provincial road narrows into town. The arch reads: 'Welcome to San Vicente — Ginhawa sa kagurangan.'",
		"pos": Vector3(753.0, 4.0, 768.0)},
	{"id": "church", "title": "St. Vincent Ferrer Parish",
		"body": "The town's heart. Its patron's feast is kept every last Friday of April — the whole poblacion walks to church behind the band.",
		"pos": Vector3(779.0, 4.0, 779.0)},
	{"id": "plaza", "title": "Plaza ng Bayan",
		"body": "Fountain, acacia shade, and the flagpole. During the Mananap Festival the sky here fills with kites, and the plaza fills with the whole town.",
		"pos": Vector3(778.0, 4.0, 796.0)},
	{"id": "munisipyo", "title": "Munisipyo",
		"body": "The municipal hall of the smallest town in Camarines Norte by population — nine barangays, one big family.",
		"pos": Vector3(796.0, 4.0, 795.0)},
	{"id": "court", "title": "Covered Court",
		"body": "Basketball by day, fiesta stage by night. Every town election, pageant and graduation of your childhood happened under this roof.",
		"pos": Vector3(775.0, 4.0, 814.0)},
	{"id": "market", "title": "Public Market",
		"body": "Rice from Iraya Sur, river fish, coconut, vegetables and handicraft. Vendors call it the loudest calm place in town.",
		"pos": Vector3(760.0, 4.0, 795.0)},
	{"id": "falls", "title": "Mananap Falls",
		"body": "A 20–25 foot curtain of ice-cold water tucked in the forest. A small raft ties near the falls; a ladder climbs the rocks. There is a jumping point — the kids know it.",
		"pos": Vector3(247.0, 4.0, 452.0)},
	{"id": "paddies", "title": "Rice Lands of Iraya Sur",
		"body": "Golden-green grids stitched with bunds. When harvest comes, the valley smells like warm grain and the tricycles run double.",
		"pos": Vector3(990.0, 4.0, 765.0)},
	{"id": "bridge", "title": "Tulay ng Ilog",
		"body": "The river that starts cold at Mananap Falls winds through the whole valley. From this wooden bridge you can watch it slide past the town.",
		"pos": Vector3(625.0, 4.0, 768.0)},
	{"id": "grove", "title": "Coconut Grove, Man-Ogob",
		"body": "Palms in rows like clock hands. Copra days start at dawn; the smoke of drying coconut means somebody's whole week went well.",
		"pos": Vector3(1030.0, 4.0, 500.0)},
]

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _bounce: DirectionalLight3D
var _chunks: ChunkManager
var _rig: CinematicCamera
var _weather: WeatherManager
var _fx: AmbientFX
var _landmarks: Array = []

func _ready() -> void:
	add_to_group("main_flow")
	_register_actions()
	_setup_light_and_sky()
	TimeManager.running = true
	TimeManager.set_time(16.4)

	_chunks = ChunkManager.new()
	_chunks.name = "VoxelChunks"
	add_child(_chunks)

	var town := TownBuilder.new(_chunks)
	town.name = "SanVicente"
	add_child(town)
	town.build()

	_fx = AmbientFX.new()
	_fx.name = "AmbientFX"
	add_child(_fx)

	_weather = WeatherManager.new()
	_weather.name = "Weather"
	_weather.setup(_world_env.environment, _sun, _sky_mat, _chunks)
	add_child(_weather)

	_spawn_player()
	_spawn_landmarks()
	_spawn_npcs()

	var interactions := InteractionManager.new()
	interactions.name = "Interactions"
	add_child(interactions)

	var dialogue := DialogueUI.new()
	dialogue.name = "Dialogue"
	add_child(dialogue)

	var plaque := PlaqueUI.new()
	plaque.name = "PlaqueUI"
	add_child(plaque)

	var hud := ExplorationHud.new()
	hud.name = "ExplorationHud"
	add_child(hud)

	var phone := PhoneUI.new()
	phone.name = "Phone"
	add_child(phone)

	var stats := HudOverlay.new()
	stats.name = "Stats"
	add_child(stats)

	var touch := TouchControls.new()
	touch.name = "TouchControls"
	add_child(touch)

	_add_safety_floor()

	QualityManager.preset_changed.connect(_apply_quality)
	QualityManager.preset_changed.connect(_fx.apply_quality)
	QualityManager.set_preset(QualityManager.current)

	if SaveManager.has_save():
		SaveManager.apply_loaded()
	EventBus.landmark_discovered.connect(_on_landmark_discovered)

func _register_actions() -> void:
	_ensure_action("toggle_overlay", [KEY_TAB])
	_ensure_action("cycle_quality", [KEY_F])
	_ensure_action("toggle_phone", [KEY_P])

func _ensure_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _process(_delta: float) -> void:
	if _chunks == null:
		return
	var p := get_tree().get_first_node_in_group("player")
	if p is Node3D:
		_chunks.stream_around(Vector3i(
			int((p as Node3D).position.x) >> 4, 0,
			int((p as Node3D).position.z) >> 4))

func _on_landmark_discovered(id: String) -> void:
	for spec in LANDMARKS:
		if str(spec["id"]) == id:
			_rig.focus_on(spec["pos"] + Vector3(0.0, 2.5, 0.0), 2.2)
			return

var _sky_mat: ProceduralSkyMaterial

func _spawn_player() -> void:
	_rig = CinematicCamera.new()
	_rig.name = "CameraRig"
	add_child(_rig)

	var player := Player.new()
	player.name = "Player"
	player.position = SPAWN
	player.rotation.y = PI * 0.5
	add_child(player)
	_rig.target = player
	Controls.input_enabled = false
	_rig.intro_finished.connect(func() -> void: Controls.input_enabled = true)
	_rig.play_intro_shot()

func _spawn_landmarks() -> void:
	for spec in LANDMARKS:
		var lm := Landmark.new()
		lm.name = "LM_" + str(spec["id"])
		lm.setup(str(spec["id"]), str(spec["title"]), str(spec["body"]))
		lm.position = spec["pos"]
		add_child(lm)
		_landmarks.append(lm)

func _spawn_npcs() -> void:
	_npc("Mang Rogelio", "mang_rogelio", Vector3(905.0, 4.0, 770.0), PI * 0.5,
		{"skin": Color(0.78, 0.58, 0.44), "hair": Color(0.32, 0.30, 0.28),
			"top": Color(0.90, 0.86, 0.78), "bottom": Color(0.36, 0.44, 0.30)})
	_npc("Aling Bebeng", "aling_bebeng", Vector3(752.0, 4.0, 792.0), PI,
		{"skin": Color(0.82, 0.62, 0.50), "hair": Color(0.20, 0.14, 0.10),
			"top": Color(0.85, 0.55, 0.62), "bottom": Color(0.90, 0.88, 0.80),
			"hair_bun": true})
	_npc("Kuya Jun", "kuya_jun", Vector3(636.0, 4.0, 772.0), PI * 0.75,
		{"skin": Color(0.72, 0.52, 0.40), "hair": Color(0.10, 0.09, 0.09),
			"top": Color(0.30, 0.52, 0.44), "bottom": Color(0.24, 0.26, 0.30)})

func _npc(display_name: String, id: String, pos: Vector3, facing: float, palette: Dictionary) -> void:
	var npc := Npc.new()
	npc.name = display_name.replace(" ", "")
	npc.setup(display_name, id, palette, facing)
	npc.position = pos
	add_child(npc)

func _setup_light_and_sky() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.18, 0.32, 0.62)
	_sky_mat.sky_horizon_color = Color(0.98, 0.68, 0.42)
	_sky_mat.sky_curve = 0.14
	_sky_mat.ground_bottom_color = Color(0.16, 0.18, 0.16)
	_sky_mat.ground_horizon_color = Color(0.86, 0.62, 0.40)
	_sky_mat.sun_angle_max = 30.0
	_sky_mat.sun_curve = 0.12

	var sky := Sky.new()
	sky.sky_material = _sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.3
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.03
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.82, 0.88, 0.89)
	env.fog_density = 0.0026
	env.fog_sky_affect = 0.25

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-38.0, 108.0, 0.0)
	_sun.light_color = Color(1.0, 0.95, 0.85)
	_sun.light_energy = 1.2
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 70.0
	add_child(_sun)

	_bounce = DirectionalLight3D.new()
	_bounce.name = "SkyBounce"
	_bounce.rotation_degrees = Vector3(-24.0, -80.0, 0.0)
	_bounce.light_color = Color(0.55, 0.66, 0.90)
	_bounce.light_energy = 0.28
	_bounce.shadow_enabled = false
	add_child(_bounce)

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
