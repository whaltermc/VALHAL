class_name Hotspot
extends StaticBody3D
## A tap target in the world that is not a person: a door, a waiting shed, a
## shop counter. Inactive hotspots ignore taps and hide their prompt; the
## ChapterDirector activates them per story step. Interacting starts a
## dialogue or requests a minigame through the EventBus.

@export var hotspot_id := ""
@export var hint := "Tap"
@export var dialogue_id := ""
@export var minigame_id := ""

var active := false
var _prompt: Label3D
var _col: CollisionShape3D

func setup(id: String, hint_text: String, with_dialogue: String, with_minigame: String) -> void:
	hotspot_id = id
	hint = hint_text
	dialogue_id = with_dialogue
	minigame_id = with_minigame

func _ready() -> void:
	add_to_group("hotspots")
	collision_layer = 2
	collision_mask = 0
	_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 5.0, 3.2)
	_col.shape = box
	_col.position = Vector3(0.0, 1.0, 0.0)
	add_child(_col)

	_prompt = Label3D.new()
	_prompt.text = hint
	_prompt.position = Vector3(0.0, 2.5, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 36
	_prompt.outline_size = 8
	_prompt.modulate = Color(0.95, 0.85, 0.60)
	_prompt.outline_modulate = Color(0.08, 0.06, 0.10)
	_prompt.visible = false
	add_child(_prompt)

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not active or player == null:
		_prompt.visible = false
		return
	_prompt.visible = global_position.distance_to(player.global_position) < 5.0

func set_active(value: bool) -> void:
	active = value
	if _col != null:
		_col.disabled = not value

func interact() -> void:
	if not active:
		return
	if dialogue_id != "":
		EventBus.dialogue_requested.emit(dialogue_id)
	elif minigame_id != "":
		EventBus.minigame_requested.emit(minigame_id)
