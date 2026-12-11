class_name HudOverlay
extends CanvasLayer
## Milestone 1 HUD: FPS/frame-time overlay with draw-call, chunk and vertex
## counters, plus a quality preset button. Keys: TAB toggles the overlay,
## F cycles quality presets (also works as touch taps on mobile).

var chunk_manager: ChunkManager

var _label: Label
var _quality_button: Button
var _show_stats := true
var _draw_calls_monitor := -1

func _ready() -> void:
	var key: Variant = Performance.get("RENDER_TOTAL_DRAW_CALLS_IN_FRAME")
	if key != null:
		_draw_calls_monitor = int(key)

	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)

	_quality_button = Button.new()
	_quality_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_quality_button.offset_left = -180.0
	_quality_button.offset_right = -16.0
	_quality_button.offset_top = 10.0
	_quality_button.offset_bottom = 48.0
	_quality_button.text = "Quality: %s" % QualityManager.current
	_quality_button.pressed.connect(_on_quality_pressed)
	add_child(_quality_button)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_overlay"):
		_show_stats = not _show_stats
		_label.visible = _show_stats
		EventBus.fps_overlay_toggled.emit(_show_stats)
	elif event.is_action_pressed("cycle_quality"):
		QualityManager.cycle()

func _process(_delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	var text := "FPS %d | %.1f ms" % [fps, 1000.0 / maxf(fps, 1.0)]
	if _draw_calls_monitor != -1:
		text += " | draws %d" % Performance.get_monitor(_draw_calls_monitor)
	if chunk_manager != null:
		text += "\nchunks %d | verts %s | quality %s" % [
			chunk_manager.stats_chunks,
			_fmt(chunk_manager.stats_vertices),
			QualityManager.current,
		]
	_label.text = text
	_quality_button.text = "Quality: %s" % QualityManager.current

func _fmt(value: int) -> String:
	var s := str(value)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = " " + out
	return out

func _on_quality_pressed() -> void:
	QualityManager.cycle()
