class_name VoxelCar
extends CharacterBody3D
## Arcade drift car in FR Legends spirit: heading-based physics with a
## forward/lateral grip split (handbrake breaks rear grip to kick the tail
## out), speed-sensitive steering, and a fully procedural voxel-styled body —
## paintable panels, colored rims, spinning and steering wheels with camber,
## cosmetic body roll and slip-angle drift stance.

signal crashed

const MAX_SPEED := 34.0
const REVERSE_SPEED := 9.0
const ENGINE_ACCEL := 15.0
const BRAKE_DECEL := 26.0
const DRAG := 0.45
const GRIP := 9.0
const GRIP_DRIFT := 2.6
const GRIP_HANDBRAKE := 1.4

var config_node = null

var _heading := 0.0
var _steer := 0.0
var _drift_score := 0.0
var _drifting := false

var _root: Node3D
var _body: Node3D
var _wheels: Array = []
var _spoiler: Node3D
var _panels: Array = []
var _rims: Array = []

func _ready() -> void:
	add_to_group("car")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.1, 4.0)
	col.shape = box
	col.position = Vector3(0.0, 0.55, 0.0)
	add_child(col)

	_root = Node3D.new()
	add_child(_root)
	_build_body()
	_build_wheels()
	_apply_config()

func _build_body() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	_root.add_child(_body)
	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = Color(0.75, 0.22, 0.17)
	paint_mat.roughness = 0.35
	paint_mat.metallic = 0.35
	_panels.append(paint_mat)

	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.09, 0.09, 0.11)
	dark.roughness = 0.6
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.16, 0.22, 0.85)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	glass.metallic = 0.4

	_add_box(_body, Vector3(1.8, 0.34, 4.1), Vector3(0, 0.42, 0), paint_mat)
	_add_box(_body, Vector3(1.86, 0.20, 1.1), Vector3(0, 0.62, -1.45), dark)
	_add_box(_body, Vector3(1.86, 0.20, 0.9), Vector3(0, 0.62, 1.55), dark)
	_add_box(_body, Vector3(1.5, 0.5, 1.9), Vector3(0, 0.86, -0.1), paint_mat)
	_add_box(_body, Vector3(1.42, 0.4, 1.7), Vector3(0, 0.92, -0.1), glass)
	_add_box(_body, Vector3(1.7, 0.14, 0.5), Vector3(0, 0.68, 2.05), dark)
	_spoiler = Node3D.new()
	_body.add_child(_spoiler)
	_add_box(_spoiler, Vector3(1.7, 0.08, 0.5), Vector3(0, 1.06, 1.9), paint_mat)
	_add_box(_spoiler, Vector3(0.12, 0.3, 0.12), Vector3(-0.7, 0.9, 1.9), dark)
	_add_box(_spoiler, Vector3(0.12, 0.3, 0.12), Vector3(0.7, 0.9, 1.9), dark)

func _build_wheels() -> void:
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.07, 0.07, 0.08)
	tire_mat.roughness = 0.9
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.95, 0.95, 0.95)
	rim_mat.metallic = 0.8
	rim_mat.roughness = 0.25
	_rims.append(rim_mat)

	var positions := [
		Vector3(-0.88, 0.34, -1.35), Vector3(0.88, 0.34, -1.35),
		Vector3(-0.88, 0.34, 1.4), Vector3(0.88, 0.34, 1.4),
	]
	for i in positions.size():
		var steer_pivot := Node3D.new()
		steer_pivot.position = positions[i]
		_body.add_child(steer_pivot)
		var spin := Node3D.new()
		spin.position = Vector3.ZERO
		steer_pivot.add_child(spin)
		var tire := _add_box(spin, Vector3(0.62, 0.62, 0.62), Vector3.ZERO, tire_mat)
		var rim := _add_box(spin, Vector3(0.66, 0.4, 0.4), Vector3.ZERO, rim_mat)
		_wheels.append({"pivot": steer_pivot, "spin": spin, "front": i < 2})
		if i >= 2:
			steer_pivot.rotation.z = 0.0

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _apply_config() -> void:
	if config_node == null:
		return
	(_panels[0] as StandardMaterial3D).albedo_color = config_node.paint
	(_rims[0] as StandardMaterial3D).albedo_color = config_node.rim
	_spoiler.visible = config_node.spoiler
	var camber := deg_to_rad(config_node.camber_deg)
	for w in _wheels:
		(w["pivot"] as Node3D).rotation.z = camber if w["front"] else camber * 0.5

func refresh_config() -> void:
	_apply_config()

func reset_at(pos: Vector3, heading: float) -> void:
	global_position = pos
	_heading = heading
	rotation.y = heading
	velocity = Vector3.ZERO
	_steer = 0.0

func get_drift_score() -> float:
	return _drift_score

func is_drifting() -> bool:
	return _drifting

func get_kmh() -> float:
	return velocity.length() * 3.6

func _physics_process(delta: float) -> void:
	var steer_input := Controls.get_race_input()
	var throttle: float = steer_input["throttle"]
	var brake: float = steer_input["brake"]
	var steer_axis: float = steer_input["steer"]
	var handbrake: bool = steer_input["handbrake"]

	var speed := velocity.length()
	var steer_max := lerpf(0.55, 0.16, clampf(speed / MAX_SPEED, 0.0, 1.0))
	var target_steer := steer_axis * steer_max
	_steer = lerpf(_steer, target_steer, 10.0 * delta)

	var forward := Vector3(-sin(_heading), 0.0, -cos(_heading))
	var right := Vector3(cos(_heading), 0.0, -sin(_heading))
	var v_forward := velocity.dot(forward)
	var v_lateral := velocity.dot(right)

	v_forward += throttle * ENGINE_ACCEL * delta
	if brake > 0.0:
		if v_forward > 0.5:
			v_forward -= brake * BRAKE_DECEL * delta
		else:
			v_forward -= brake * ENGINE_ACCEL * 0.6 * delta
	v_forward = clampf(v_forward, -REVERSE_SPEED, MAX_SPEED)
	v_forward -= v_forward * DRAG * delta
	if absf(throttle) < 0.01 and brake < 0.01:
		v_forward = move_toward(v_forward, 0.0, 3.0 * delta)

	var grip := GRIP
	if handbrake:
		grip = GRIP_HANDBRAKE
	elif absf(v_lateral) > 3.5 and speed > 6.0:
		grip = GRIP_DRIFT
	v_lateral *= exp(-grip * delta)

	_heading -= _steer * clampf(v_forward / 8.0, -1.0, 1.0) * 1.6 * delta
	velocity = forward * v_forward + right * v_lateral

	velocity.y -= 18.0 * delta
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	rotation.y = _heading

	_drifting = absf(v_lateral) > 3.0 and speed > 8.0
	if _drifting:
		_drift_score += absf(v_lateral) * speed * delta * 0.5

	var slip := atan2(v_lateral, maxf(absf(v_forward), 2.0))
	_body.rotation.y = lerpf(_body.rotation.y, clampf(slip * 0.6, -0.5, 0.5), 6.0 * delta)
	_body.rotation.z = lerpf(_body.rotation.z, clampf(-_steer * speed * 0.012, -0.09, 0.09), 5.0 * delta)
	_body.rotation.x = lerpf(_body.rotation.x,
			clampf((throttle - brake) * -0.03 + (BRAKE_DECEL * brake * delta * 0.4), -0.05, 0.05), 5.0 * delta)

	var spin_speed := v_forward / 0.31
	for w in _wheels:
		(w["spin"] as Node3D).rotation.x -= spin_speed * delta
		if w["front"]:
			(w["pivot"] as Node3D).rotation.y = -_steer * 1.4
