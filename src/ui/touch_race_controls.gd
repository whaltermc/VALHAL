class_name TouchRaceControls
extends CanvasLayer
## Touch driving controls: steer left/right paddles (bottom left), GAS, BRAKE
## and DRIFT buttons (bottom right). Writes into Controls so the car and the
## keyboard merge in one place. Shown on touch devices only.

var _steer_l: Button
var _steer_r: Button
var _gas: Button
var _brake: Button
var _drift: Button

func _ready() -> void:
	layer = 11
	visible = DisplayServer.is_touchscreen_available()

	_steer_l = _pad("◀", Control.PRESET_BOTTOM_LEFT, Vector2(28, -210), Vector2(190, -48))
	_steer_r = _pad("▶", Control.PRESET_BOTTOM_LEFT, Vector2(210, -210), Vector2(372, -48))
	_gas = _pad("GAS", Control.PRESET_BOTTOM_RIGHT, Vector2(-190, -210), Vector2(-28, -110))
	_brake = _pad("BRAKE", Control.PRESET_BOTTOM_RIGHT, Vector2(-190, -96), Vector2(-28, -34))
	_drift = _pad("DRIFT", Control.PRESET_BOTTOM_RIGHT, Vector2(-380, -152), Vector2(-204, -76))

func _pad(text: String, preset: int, top_left: Vector2, bottom_right: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.set_anchors_and_offsets_preset(preset)
	btn.offset_left = top_left.x
	btn.offset_top = top_left.y
	btn.offset_right = bottom_right.x
	btn.offset_bottom = bottom_right.y
	btn.add_theme_font_size_override("font_size", 26)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.14, 0.72)
	style.set_corner_radius_all(16)
	btn.add_theme_stylebox_override("normal", style)
	var pressed_style: StyleBoxFlat = style.duplicate()
	pressed_style.bg_color = Color(0.99, 0.62, 0.30, 0.85)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("focus", style)
	btn.button_down.connect(_on_down.bind(btn))
	btn.button_up.connect(_on_up.bind(btn))
	add_child(btn)
	return btn

func _on_down(btn: Button) -> void:
	match btn:
		_steer_l: Controls.steer = -1.0
		_steer_r: Controls.steer = 1.0
		_gas: Controls.throttle = 1.0
		_brake: Controls.brake = 1.0
		_drift: Controls.handbrake = true

func _on_up(btn: Button) -> void:
	match btn:
		_steer_l: Controls.steer = 0.0 if Controls.steer < 0.0 else Controls.steer
		_steer_r: Controls.steer = 0.0 if Controls.steer > 0.0 else Controls.steer
		_gas: Controls.throttle = 0.0
		_brake: Controls.brake = 0.0
		_drift: Controls.handbrake = false
