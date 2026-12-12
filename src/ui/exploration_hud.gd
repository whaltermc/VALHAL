class_name ExplorationHud
extends CanvasLayer
## Exploration HUD: landmark counter with the town motto, discovery toasts,
## and the FPS/stats toggle from the shared overlay. Minimal by design — the
## world is the interface.

var _counter: Label
var _toast: Label
var _toast_time := 0.0

const TOTAL := 10

func _ready() -> void:
	layer = 14
	_counter = Label.new()
	_counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_counter.offset_top = 14.0
	_counter.offset_bottom = 48.0
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter.add_theme_font_size_override("font_size", 19)
	_counter.add_theme_color_override("font_color", Color(0.97, 0.92, 0.80))
	_counter.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.9))
	_counter.add_theme_constant_override("shadow_offset_x", 1)
	_counter.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_counter)

	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -300.0
	_toast.offset_right = 300.0
	_toast.offset_top = 70.0
	_toast.offset_bottom = 110.0
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 24)
	_toast.add_theme_color_override("font_color", Color(0.99, 0.78, 0.36))
	_toast.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.95))
	_toast.modulate.a = 0.0
	add_child(_toast)

	EventBus.landmark_discovered.connect(_on_discovered)
	EventBus.plaque_requested.connect(func(_t: String, _b: String, _f: String) -> void: pass)

func _count_found() -> int:
	var group := get_tree().get_nodes_in_group("landmarks")
	var found := 0
	for lm in group:
		if lm is Landmark and lm.is_discovered():
			found += 1
	return found

func _process(delta: float) -> void:
	_counter.text = "SAN VICENTE  ·  %d / %d landmarks" % [_count_found(), TOTAL]
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.6, 0.0, 1.0)

func _on_discovered(_id: String) -> void:
	_toast.text = "✦ %d / %d — Ginhawa sa San Vicente!" % [_count_found(), TOTAL]
	_toast_time = 3.0
