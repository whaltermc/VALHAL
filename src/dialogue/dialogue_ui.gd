class_name DialogueUI
extends CanvasLayer
## Bottom dialogue panel: portrait, name, typewriter text, and touch-friendly
## choice buttons. Driven by a DialogueEngine instance; taps/clicks/Space
## advance. Disables player input while open.

const CHARS_PER_SEC := 45.0
const PORTRAIT_COLORS := {
	"Mira": Color(0.85, 0.62, 0.45),
	"Aling Neda": Color(0.72, 0.45, 0.55),
	"Kiko": Color(0.45, 0.55, 0.72),
}

var _engine: DialogueEngine
var _open := false
var _typing := false
var _type_progress := 0.0
var _full_text := ""
var _choices: Array = []
var _choice_count := 0

var _panel: PanelContainer
var _portrait: Panel
var _portrait_initial: Label
var _name_label: Label
var _text_label: RichTextLabel
var _choices_box: VBoxContainer

func _ready() -> void:
	layer = 20
	visible = false
	add_to_group("dialogue_ui")
	_build_ui()
	EventBus.dialogue_requested.connect(start)

func is_open() -> bool:
	return _open

func start(id: String) -> void:
	if _open:
		return
	_engine = DialogueEngine.new()
	_engine.node_entered.connect(_on_node_entered)
	_engine.dialogue_finished.connect(_on_finished)
	_engine.start(id)
	_open = true
	visible = true
	Controls.input_enabled = false

func _build_ui() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.12, 0.92)
	style.border_color = Color(0.98, 0.62, 0.36, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 16.0
	_panel.offset_right = -16.0
	_panel.offset_top = -230.0
	_panel.offset_bottom = -16.0
	add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_panel.add_child(row)

	_portrait = Panel.new()
	_portrait.custom_minimum_size = Vector2(128, 128)
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.2, 0.16, 0.25)
	pstyle.set_corner_radius_all(10)
	_portrait.add_theme_stylebox_override("panel", pstyle)
	row.add_child(_portrait)

	_portrait_initial = Label.new()
	_portrait_initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_initial.add_theme_font_size_override("font_size", 52)
	_portrait.add_child(_portrait_initial)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 18)
	_name_label.add_theme_color_override("font_color", Color(0.98, 0.72, 0.45))
	col.add_child(_name_label)

	_text_label = RichTextLabel.new()
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.fit_content = false
	_text_label.scroll_active = false
	_text_label.add_theme_font_size_override("normal_font_size", 17)
	col.add_child(_text_label)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	col.add_child(_choices_box)

func _on_node_entered(node: Dictionary) -> void:
	var speaker := str(node.get("speaker", "???"))
	_name_label.text = speaker
	_portrait_initial.text = speaker.substr(0, 1)
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = PORTRAIT_COLORS.get(speaker, Color(0.25, 0.2, 0.3))
	pstyle.set_corner_radius_all(10)
	_portrait.add_theme_stylebox_override("panel", pstyle)

	_full_text = str(node.get("text", ""))
	_text_label.text = "[color=#f2ead8]%s[/color]" % _full_text
	_text_label.visible_characters = 0
	_type_progress = 0.0
	_typing = _full_text.length() > 0

	_choices = _engine.get_choices()
	_clear_choices()
	_choice_count = 0

func _process(delta: float) -> void:
	if not _open or not _typing:
		return
	_type_progress += delta * CHARS_PER_SEC
	_text_label.visible_characters = int(_type_progress)
	if _text_label.visible_characters >= _full_text.length():
		_text_label.visible_characters = -1
		_typing = false
		_show_choices()

func _show_choices() -> void:
	if _choices.is_empty():
		return
	for choice in _choices:
		var btn := Button.new()
		btn.text = str(choice.get("text", "..."))
		btn.add_theme_font_size_override("font_size", 16)
		var index := _choice_count
		_choice_count += 1
		btn.pressed.connect(func() -> void: _engine.choose(index))
		_choices_box.add_child(btn)

func _clear_choices() -> void:
	for child in _choices_box.get_children():
		child.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var advance := false
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		advance = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		advance = true
	elif event is InputEventScreenTouch and not event.pressed:
		advance = true
	if not advance:
		return
	if _typing:
		_typing = false
		_text_label.visible_characters = -1
		_show_choices()
	elif _choices.is_empty():
		_engine.advance()
	get_viewport().set_input_as_handled()

func _on_finished(_id: String) -> void:
	_open = false
	visible = false
	Controls.input_enabled = true
	EventBus.dialogue_finished.emit(_id)
