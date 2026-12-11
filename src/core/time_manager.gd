extends Node
## Autoload: day/time progression. Game hours advance continuously; chapters
## and cutscenes can set_time() or pause it. Visual systems (weather, phone
## clock) read get_hours()/get_display().

signal time_changed(hours: float)

const START_HOURS := 18.1
const HOURS_PER_REAL_SECOND := 1.0 / 180.0

var game_hours := START_HOURS
var running := true

func _process(delta: float) -> void:
	if not running:
		return
	game_hours = fposmod(game_hours + delta * HOURS_PER_REAL_SECOND, 24.0)
	time_changed.emit(game_hours)

func set_time(hours: float) -> void:
	game_hours = fposmod(hours, 24.0)
	time_changed.emit(game_hours)

func get_hours() -> float:
	return game_hours

func get_display() -> String:
	var total_minutes := int(game_hours * 60.0)
	var h := (total_minutes / 60) % 24
	var m := total_minutes % 60
	var suffix := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, suffix]
