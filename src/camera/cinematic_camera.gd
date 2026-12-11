class_name CinematicCamera
extends Node3D
## Fixed cinematic camera rig: smooth exponential follow with zoom, wall-aware
## pull-in so buildings never block the view, and a short skippable intro dolly.

signal intro_finished

var target: Node3D
var follow_offset := Vector3(0.0, 8.5, 13.5)
var follow_smoothing := 3.5
var zoom := 1.0

var _cam: Camera3D
var _following := false
var _intro_running := false

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.current = true
	_cam.rotation_degrees = Vector3(-32.0, 0.0, 0.0)
	add_child(_cam)

func _unhandled_input(event: InputEvent) -> void:
	if not _intro_running:
		return
	var skip := (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")
	if skip:
		_end_intro()

func _end_intro() -> void:
	_intro_running = false
	if target != null:
		global_position = target.global_position + follow_offset * zoom
	_following = true
	intro_finished.emit()

func _process(delta: float) -> void:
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
