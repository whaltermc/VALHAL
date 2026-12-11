extends Node
## Autoload: single-slot JSON save under user://. Serializes story flags, the
## game clock, weather and the player position; autosaves on a dirty timer and
## after notable beats (flags, minigames). main.gd applies the save at startup.

const SAVE_PATH := "user://save_slot1.json"
const AUTOSAVE_INTERVAL := 30.0
const VERSION := 1

var autosave_enabled := true
var _dirty := false
var _timer := 0.0

func _ready() -> void:
	StoryFlags.flag_changed.connect(func(_flag: String) -> void: _dirty = true)
	EventBus.minigame_completed.connect(func(_id: String) -> void: _dirty = true)

func _process(delta: float) -> void:
	if not autosave_enabled or not _dirty:
		return
	_timer += delta
	if _timer >= AUTOSAVE_INTERVAL:
		_timer = 0.0
		save_game()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> bool:
	var data := {
		"version": VERSION,
		"flags": StoryFlags.to_dict(),
		"car": CarConfig.to_dict(),
		"time": TimeManager.get_hours(),
		"weather": _weather_id(),
		"player": _player_pos(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Save failed: cannot open %s" % SAVE_PATH)
		return false
	file.store_string(JSON.stringify(data, "  "))
	_dirty = false
	return true

func load_data() -> Dictionary:
	if not has_save():
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and int(parsed.get("version", 0)) == VERSION:
		return parsed
	return {}

func apply_loaded() -> void:
	var data := load_data()
	if data.is_empty():
		return
	var flags: Dictionary = data.get("flags", {})
	if flags is Dictionary:
		StoryFlags.from_dict(flags)
	var car: Variant = data.get("car", {})
	if car is Dictionary and not (car as Dictionary).is_empty():
		CarConfig.from_dict(car)
		CarConfig.notify_changed()
	TimeManager.set_time(float(data.get("time", TimeManager.START_HOURS)))
	var weather: Variant = data.get("weather", "")
	if weather is String and not weather.is_empty():
		var wm := get_tree().get_first_node_in_group("weather")
		if wm != null and wm.has_method("set_weather"):
			wm.set_weather(weather)
	var pos: Variant = data.get("player", null)
	if pos is Array and pos.size() == 3:
		var player := get_tree().get_first_node_in_group("player")
		if player is Node3D:
			player.position = Vector3(pos[0], pos[1], pos[2])

func _weather_id() -> String:
	var wm := get_tree().get_first_node_in_group("weather")
	if wm != null and wm.has_method("get_weather"):
		return str(wm.get_weather())
	return "clear"

func _player_pos() -> Array:
	var player := get_tree().get_first_node_in_group("player")
	if player is Node3D:
		var p: Vector3 = player.position
		return [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)]
	return []
