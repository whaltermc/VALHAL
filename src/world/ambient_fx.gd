class_name AmbientFX
extends Node3D
## The "imaginary real" layer: drifting cloud shadows, circling birds, dusk
## fireflies over the paddies, mist at the falls, additive light shafts, and
## the animated waterfall plane. Everything here is unshaded/emissive and
## cheap; particle systems are gated by the quality preset.

const FALLS := Vector3(242.5, 4.0, 451.5)
const MAP_CENTER := Vector3(768.0, 0.0, 768.0)

var _clouds: Array = []
var _birds: Array = []
var _fireflies: GPUParticles3D
var _mist: GPUParticles3D
var _shafts: Array = []
var _time := 0.0

func _ready() -> void:
	add_to_group("ambient_fx")
	_build_clouds()
	_build_birds()
	_build_fireflies()
	_build_mist()
	_build_shafts()
	_build_waterfall()

func _build_clouds() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.96, 0.92, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	for i in 7:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		var w := 26.0 + _rand(i, 1) * 22.0
		mesh.size = Vector3(w, 4.0 + _rand(i, 2) * 3.0, 14.0)
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = Vector3(MAP_CENTER.x - 300.0 + _rand(i, 3) * 600.0,
			40.0 + _rand(i, 4) * 12.0, MAP_CENTER.z - 380.0 + _rand(i, 5) * 760.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_clouds.append(mi)

func _build_birds() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.09, 0.10)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 5:
		var bird := Node3D.new()
		add_child(bird)
		var left := MeshInstance3D.new()
		var wing := BoxMesh.new()
		wing.size = Vector3(1.1, 0.06, 0.22)
		left.mesh = wing
		left.material_override = mat
		left.position.x = -0.5
		left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.add_child(left)
		var right := MeshInstance3D.new()
		right.mesh = wing
		right.material_override = mat
		right.position.x = 0.5
		right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.add_child(right)
		_birds.append({"node": bird, "left": left, "right": right,
			"cx": MAP_CENTER.x - 140.0 + _rand(i, 6) * 280.0,
			"cz": MAP_CENTER.z - 140.0 + _rand(i, 7) * 280.0,
			"r": 14.0 + _rand(i, 8) * 12.0, "h": 26.0 + _rand(i, 9) * 8.0,
			"speed": 0.25 + _rand(i, 10) * 0.2, "phase": _rand(i, 11) * TAU})

func _build_fireflies() -> void:
	_fireflies = GPUParticles3D.new()
	_fireflies.amount = 60
	_fireflies.lifetime = 4.0
	_fireflies.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(30.0, 2.5, 30.0)
	mat.direction = Vector3(0, 0.2, 0)
	mat.spread = 60.0
	mat.initial_velocity_min = 0.2
	mat.initial_velocity_max = 0.7
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.4
	mat.scale_max = 1.0
	_fireflies.process_material = mat
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.9, 0.45)
	mmat.emission_enabled = true
	mmat.emission = Color(1.0, 0.85, 0.35)
	mmat.emission_energy_multiplier = 2.4
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mmat
	_fireflies.draw_pass_1 = mesh
	_fireflies.position = Vector3(990.0, 6.0, 765.0)
	add_child(_fireflies)

func _build_mist() -> void:
	_mist = GPUParticles3D.new()
	_mist.amount = 40
	_mist.lifetime = 2.4
	_mist.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(2.0, 0.4, 2.0)
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 25.0
	mat.initial_velocity_min = 0.8
	mat.initial_velocity_max = 1.6
	mat.gravity = Vector3(0, -0.3, 0)
	mat.scale_min = 1.2
	mat.scale_max = 2.4
	_mist.process_material = mat
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.8, 0.8, 0.8)
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.9, 0.95, 1.0, 0.30)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mmat
	_mist.draw_pass_1 = mesh
	_mist.position = FALLS + Vector3(2.5, 0.5, 0.0)
	add_child(_mist)

func _build_shafts() -> void:
	for spec in [
		{"pos": Vector3(245.0, 8.0, 451.5), "rot": Vector3(0.0, 0.0, -24.0), "size": Vector3(10.0, 16.0, 1.0), "s": 0.30},
		{"pos": Vector3(779.0, 7.0, 779.0), "rot": Vector3(-14.0, 0.0, 10.0), "size": Vector3(7.0, 12.0, 1.0), "s": 0.22},
	]:
		var shaft := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = spec["size"]
		shaft.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/fx/light_shaft.gdshader")
		mat.set_shader_parameter("strength", spec["s"])
		shaft.material_override = mat
		shaft.position = spec["pos"]
		shaft.rotation_degrees = spec["rot"]
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft.transparency = 0.4
		add_child(shaft)
		_shafts.append(shaft)

func _build_waterfall() -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.6, 7.0)
	plane.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/fx/waterfall.gdshader")
	plane.material_override = mat
	plane.position = Vector3(FALLS.x - 1.0, 7.0, FALLS.z)
	plane.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

func _rand(i: int, salt: int) -> float:
	return fposmod(sin(float(i * 127 + salt * 311)) * 43758.5453, 1.0)

func _process(delta: float) -> void:
	_time += delta
	for c in _clouds:
		var node: MeshInstance3D = c
		node.position.x += delta * 0.55
		if node.position.x > MAP_CENTER.x + 320.0:
			node.position.x = MAP_CENTER.x - 320.0
	for b in _birds:
		var bird: Node3D = b["node"]
		var ang: float = _time * b["speed"] + b["phase"]
		bird.position = Vector3(b["cx"] + cos(ang) * b["r"], b["h"] + sin(_time * 0.7 + b["phase"]) * 1.2, b["cz"] + sin(ang) * b["r"])
		bird.rotation.y = -ang
		var flap: float = sin(_time * 9.0 + b["phase"]) * 0.5
		(b["left"] as MeshInstance3D).rotation.z = flap
		(b["right"] as MeshInstance3D).rotation.z = -flap
	var dusk := TimeManager.get_hours()
	if _fireflies != null:
		_fireflies.emitting = dusk > 17.6 or dusk < 5.5

func apply_quality(_preset: String, settings: Dictionary) -> void:
	var rain_ok := bool(settings.get("rain", true))
	if _fireflies != null:
		_fireflies.amount = 60 if rain_ok else 0
	if _mist != null:
		_mist.amount = 40 if rain_ok else 0
	for shaft in _shafts:
		(shaft as MeshInstance3D).visible = bool(settings.get("glow", true))
