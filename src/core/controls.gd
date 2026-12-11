extends Node
## Autoload: unified input state shared by the virtual joystick, touch buttons
## and keyboard. The player polls get_move_vector() and consume_jump() here so
## input sources stay decoupled from gameplay. The racing car polls
## get_race_input(), which merges touch driving controls with keyboard.

var move_vector := Vector2.ZERO
var input_enabled := true

var steer := 0.0
var throttle := 0.0
var brake := 0.0
var handbrake := false

var _jump_pending := false

func _ready() -> void:
	_ensure_action("move_left", [KEY_A, KEY_LEFT])
	_ensure_action("move_right", [KEY_D, KEY_RIGHT])
	_ensure_action("move_forward", [KEY_W, KEY_UP])
	_ensure_action("move_back", [KEY_S, KEY_DOWN])
	_ensure_action("jump", [KEY_SPACE])
	_ensure_action("handbrake", [KEY_SHIFT])

func reset_race_input() -> void:
	steer = 0.0
	throttle = 0.0
	brake = 0.0
	handbrake = false

func get_race_input() -> Dictionary:
	if not input_enabled:
		return {"steer": 0.0, "throttle": 0.0, "brake": 0.0, "handbrake": false}
	var k_steer := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var k_throttle := Input.get_action_strength("move_forward")
	var k_brake := Input.get_action_strength("move_back")
	var k_handbrake := Input.is_action_pressed("handbrake") or Input.is_action_pressed("jump")
	return {
		"steer": clampf(steer + k_steer, -1.0, 1.0),
		"throttle": clampf(maxf(throttle, k_throttle), 0.0, 1.0),
		"brake": clampf(maxf(brake, k_brake), 0.0, 1.0),
		"handbrake": handbrake or k_handbrake,
	}

func request_jump() -> void:
	_jump_pending = true

func consume_jump() -> bool:
	if not input_enabled or not _jump_pending:
		_jump_pending = false
		return false
	_jump_pending = false
	return true

func get_move_vector() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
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
