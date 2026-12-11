extends Node
## Autoload: unified input state shared by the virtual joystick, touch buttons
## and keyboard. The player polls get_move_vector() and consume_jump() here so
## input sources stay decoupled from gameplay.

var move_vector := Vector2.ZERO

var _jump_pending := false

func _ready() -> void:
	_ensure_action("move_left", [KEY_A, KEY_LEFT])
	_ensure_action("move_right", [KEY_D, KEY_RIGHT])
	_ensure_action("move_forward", [KEY_W, KEY_UP])
	_ensure_action("move_back", [KEY_S, KEY_DOWN])
	_ensure_action("jump", [KEY_SPACE])

func request_jump() -> void:
	_jump_pending = true

func consume_jump() -> bool:
	if not _jump_pending:
		return false
	_jump_pending = false
	return true

func get_move_vector() -> Vector2:
	if move_vector.length_squared() > 0.01:
		return move_vector
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")

func _ensure_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
