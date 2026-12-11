class_name RacingCamera
extends Node3D
## Chase camera: trails behind the car's heading with exponential smoothing,
## pulls out and widens its FOV with speed, and drops low when drifting so the
## slip angle reads on screen.

var target: VoxelCar
var garage_orbit := false

var _cam: Camera3D
var _distance := 8.0
var _height := 3.4
var _fov := 62.0
var _orbit_angle := 0.6

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = _fov
	_cam.current = true
	add_child(_cam)

func _process(delta: float) -> void:
	if target == null:
		return
	if garage_orbit:
		_orbit_angle += delta * 0.35
		var orbit := Vector3(cos(_orbit_angle) * 7.0, 2.6, sin(_orbit_angle) * 7.0)
		global_position = target.global_position + orbit
		_cam.look_at(target.global_position + Vector3(0.0, 0.9, 0.0), Vector3.UP)
		_cam.fov = lerpf(_cam.fov, 50.0, 3.0 * delta)
		return
	var speed := target.velocity.length()
	var drifting := target.is_drifting()
	var want_distance := _distance + speed * 0.06 + (0.9 if drifting else 0.0)
	var want_height := _height + speed * 0.02 - (0.5 if drifting else 0.0)
	var heading: float = target.rotation.y
	var back := Vector3(sin(heading), 0.0, cos(heading))
	var goal := target.global_position + back * want_distance + Vector3(0.0, want_height, 0.0)
	var t := 1.0 - exp(-5.0 * delta)
	global_position = global_position.lerp(goal, t)
	var look := target.global_position + Vector3(0.0, 1.0, 0.0)
	_cam.look_at(look, Vector3.UP)
	var want_fov := _fov + clampf(speed - 12.0, 0.0, 20.0) * 0.55
	_cam.fov = lerpf(_cam.fov, want_fov, 3.0 * delta)

func snap_behind() -> void:
	if target == null:
		return
	var heading: float = target.rotation.y
	var back := Vector3(sin(heading), 0.0, cos(heading))
	global_position = target.global_position + back * _distance + Vector3(0.0, _height, 0.0)
