class_name Npc
extends StaticBody3D
## A voxel townsperson the player can tap to talk to. Holds a dialogue id;
## interacting broadcasts it on the EventBus so the DialogueUI picks it up.

@export var npc_name := "???"
@export var dialogue_id := ""

var _figure: VoxelFigure
var _prompt: Label3D

func setup(display_name: String, id: String, palette: Dictionary, facing: float) -> void:
	npc_name = display_name
	dialogue_id = id
	rotation.y = facing
	_figure = VoxelFigure.new()
	add_child(_figure)
	_figure.build(palette)

func _ready() -> void:
	add_to_group("npcs")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.9, 0.7)
	col.shape = box
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

	if _figure == null:
		_figure = VoxelFigure.new()
		add_child(_figure)
		_figure.build({})

	_prompt = Label3D.new()
	_prompt.text = "Tap to talk"
	_prompt.position = Vector3(0.0, 2.4, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 40
	_prompt.outline_size = 8
	_prompt.modulate = Color(1.0, 0.95, 0.85)
	_prompt.outline_modulate = Color(0.1, 0.08, 0.12)
	_prompt.visible = false
	add_child(_prompt)

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		_prompt.visible = false
		return
	_prompt.visible = global_position.distance_to(player.global_position) < 4.5

func interact() -> void:
	if dialogue_id != "":
		EventBus.dialogue_requested.emit(dialogue_id)
