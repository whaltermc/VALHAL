class_name ChapterDirector
extends Node
## Runs a chapter as an ordered list of steps loaded from data/story/*.json.
## Each step shows an objective and completes on a story flag, or an EventBus
## event (phone opened, minigame, dialogue finished). Steps can set weather /
## time and enable hotspots. On load, flag-completed steps fast-forward so a
## save resumes at the right beat.

signal chapter_finished

var _steps: Array = []
var _index := 0
var _chapter_title := ""
var _hotspots: Dictionary = {}
var _enabled: Array = []
var _done_events: Dictionary = {}
var _targets: Dictionary = {}
var _label: Label
var _beacon: Label3D
var _beacon_base := Vector3.ZERO
var _beacon_time := 0.0

func _ready() -> void:
	add_to_group("chapter_director")
	_build_hud()
	StoryFlags.flag_changed.connect(_on_flag_changed)
	EventBus.phone_opened.connect(func() -> void: _on_event("phone_opened", ""))
	EventBus.minigame_completed.connect(
		func(id: String) -> void: _on_event("minigame_completed", id))
	EventBus.dialogue_finished.connect(
		func(id: String) -> void: _on_event("dialogue_finished", id))

func load_chapter(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_error("Chapter file missing: %s" % path)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	_chapter_title = str(parsed.get("title", ""))
	_steps = parsed.get("steps", [])
	_catch_up()
	_apply_step()

func register_hotspot(hotspot: Hotspot, step_ids: Array) -> void:
	_hotspots[hotspot.hotspot_id] = {"node": hotspot, "steps": step_ids}

func register_target(id: String, node: Node3D) -> void:
	_targets[id] = node

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_label.offset_top = 56.0
	_label.offset_bottom = 86.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.70))
	_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	layer.add_child(_label)

	_beacon = Label3D.new()
	_beacon.text = "▼"
	_beacon.font_size = 64
	_beacon.outline_size = 14
	_beacon.modulate = Color(0.99, 0.78, 0.36)
	_beacon.outline_modulate = Color(0.10, 0.06, 0.10)
	_beacon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_beacon.visible = false
	add_child(_beacon)

func _process(delta: float) -> void:
	if _beacon != null and _beacon.visible:
		_beacon_time += delta
		_beacon.position.y = _beacon_base.y + sin(_beacon_time * 3.0) * 0.18

func _catch_up() -> void:
	while _index < _steps.size() and _step_done(_steps[_index]):
		_index += 1

func _current_step() -> Dictionary:
	return _steps[_index] if _index < _steps.size() else {}

func _step_done(step: Dictionary) -> bool:
	var complete: Dictionary = step.get("complete", {})
	if complete.has("flag"):
		return StoryFlags.has_flag(str(complete["flag"]))
	if complete.has("any_flags"):
		for flag in complete["any_flags"]:
			if StoryFlags.has_flag(str(flag)):
				return true
	if complete.has("event"):
		return _done_events.has(_event_key(complete))
	return false

func _event_key(complete: Dictionary) -> String:
	return "%s:%s" % [complete.get("event", ""), complete.get("id", "")]

func _on_flag_changed(flag: String) -> void:
	_evaluate()

func _on_event(event: String, id: String) -> void:
	_done_events["%s:%s" % [event, id]] = true
	_evaluate()

func _evaluate() -> void:
	while _index < _steps.size() and _step_done(_current_step()):
		_index += 1
		_apply_step()

func _apply_step() -> void:
	for key in _enabled:
		var entry: Dictionary = _hotspots.get(key, {})
		var node: Variant = entry.get("node")
		if node is Hotspot:
			node.set_active(false)
	_enabled.clear()
	for id in _hotspots:
		var entry: Dictionary = _hotspots[id]
		if _index < _steps.size() and str(_current_step().get("id", "")) in entry["steps"]:
			var node: Variant = entry.get("node")
			if node is Hotspot:
				node.set_active(true)
			_enabled.append(id)

	if _index >= _steps.size():
		_finish_chapter()
		return
	var step := _current_step()
	var on_start: Dictionary = step.get("on_start", {})
	if on_start.has("set_time"):
		TimeManager.set_time(float(on_start["set_time"]))
	if on_start.has("set_weather"):
		var wm := get_tree().get_first_node_in_group("weather")
		if wm != null and wm.has_method("set_weather"):
			wm.set_weather(str(on_start["set_weather"]))
	if on_start.has("dialogue"):
		EventBus.dialogue_requested.emit(str(on_start["dialogue"]))
	var objective := str(step.get("objective", ""))
	EventBus.objective_changed.emit(objective)
	_label.text = ("◆ %s" % objective) if objective != "" else ""

	var marker := str(step.get("marker", ""))
	var target_node: Node3D = _targets.get(marker)
	if marker != "" and target_node != null:
		_beacon_base = target_node.global_position + Vector3(0.0, 3.2, 0.0)
		_beacon.position = _beacon_base
		_beacon.visible = true
	else:
		_beacon.visible = false

func _finish_chapter() -> void:
	_label.text = "End of %s — progress saved" % _chapter_title
	SaveManager.save_game()
	chapter_finished.emit()
