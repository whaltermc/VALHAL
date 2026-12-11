class_name Landmark
extends StaticBody3D
## A discoverable place in San Vicente — a plaque on a post you can tap.
## First discovery marks a story flag (persisted by SaveManager), fires a
## cinematic camera beat and shows the info plaque; afterwards the plaque can
## be re-read anytime.

@export var landmark_id := ""
@export var title := ""
@export var body := ""

var _post: Node3D
var _ring: MeshInstance3D
var _prompt: Label3D

func setup(id: String, display_title: String, text: String) -> void:
	landmark_id = id
	title = display_title
	body = text

func _ready() -> void:
	add_to_group("landmarks")
	collision_layer = 2
	collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 3.0, 2.4)
	col.shape = box
	col.position = Vector3(0.0, 1.5, 0.0)
	add_child(col)

	_post = Node3D.new()
	add_child(_post)
	var pole := MeshInstance3D.new()
	var pole_mesh := BoxMesh.new()
	pole_mesh.size = Vector3(0.16, 2.6, 0.16)
	pole.mesh = pole_mesh
	pole.position = Vector3(0.0, 1.3, 0.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.32, 0.20)
	pole.material_override = wood
	_post.add_child(pole)

	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(1.5, 0.9, 0.08)
	board.mesh = board_mesh
	board.position = Vector3(0.0, 2.2, 0.0)
	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.95, 0.90, 0.78)
	board.material_override = board_mat
	_post.add_child(board)

	_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.85
	ring_mesh.outer_radius = 1.0
	_ring.mesh = ring_mesh
	_ring.position = Vector3(0.0, 0.12, 0.0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.99, 0.78, 0.36)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.99, 0.70, 0.30)
	ring_mat.emission_energy_multiplier = 1.6
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	_prompt = Label3D.new()
	_prompt.text = "Tap to read"
	_prompt.position = Vector3(0.0, 3.1, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 34
	_prompt.outline_size = 8
	_prompt.modulate = Color(1.0, 0.95, 0.80)
	_prompt.outline_modulate = Color(0.08, 0.06, 0.10)
	_prompt.visible = false
	add_child(_prompt)

func is_discovered() -> bool:
	return StoryFlags.has_flag("lm_" + landmark_id)

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var close := global_position.distance_to(player.global_position) < 6.0
	_prompt.visible = close and not is_discovered()
	_ring.visible = not is_discovered()
	if _ring.visible:
		_ring.rotate_y(delta * 1.2)

func interact() -> void:
	var first := not is_discovered()
	if first:
		StoryFlags.set_flag("lm_" + landmark_id)
		EventBus.landmark_discovered.emit(landmark_id)
	EventBus.plaque_requested.emit(title, body, "lm_" + landmark_id)
