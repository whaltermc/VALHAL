class_name PhoneFeedApp
extends Control
## CityPulse social feed: posts loaded from data/phone/feed.json with like
## counters. Static for Milestone 4; later milestones can inject story posts.

const DATA_PATH := "res://data/phone/feed.json"

var _feed_box: VBoxContainer
var _loaded := false

func _ready() -> void:
	_feed_box = VBoxContainer.new()
	_feed_box.add_theme_constant_override("separation", 12)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_feed_box)
	add_child(scroll)

func refresh() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(DATA_PATH):
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	for post in parsed.get("posts", []):
		_add_post(post)

func _add_post(post: Dictionary) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.12, 0.19)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", style)
	_feed_box.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)

	var header := HBoxContainer.new()
	col.add_child(header)
	var avatar := Label.new()
	avatar.text = str(post.get("author", "?")).substr(0, 1)
	avatar.custom_minimum_size = Vector2(34, 34)
	avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_theme_font_size_override("font_size", 18)
	avatar.add_theme_color_override("font_color", Color.WHITE)
	var astyle := StyleBoxFlat.new()
	astyle.bg_color = Color(str(post.get("color", "#666666")))
	astyle.set_corner_radius_all(17)
	avatar.add_theme_stylebox_override("normal", astyle)
	header.add_child(avatar)
	var name_box := VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 0)
	var name_label := Label.new()
	name_label.text = str(post.get("author", "???"))
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.84))
	name_box.add_child(name_label)
	var handle_label := Label.new()
	handle_label.text = "%s  ·  %s" % [str(post.get("handle", "")), str(post.get("time", ""))]
	handle_label.add_theme_font_size_override("font_size", 12)
	handle_label.add_theme_color_override("font_color", Color(0.6, 0.56, 0.52))
	name_box.add_child(handle_label)
	header.add_child(name_box)

	var text_label := Label.new()
	text_label.text = str(post.get("text", ""))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 14)
	text_label.add_theme_color_override("font_color", Color(0.88, 0.85, 0.8))
	col.add_child(text_label)

	var likes := Label.new()
	likes.text = "%d likes" % int(post.get("likes", 0))
	likes.add_theme_font_size_override("font_size", 12)
	likes.add_theme_color_override("font_color", Color(0.98, 0.62, 0.36))
	col.add_child(likes)
