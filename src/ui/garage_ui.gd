class_name GarageUI
extends CanvasLayer
## The OVERHAUL garage: full-screen overlay with the car on display, paint and
## rim swatches, spoiler toggle, camber presets, and the DRIVE button. Edits
## CarConfig live — the 3D car rebuilds its look as you tap.

signal drive_pressed

var _root: Control

func _ready() -> void:
	layer = 20
	_build()
	CarConfig.changed.connect(_refresh_selections)

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var title := Label.new()
	title.text = "OVERHAUL"
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 20.0
	title.offset_bottom = 80.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.99, 0.78, 0.36))
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.95))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	_root.add_child(title)

	var sheet := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.11, 0.94)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(18)
	sheet.add_theme_stylebox_override("panel", style)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_left = 16.0
	sheet.offset_right = -16.0
	sheet.offset_top = -300.0
	sheet.offset_bottom = -16.0
	_root.add_child(sheet)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	sheet.add_child(col)

	col.add_child(_row("PAINT", CarConfig.PAINTS, "paint"))
	col.add_child(_row("RIMS", CarConfig.RIMS, "rim"))
	col.add_child(_toggles())

	var drive := Button.new()
	drive.text = "DRIVE  ▶"
	drive.custom_minimum_size = Vector2(0, 64)
	drive.add_theme_font_size_override("font_size", 28)
	var dstyle := StyleBoxFlat.new()
	dstyle.bg_color = Color(0.95, 0.52, 0.20)
	dstyle.set_corner_radius_all(14)
	drive.add_theme_stylebox_override("normal", dstyle)
	var hstyle: StyleBoxFlat = dstyle.duplicate()
	hstyle.bg_color = Color(1.0, 0.64, 0.34)
	drive.add_theme_stylebox_override("hover", hstyle)
	drive.add_theme_stylebox_override("pressed", hstyle)
	drive.pressed.connect(func() -> void: drive_pressed.emit())
	col.add_child(drive)

func _row(label_text: String, colors: Array, kind: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(70, 0)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.85, 0.80, 0.70))
	row.add_child(label)
	for color in colors:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(52, 52)
		swatch.text = ""
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(26)
		style.border_color = Color(1, 1, 1, 0.9)
		style.set_border_width_all(0)
		swatch.add_theme_stylebox_override("normal", style)
		var hover: StyleBoxFlat = style.duplicate()
		hover.border_width_left = 3
		hover.border_width_right = 3
		hover.border_width_top = 3
		hover.border_width_bottom = 3
		swatch.add_theme_stylebox_override("hover", hover)
		swatch.add_theme_stylebox_override("pressed", hover)
		swatch.add_theme_stylebox_override("focus", style)
		swatch.pressed.connect(_on_swatch.bind(kind, color))
		row.add_child(swatch)
	return row

func _toggles() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = "STYLE"
	label.custom_minimum_size = Vector2(70, 0)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.85, 0.80, 0.70))
	row.add_child(label)

	var spoiler := Button.new()
	spoiler.text = "SPOILER"
	spoiler.custom_minimum_size = Vector2(110, 52)
	spoiler.toggle_mode = true
	spoiler.button_pressed = CarConfig.spoiler
	spoiler.toggled.connect(func(on: bool) -> void:
		CarConfig.spoiler = on
		CarConfig.notify_changed())
	row.add_child(spoiler)

	for camber in CarConfig.CAMBERS:
		var btn := Button.new()
		btn.text = "%d°" % int(camber)
		btn.custom_minimum_size = Vector2(64, 52)
		btn.pressed.connect(func() -> void:
			CarConfig.camber_deg = camber
			CarConfig.notify_changed())
		row.add_child(btn)
	return row

func _on_swatch(kind: String, color: Color) -> void:
	if kind == "paint":
		CarConfig.paint = color
	else:
		CarConfig.rim = color
	CarConfig.notify_changed()

func _refresh_selections() -> void:
	pass
