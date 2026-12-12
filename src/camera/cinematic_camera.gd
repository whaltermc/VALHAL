class_name CinematicCamera
extends Node3D
## Fixed cinematic camera rig: smooth exponential follow with zoom, wall-aware
## pull-in so buildings never block the view, and a short skippable intro dolly.

signal intro_finished
signal focus_done

var target: Node3D
var follow_offset := Vector3(0.0, 8.5, 13.5)
var follow_smoothing := 3.5
var zoom := 1.0

var _cam: Camera3D
var _following := false
var _intro_running := false
var _focus_target := Vector3.ZERO
var _focusing := false
var _base_offset := Vector3(0.0, 8.5, 13.5)
var _orbit_yaw := 0.0
var _dragging := false

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.current = true
	_cam.rotation_degrees = Vector3(-32.0, 0.0, 0.0)
	add_child(_cam)

func _unhandled_input(event: InputEvent) -> void:
	if _intro_running:
		var skip: bool = (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed) \
			or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")
		if skip:
			_end_intro()
		return
	if event is InputEventScreenTouch:
		_dragging = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventScreenDrag and _dragging:
		_orbit_yaw = wrapf(_orbit_yaw - event.relative.x * 0.008, -PI, PI)
		follow_offset = _base_offset.rotated(Vector3.UP, _orbit_yaw)
	elif event is InputEventMouseMotion and _dragging:
		_orbit_yaw = wrapf(_orbit_yaw - event.relative.x * 0.008, -PI, PI)
		follow_offset = _base_offset.rotated(Vector3.UP, _orbit_yaw)

func _end_intro() -> void:
	_intro_running = false
	if target != null:
		global_position = target.global_position + follow_offset * zoom
	_following = true
	intro_finished.emit()

func focus_on(point: Vector3, seconds := 2.4) -> void:
	if _focusing:
		return
	_following = false
	_focusing = true
	_focus_target = point
	var vantage := point + Vector3(9.0, 6.5, 11.0)
	var tw := create_tween()
	tw.tween_property(self, "global_position", vantage, 1.3) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(seconds)
	tw.tween_callback(func() -> void:
		_focusing = false
		_following = true
		focus_done.emit())

func _process(delta: float) -> void:
	if _focusing:
		_cam.look_at(_focus_target, Vector3.UP)
		return
	if not _following or target == null:
		return
	var desired := target.global_position + follow_offset * zoom
	var from := target.global_position + Vector3(0.0, 1.4, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, desired)
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	var hit: Dictionary = get_viewport().world_3d.direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var dir := (desired - from).normalized()
		desired = hit["position"] - dir * 0.6
		desired.y = maxf(desired.y, target.global_position.y + 3.2)
	var t := 1.0 - exp(-follow_smoothing * delta)
	global_position = global_position.lerp(desired, t)

func play_intro_shot() -> void:
	if target == null:
		_following = true
		return
	_following = false
	_intro_running = true
	global_position = target.global_position + Vector3(40.0, 16.0, 42.0)
	var tw := create_tween()
	tw.tween_property(self, "global_position",
			target.global_position + Vector3(-20.0, 10.0, 26.0), 3.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "global_position",
			target.global_position + follow_offset, 1.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_end_intro)

func set_following(value: bool) -> void:
	_following = value
	if value:
		_intro_running = false
