class_name LapTimer
extends Node
## Circuit lap timing: accumulates angular progress of the car around the
## track center, so laps only count when the full circle is driven. Emits lap
## times for the HUD and stores the best via CarConfig/SaveManager.

signal lap_completed(time_sec: float, is_best: bool)
signal lap_started

const CENTER := Vector2(48.0, 48.0)
const LAP_TARGET := TAU

var car: VoxelCar
var running := false

var _last_angle := 0.0
var _progress := 0.0
var _lap_time := 0.0
var _laps := 0

func start() -> void:
	_lap_time = 0.0
	_progress = 0.0
	_last_angle = _car_angle()
	running = true
	lap_started.emit()

func stop() -> void:
	running = false

func get_lap_time() -> float:
	return _lap_time

func get_laps() -> int:
	return _laps

func _car_angle() -> float:
	var p := Vector2(car.global_position.x, car.global_position.z) - CENTER
	return atan2(p.y, p.x)

func _physics_process(delta: float) -> void:
	if not running or car == null:
		return
	_lap_time += delta
	var ang := _car_angle()
	var d := wrapf(ang - _last_angle, -PI, PI)
	_last_angle = ang
	if absf(d) < PI * 0.5:
		_progress += d
	if _progress >= LAP_TARGET:
		_progress -= LAP_TARGET
		_laps += 1
		var is_best := CarConfig.best_lap <= 0.0 or _lap_time < CarConfig.best_lap
		if is_best:
			CarConfig.best_lap = _lap_time
			CarConfig.notify_changed()
		lap_completed.emit(_lap_time, is_best)
		_lap_time = 0.0
