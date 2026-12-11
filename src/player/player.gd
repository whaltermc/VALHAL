class_name Player
extends CharacterBody3D
## Voxel student character: CharacterBody3D with a procedurally built figure.
## Moves relative to the camera from the joystick/keyboard, walks with a simple
## procedural limb swing, and jumps. Original character design.

const SPEED := 4.2
const ACCEL := 14.0
const GRAVITY := 18.0
const JUMP_SPEED := 6.5

const SKIN := Color(0.91, 0.72, 0.58)
const HAIR := Color(0.16, 0.12, 0.10)
const POLO := Color(0.95, 0.94, 0.90)
const PANTS := Color(0.16, 0.20, 0.32)
const SATCHEL := Color(0.55, 0.38, 0.22)

var _body: Node3D
var _limbs: Array[Node3D] = []
var _walk_phase := 0.0

func _ready() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.7, 0.55)
	col.shape = box
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	_body = Node3D.new()
	_body.name = "Figure"
	add_child(_body)

	_leg(Vector3(-0.15, 0.75, 0.0))
	_leg(Vector3(0.15, 0.75, 0.0))
	_box(_body, Vector3(0.56, 0.62, 0.30), POLO, Vector3(0.0, 1.06, 0.0))
	_box(_body, Vector3(0.60, 0.10, 0.32), Color(0.85, 0.83, 0.78), Vector3(0.0, 1.34, 0.0))
	_arm(Vector3(-0.37, 1.30, 0.0))
	_arm(Vector3(0.37, 1.30, 0.0))
	_box(_body, Vector3(0.44, 0.42, 0.42), SKIN, Vector3(0.0, 1.63, 0.0))
	_box(_body, Vector3(0.48, 0.16, 0.46), HAIR, Vector3(0.0, 1.88, 0.0))
	_box(_body, Vector3(0.48, 0.30, 0.10), HAIR, Vector3(0.0, 1.70, -0.20))
	_box(_body, Vector3(0.10, 0.34, 0.22), SATCHEL, Vector3(-0.34, 1.02, 0.0))

func _leg(hip: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.position = hip
	_body.add_child(pivot)
	_box(pivot, Vector3(0.22, 0.75, 0.24), PANTS, Vector3(0.0, -0.375, 0.0))
	_limbs.append(pivot)

func _arm(shoulder: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.position = shoulder
	_body.add_child(pivot)
	_box(pivot, Vector3(0.16, 0.58, 0.20), POLO, Vector3(0.0, -0.29, 0.0))
	_box(pivot, Vector3(0.14, 0.12, 0.16), SKIN, Vector3(0.0, -0.62, 0.0))
	_limbs.append(pivot)

func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)

func _physics_process(delta: float) -> void:
	var input := Controls.get_move_vector()
	var cam := get_viewport().get_camera_3d()
	var dir := Vector3.ZERO
	if cam != null and input.length_squared() > 0.01:
		var forward := -cam.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := cam.global_transform.basis.x
		right.y = 0.0
		right = right.normalized()
		dir = (right * input.x + forward * -input.y)
		if dir.length_squared() > 1.0:
			dir = dir.normalized()

	var target := dir * SPEED
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)
	velocity.y -= GRAVITY * delta
	if Controls.consume_jump() and is_on_floor():
		velocity.y = JUMP_SPEED
	move_and_slide()

	var planar := Vector2(velocity.x, velocity.z).length()
	if dir.length_squared() > 0.01:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(dir.x, dir.z), 12.0 * delta)
	_walk_phase += delta * (4.0 + planar * 2.6)
	var swing := sin(_walk_phase) * clampf(planar / SPEED, 0.0, 1.0) * 0.65
	if _limbs.size() == 4:
		_limbs[0].rotation.x = swing
		_limbs[1].rotation.x = -swing
		_limbs[2].rotation.x = -swing
		_limbs[3].rotation.x = swing
