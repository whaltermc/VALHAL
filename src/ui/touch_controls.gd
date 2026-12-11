class_name TouchControls
extends CanvasLayer
## On-screen touch controls: movement joystick (bottom left) and jump button
## (bottom right). Shown on touch devices; desktop uses WASD + Space.

func _ready() -> void:
	layer = 10
	visible = DisplayServer.is_touchscreen_available()

	var joystick := VirtualJoystick.new()
	joystick.name = "Joystick"
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 28.0
	joystick.offset_top = -172.0
	joystick.offset_right = 172.0
	joystick.offset_bottom = -28.0
	add_child(joystick)

	var jump := Button.new()
	jump.name = "JumpButton"
	jump.text = "Jump"
	jump.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.offset_left = -168.0
	jump.offset_top = -120.0
	jump.offset_right = -28.0
	jump.offset_bottom = -32.0
	jump.pressed.connect(func() -> void: Controls.request_jump())
	add_child(jump)
