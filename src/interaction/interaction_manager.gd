class_name InteractionManager
extends Node
## Tap-to-interact: registers short taps (touch or mouse) and raycasts from the
## camera through the tap position. Hits an Npc (or anything with interact())
## and triggers it. Ignores taps while dialogue input is disabled.

const TAP_MAX_TIME := 0.35
const TAP_MAX_DRIFT := 14.0

var _press_pos := Vector2.ZERO
var _press_time := 0.0
var _active := false

func _unhandled_input(event: InputEvent) -> void:
	if not Controls.input_enabled:
		_active = false
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_mouse(event)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_active = true
		_press_pos = event.position
		_press_time = Time.get_ticks_msec()
	elif _active:
		_active = false
		if _is_tap(event.position):
			_try_interact(event.position)

func _handle_mouse(event: InputEventMouseButton) -> void:
	if event.pressed:
		_active = true
		_press_pos = event.position
		_press_time = Time.get_ticks_msec()
	elif _active:
		_active = false
		if _is_tap(event.position):
			_try_interact(event.position)

func _is_tap(pos: Vector2) -> bool:
	var dt := (Time.get_ticks_msec() - _press_time) / 1000.0
	return dt <= TAP_MAX_TIME and pos.distance_to(_press_pos) <= TAP_MAX_DRIFT

func _try_interact(pos: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.project_ray_origin(pos)
	var to := from + cam.project_ray_normal(pos) * 40.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	var hit: Dictionary = get_viewport().world_3d.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit["collider"]
	if collider != null and collider.has_method("interact"):
		collider.interact()
		get_viewport().set_input_as_handled()
