class_name PhoneUI
extends CanvasLayer
## In-game phone: a slide-up panel with a home screen of apps (Chats, Feed,
## Photos), a status bar, and back navigation. Apps are plain Controls built in
## code; each app owns its own data file under data/phone/.

const OPEN_KEY := "toggle_phone"

var _dim: ColorRect
var _body: Panel
var _screen_holder: Control
var _screens: Dictionary = {}
var _current: Control
var _time_label: Label
var _title_label: Label
var _back_button: Button
var _open := false

func _ready() -> void:
	layer = 30
	visible = false
	add_to_group("phone_ui")
	_build()

func is_open() -> bool:
	return _open

func _process(_delta: float) -> void:
	if _time_label != null:
		_time_label.text = TimeManager.get_display()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(OPEN_KEY):
		if _open or Controls.input_enabled:
			toggle()
			get_viewport().set_input_as_handled()

func toggle() -> void:
	if _open:
		_close()
	else:
		_open_phone()

func _open_phone() -> void:
	if _open:
		return
	_open = true
	visible = true
	Controls.input_enabled = false
	EventBus.phone_opened.emit()
	_show_screen("home")
	_dim.modulate.a = 0.0
	_body.position.y = 760.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 0.55, 0.25)
	tw.tween_property(_body, "position:y", 40.0, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close() -> void:
	if not _open:
		return
	_open = false
	var tw := create_tween()
	tw.tween_property(_body, "position:y", 760.0, 0.22) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		visible = false
		Controls.input_enabled = true)

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.03, 0.08, 1.0)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.gui_input.connect(func(ev: InputEvent) -> void:
		if _open and (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
			_close())
	add_child(_dim)

	_body = Panel.new()
	_body.custom_minimum_size = Vector2(360, 640)
	_body.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_body.offset_left = -180.0
	_body.offset_right = 180.0
	_body.offset_top = -320.0
	_body.offset_bottom = 320.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.14, 0.98)
	style.set_corner_radius_all(24)
	style.set_border_width_all(3)
	style.border_color = Color(0.98, 0.62, 0.36, 0.9)
	_body.add_theme_stylebox_override("panel", style)
	add_child(_body)

	var status := HBoxContainer.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	status.offset_left = 20.0
	status.offset_right = -20.0
	status.offset_top = 10.0
	status.offset_bottom = 34.0
	_body.add_child(status)
	_time_label = Label.new()
	_time_label.text = "Sat  6:12 PM"
	_time_label.add_theme_font_size_override("font_size", 13)
	_time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_child(_time_label)
	var battery := Label.new()
	battery.text = "74%"
	battery.add_theme_font_size_override("font_size", 13)
	status.add_child(battery)

	var header := HBoxContainer.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 16.0
	header.offset_right = -16.0
	header.offset_top = 38.0
	header.offset_bottom = 74.0
	_body.add_child(header)
	_back_button = Button.new()
	_back_button.text = "<"
	_back_button.custom_minimum_size = Vector2(40, 0)
	_back_button.pressed.connect(func() -> void: _show_screen("home"))
	header.add_child(_back_button)
	_title_label = Label.new()
	_title_label.text = "phone"
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_title_label)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(40, 0)
	header.add_child(spacer)

	_screen_holder = Control.new()
	_screen_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_holder.offset_top = 80.0
	_screen_holder.offset_bottom = -16.0
	_screen_holder.offset_left = 12.0
	_screen_holder.offset_right = -12.0
	_body.add_child(_screen_holder)

	_add_app_screen("home", _build_home())
	var chat := PhoneChatApp.new()
	_add_app_screen("chats", chat)
	var feed := PhoneFeedApp.new()
	_add_app_screen("feed", feed)
	var photos := PhonePhotosApp.new()
	_add_app_screen("photos", photos)

func _add_app_screen(id: String, screen: Control) -> void:
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.visible = false
	_screen_holder.add_child(screen)
	_screens[id] = screen

func _build_home() -> Control:
	var home := Control.new()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	grid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	home.add_child(grid)
	_add_app_icon(grid, "chats", "Chats", Color(0.42, 0.60, 0.76))
	_add_app_icon(grid, "feed", "Feed", Color(0.76, 0.52, 0.42))
	_add_app_icon(grid, "photos", "Photos", Color(0.55, 0.72, 0.55))
	return home

func _add_app_icon(grid: GridContainer, screen_id: String, label: String, color: Color) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var icon := Button.new()
	icon.custom_minimum_size = Vector2(96, 96)
	icon.text = label.substr(0, 1)
	icon.add_theme_font_size_override("font_size", 40)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(22)
	icon.add_theme_stylebox_override("normal", style)
	var hstyle := style.duplicate()
	hstyle.bg_color = color.lightened(0.15)
	icon.add_theme_stylebox_override("hover", hstyle)
	icon.pressed.connect(func() -> void: _show_screen(screen_id))
	box.add_child(icon)
	var cap := Label.new()
	cap.text = label
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 13)
	cap.add_theme_color_override("font_color", Color(0.92, 0.88, 0.82))
	box.add_child(cap)
	grid.add_child(box)

func _show_screen(id: String) -> void:
	for key in _screens:
		_screens[key].visible = key == id
	_current = _screens.get(id)
	_back_button.visible = id != "home"
	match id:
		"home":
			_title_label.text = "phone"
		"chats":
			_title_label.text = "Chats"
		"feed":
			_title_label.text = "CityPulse"
		"photos":
			_title_label.text = "Photos"
	if _current != null and _current.has_method("refresh"):
		_current.refresh()
