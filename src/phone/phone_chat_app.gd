class_name PhoneChatApp
extends Control
## Chats app: thread list + conversation view with typed replies. Reply options
## come from data/phone/chats.json; picking one simulates typing it into the
## input bar, sends it as a bubble, then the other side answers after a delay.
## Replies can set story flags.

const CHARS_PER_SEC := 40.0
const THEM_DELAY := 1.2
const DATA_PATH := "res://data/phone/chats.json"

var _data: Dictionary = {}
var _state: Dictionary = {}
var _open_thread := ""
var _list_box: VBoxContainer
var _chat_root: VBoxContainer
var _chat_header: Button
var _bubbles: VBoxContainer
var _scroll: ScrollContainer
var _reply_box: VBoxContainer
var _input_label: Label

func _ready() -> void:
	_load()
	_build()
	_show_list()

func _load() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_data = parsed

func _threads() -> Array:
	return _data.get("threads", [])

func _thread(id: String) -> Dictionary:
	for t in _threads():
		if str(t.get("id", "")) == id:
			return t
	return {}

func _thread_state(id: String) -> Dictionary:
	if not _state.has(id):
		_state[id] = {
			"step": 0, "log": [], "typing_you": "", "you_progress": 0.0,
			"them_queue": [], "them_cooldown": 0.0,
		}
	return _state[id]

func refresh() -> void:
	if _open_thread == "":
		_show_list()
	else:
		_show_chat()

func _build() -> void:
	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 10)
	_list_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_list_box)

	_chat_root = VBoxContainer.new()
	_chat_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chat_root.add_theme_constant_override("separation", 8)
	_chat_root.visible = false
	add_child(_chat_root)

	_chat_header = Button.new()
	_chat_header.text = "< threads"
	_chat_header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_chat_header.add_theme_font_size_override("font_size", 15)
	_chat_header.pressed.connect(_back_to_list)
	_chat_root.add_child(_chat_header)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_chat_root.add_child(_scroll)
	_bubbles = VBoxContainer.new()
	_bubbles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubbles.add_theme_constant_override("separation", 6)
	_scroll.add_child(_bubbles)

	_reply_box = VBoxContainer.new()
	_reply_box.add_theme_constant_override("separation", 6)
	_chat_root.add_child(_reply_box)

	_input_label = Label.new()
	_input_label.add_theme_font_size_override("font_size", 14)
	_input_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	_chat_root.add_child(_input_label)

func _back_to_list() -> void:
	_open_thread = ""
	_show_list()

func _show_list() -> void:
	_open_thread = ""
	_chat_root.visible = false
	_list_box.visible = true
	for child in _list_box.get_children():
		child.queue_free()
	for t in _threads():
		var id := str(t.get("id", ""))
		var name := str(t.get("name", "???"))
		var preview := ""
		var st := _thread_state(id)
		if st["log"].size() > 0:
			preview = str(st["log"][st["log"].size() - 1]["text"])
		elif t.get("steps", []).size() > 0:
			var first: Dictionary = t["steps"][0].get("incoming", [{}])[0]
			preview = str(first.get("text", ""))
		var btn := Button.new()
		btn.text = "%s\n%s" % [name, preview]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(func() -> void:
			_open_thread = id
			if _thread_state(id)["log"].is_empty():
				_queue_initial(id)
			_show_chat())
		_list_box.add_child(btn)

func _show_chat() -> void:
	_list_box.visible = false
	_chat_root.visible = true
	var t := _thread(_open_thread)
	_chat_header.text = "< %s" % str(t.get("name", "???"))
	_rebuild_bubbles()
	_refresh_replies()

func _rebuild_bubbles() -> void:
	for child in _bubbles.get_children():
		child.queue_free()
	var st := _thread_state(_open_thread)
	for msg in st["log"]:
		_add_bubble(str(msg["from"]), str(msg["text"]), str(msg.get("time", "")))
	_scroll_to_bottom.call_deferred()

func _scroll_to_bottom() -> void:
	_scroll.scroll_vertical = int(_bubbles.size.y) + 100000

func _add_bubble(from: String, text: String, time: String) -> void:
	var row := HBoxContainer.new()
	var bubble := PanelContainer.new()
	var style := StyleBoxFlat.new()
	var mine := from == "you"
	style.bg_color = Color(0.30, 0.42, 0.55) if mine else Color(0.22, 0.20, 0.27)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(8)
	bubble.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text if time == "" else "%s\n%s" % [text, time]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 0)
	label.add_theme_font_size_override("font_size", 14)
	bubble.add_child(label)
	label.custom_minimum_size = Vector2(minf(230.0, 40 + text.length() * 6.2), 0)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if mine:
		row.add_child(spacer)
		row.add_child(bubble)
	else:
		row.add_child(bubble)
		row.add_child(spacer)
	_bubbles.add_child(row)

func _refresh_replies() -> void:
	for child in _reply_box.get_children():
		child.queue_free()
	if _open_thread == "":
		return
	var st := _thread_state(_open_thread)
	var steps: Array = _thread(_open_thread).get("steps", [])
	if int(st["step"]) >= steps.size() or not st["them_queue"].is_empty() \
			or st["typing_you"] != "":
		_reply_box.visible = false
		return
	var replies: Array = steps[int(st["step"])]["replies"]
	_reply_box.visible = true
	for reply in replies:
		var btn := Button.new()
		btn.text = str(reply.get("text", ""))
		btn.add_theme_font_size_override("font_size", 14)
		var flags: Array = reply.get("set_flags", [])
		var thread_id := _open_thread
		btn.pressed.connect(func() -> void: _send(thread_id, str(reply.get("text", "")), flags))
		_reply_box.add_child(btn)

func _send(id: String, text: String, flags: Array) -> void:
	for flag in flags:
		StoryFlags.set_flag(str(flag))
	var st := _thread_state(id)
	st["typing_you"] = text
	st["you_progress"] = 0.0
	_refresh_replies()

func _queue_initial(id: String) -> void:
	var st := _thread_state(id)
	var steps: Array = _thread(id).get("steps", [])
	if steps.size() > 0:
		st["them_queue"] = (steps[0]["incoming"] as Array).duplicate()
		st["them_cooldown"] = 0.4

func _queue_next(id: String) -> void:
	var st := _thread_state(id)
	st["step"] = int(st["step"]) + 1
	var steps: Array = _thread(id).get("steps", [])
	if int(st["step"]) < steps.size():
		st["them_queue"] = (steps[int(st["step"])]["incoming"] as Array).duplicate()
		st["them_cooldown"] = 1.0
	_refresh_replies()

func _now() -> String:
	return "9:%02d PM" % [(randi() % 50) + 10]

func _process(delta: float) -> void:
	if _open_thread == "":
		return
	var st := _thread_state(_open_thread)
	if st["typing_you"] != "":
		st["you_progress"] = float(st["you_progress"]) + delta * CHARS_PER_SEC
		var n := mini(int(st["you_progress"]), str(st["typing_you"]).length())
		_input_label.text = str(st["typing_you"]).substr(0, n) + "|"
		if n >= str(st["typing_you"]).length():
			st["log"].append({"from": "you", "text": st["typing_you"], "time": _now()})
			st["typing_you"] = ""
			st["you_progress"] = 0.0
			_input_label.text = ""
			_queue_next(_open_thread)
			_rebuild_bubbles()
	if st["them_queue"].size() > 0:
		st["them_cooldown"] = float(st["them_cooldown"]) - delta
		if float(st["them_cooldown"]) <= 0.0:
			var msg: Dictionary = st["them_queue"].pop_front()
			st["log"].append(msg)
			st["them_cooldown"] = THEM_DELAY
			_rebuild_bubbles()
			_refresh_replies()
