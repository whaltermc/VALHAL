class_name RaceHud
extends CanvasLayer
## In-race HUD: speed readout, lap counter and timer, best lap, live drift
## score with a pulse while sliding, countdown overlay, and a Garage button.

var _speed: Label
var _lap: Label
var _drift: Label
var _center: Label
var _drift_flash := 0.0

func _ready() -> void:
	layer = 12

	_speed = Label.new()
	_speed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_speed.offset_left = -260.0
	_speed.offset_top = -110.0
	_speed.offset_right = -24.0
	_speed.offset_bottom = -30.0
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed.add_theme_font_size_override("font_size", 54)
	_speed.add_theme_color_override("font_color", Color(0.98, 0.92, 0.80))
	_speed.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.9))
	_speed.add_theme_constant_override("shadow_offset_x", 2)
	_speed.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_speed)

	_lap = Label.new()
	_lap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_lap.offset_top = 12.0
	_lap.offset_bottom = 44.0
	_lap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lap.add_theme_font_size_override("font_size", 20)
	_lap.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
	_lap.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.9))
	add_child(_lap)

	_drift = Label.new()
	_drift.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_drift.offset_left = -280.0
	_drift.offset_top = 52.0
	_drift.offset_right = -24.0
	_drift.offset_bottom = 100.0
	_drift.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_drift.add_theme_font_size_override("font_size", 30)
	_drift.add_theme_color_override("font_color", Color(0.99, 0.62, 0.30))
	_drift.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.9))
	add_child(_drift)

	_center = Label.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_center.offset_left = -200.0
	_center.offset_right = 200.0
	_center.offset_top = -90.0
	_center.offset_bottom = 90.0
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center.add_theme_font_size_override("font_size", 84)
	_center.add_theme_color_override("font_color", Color(0.99, 0.78, 0.36))
	_center.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.95))
	_center.text = ""
	add_child(_center)

	var garage_btn := Button.new()
	garage_btn.text = "Garage"
	garage_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	garage_btn.offset_left = 16.0
	garage_btn.offset_top = 12.0
	garage_btn.offset_right = 110.0
	garage_btn.offset_bottom = 48.0
	garage_btn.pressed.connect(func() -> void: get_tree().call_group("main_flow", "open_garage"))
	add_child(garage_btn)

func bind(car: VoxelCar, timer: LapTimer) -> void:
	_car = car
	_timer = timer

var _car: VoxelCar
var _timer: LapTimer

func show_countdown(text: String) -> void:
	_center.text = text

func toast(text: String) -> void:
	_center.text = text

func _format(t: float) -> String:
	var m := int(t) / 60
	var s := fmod(t, 60.0)
	return "%d:%04.1f" % [m, s]

func _process(delta: float) -> void:
	if _car != null:
		_speed.text = "%d km/h" % int(_car.get_kmh())
		if _car.is_drifting():
			_drift_flash = 0.4
	_drift_flash = maxf(0.0, _drift_flash - delta)
	if _timer != null:
		_lap.text = "LAP %d   %s   BEST %s" % [
			_timer.get_laps() + 1, _format(_timer.get_lap_time()),
			_format(CarConfig.best_lap) if CarConfig.best_lap > 0.0 else "--:--",
		]
	var total := _car.get_drift_score() if _car != null else 0.0
	_drift.text = "DRIFT %d" % int(total)
	_drift.modulate = Color(1.0, 1.0, 1.0) if _drift_flash > 0.0 else Color(0.85, 0.85, 0.85, 0.8)
