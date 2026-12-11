class_name VirtualJoystick
extends Control
## Touch-first virtual joystick: press anywhere in its touch region, drag to
## steer. Writes the normalized direction into Controls.move_vector. Drawn with
## _draw circles; supports one simultaneous touch (movement is the only stick).

@export var radius := 64.0
@export var knob_radius := 30.0

var _touch_index := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(radius, radius) * 2.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and _inside(event.position):
			_touch_index = event.index
			_center = event.position
			_knob = Vector2.ZERO
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_release()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_knob = (event.position - _center).limit_length(radius)
		Controls.move_vector = _knob / radius
		queue_redraw()

func _release() -> void:
	_touch_index = -1
	Controls.move_vector = Vector2.ZERO
	_knob = Vector2.ZERO
	queue_redraw()

func _inside(point: Vector2) -> bool:
	return get_global_rect().grow(radius * 0.5).has_point(point)

func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, radius, Color(0.08, 0.07, 0.12, 0.35))
	draw_arc(center, radius, 0.0, TAU, 48, Color(1.0, 0.95, 0.85, 0.5), 2.0)
	draw_circle(center + _knob, knob_radius, Color(1.0, 0.95, 0.85, 0.65))
	draw_circle(center + _knob, knob_radius - 6.0, Color(0.98, 0.62, 0.36, 0.8))
