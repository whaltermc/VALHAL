class_name CinematicCamera
extends Node3D
## Fixed cinematic camera rig: smooth exponential follow of a target with zoom,
## plus a scripted intro dolly shot. The Camera3D child is created in code so
## the rig can be dropped into any scene.

var target: Node3D
var follow_offset := Vector3(0.0, 8.5, 14.0)
var follow_smoothing := 3.0
var zoom := 1.0

var _cam: Camera3D
var _following := false

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.current = true
	_cam.rotation_degrees = Vector3(-30.0, 0.0, 0.0)
	add_child(_cam)

func _process(delta: float) -> void:
	if _following and target != null:
		var goal := target.global_position + follow_offset * zoom
		var t := 1.0 - exp(-follow_smoothing * delta)
		global_position = global_position.lerp(goal, t)

func play_intro_shot() -> void:
	if target == null:
		_following = true
		return
	_following = false
	global_position = target.global_position + Vector3(46.0, 18.0, 46.0)
	var tw := create_tween()
	tw.tween_property(self, "global_position",
			target.global_position + Vector3(-26.0, 12.0, 30.0), 5.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "global_position",
			target.global_position + follow_offset, 2.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _following = true)

func set_following(value: bool) -> void:
	_following = value
