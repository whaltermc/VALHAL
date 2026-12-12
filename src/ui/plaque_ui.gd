class_name PlaqueUI
extends CanvasLayer
## Cinematic info plaque: letterbox bars slide in, a warm panel shows the
## landmark's title and story, and taps dismiss it. Input is disabled while
## open so the camera beat can play.

const FADE := 0.35

var _top: ColorRect
var _bottom: ColorRect
var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _open := false

func _ready() -> void:
	layer = 22
	visible = false
	add_to_group("plaque_ui")
	_build()
	EventBus.plaque_requested.connect(show_plaque)

func _build() -> void:
	_top = ColorRect.new()
	_top.color = Color(0.02, 0.02, 0.04)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.offset_bottom = 0.0
	add_child(_top)
	_bottom = ColorRect.new()
	_bottom.color = Color(0.02, 0.02, 0.04)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.offset_top = 0.0
	add_child(_bottom)

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.11, 0.93)
	style.border_color = Color(0.99, 0.78, 0.36, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 24.0
	_panel.offset_right = -24.0
	_panel.offset_top = -240.0
	_panel.offset_bottom = -24.0
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(0.99, 0.78, 0.36))
	col.add_child(_title)
	_body = RichTextLabel.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 17)
	_body.add_theme_color_override("default_color", Color(0.94, 0.90, 0.82))
	col.add_child(_body)
	var hint := Label.new()
	hint.text = "— tap to close —"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.75, 0.70, 0.60, 0.8))
	col.add_child(hint)

func show_plaque(title_text: String, body_text: String, _flag: String) -> void:
	if _open:
		return
	_open = true
	visible = true
	Controls.input_enabled = false
	_title.text = title_text
	_body.text = "[i]%s[/i]" % body_text
	var bars := 64.0
	_top.offset_bottom = 0.0
	_bottom.offset_top = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_top, "offset_bottom", bars, FADE)
	tw.tween_property(_bottom, "offset_top", -bars, FADE)

func _dismiss() -> void:
	if not _open:
		return
	_open = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_top, "offset_bottom", 0.0, FADE)
	tw.tween_property(_bottom, "offset_top", 0.0, FADE)
	tw.chain().tween_callback(func() -> void:
		visible = false
		Controls.input_enabled = true)

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var advance: bool = event.is_action_pressed("ui_accept") \
		or event.is_action_pressed("jump") \
		or (event is InputEventScreenTouch and not event.pressed) \
		or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed)
	if advance:
		_dismiss()
		get_viewport().set_input_as_handled()
