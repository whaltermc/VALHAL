class_name Player
extends CharacterBody3D
## Voxel student character: CharacterBody3D with a procedurally built figure.
## Moves relative to the camera from the joystick/keyboard, walks with a simple
## procedural limb swing, and jumps. Original character design.

const SPEED := 4.2
const ACCEL := 14.0
const GRAVITY := 18.0
const JUMP_SPEED := 6.5

const PALETTE := {
	"skin": Color(0.91, 0.72, 0.58),
	"hair": Color(0.16, 0.12, 0.10),
	"top": Color(0.95, 0.94, 0.90),
	"bottom": Color(0.16, 0.20, 0.32),
	"accent": Color(0.55, 0.38, 0.22),
	"satchel": true,
}

var _figure: VoxelFigure
var _walk_phase := 0.0
var _chunks: ChunkManager

func _ready() -> void:
	add_to_group("player")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.7, 0.55)
	col.shape = box
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	_figure = VoxelFigure.new()
	_figure.name = "Figure"
	add_child(_figure)
	_figure.build(PALETTE)

func _physics_process(delta: float) -> void:
	if _chunks == null:
		_chunks = get_tree().get_first_node_in_group("chunk_manager")
	if _chunks == null or not _chunks.is_ready_at(global_position):
		velocity = Vector3.ZERO
		return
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
		_figure.rotation.y = lerp_angle(_figure.rotation.y, atan2(dir.x, dir.z), 12.0 * delta)
	_walk_phase += delta * (4.0 + planar * 2.6)
	var swing := sin(_walk_phase) * clampf(planar / SPEED, 0.0, 1.0) * 0.65
	_figure.set_walk_swing(swing)
