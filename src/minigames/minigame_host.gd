class_name MinigameHost
extends CanvasLayer
## Full-screen host for short minigames. Currently runs the "signal" pattern
## memory game: the dead waiting-shed bulbs flash a growing sequence of clicks;
## the player echoes it on four pads. Success sets a story flag and autosaves.

var _config: Dictionary = {}
var _pads: Array[Button] = []
var _status: Label
var _title: Label
var _root: Control

var _sequence: Array = []
var _round := 0
var _rounds: Array = []
var _input_index := 0
var _state := "idle"
var _tones: Array = []

func _ready() -> void:
	layer = 25
	visible = false
	add_to_group("minigame_host")
	_build_ui()
	EventBus.minigame_requested.connect(_on_requested)

func _on_requested(id: String) -> void:
	if id == "signal":
		start_signal()

func start_signal() -> void:
	if _state != "idle":
		return
	_config = _load_config()
	if _config.is_empty():
		return
	_rounds = _config.get("rounds", [3, 4, 5])
	_build_tones()
	_round = 0
	visible = true
	Controls.input_enabled = false
	_title.text = str(_config.get("title", "SIGNAL"))
	_status.text = str(_config.get("intro", "Watch."))
	_next_round()

func _load_config() -> Dictionary:
	var path := "res://data/minigames/signal.json"
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.add_theme_constant_override("separation", 18)
	_root.add_child(box)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", Color(0.98, 0.72, 0.45))
	box.add_child(_title)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color(0.92, 0.88, 0.82))
	box.add_child(_status)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)

	var pad_colors := [
		Color(0.98, 0.62, 0.36), Color(0.45, 0.72, 0.78),
		Color(0.62, 0.78, 0.45), Color(0.78, 0.45, 0.72),
	]
	var pad_labels := ["o", "[]", "/\\", "<>"]
	for i in 4:
		var pad := Button.new()
		pad.custom_minimum_size = Vector2(110, 110)
		pad.text = pad_labels[i]
		pad.add_theme_font_size_override("font_size", 34)
		var style := StyleBoxFlat.new()
		style.bg_color = pad_colors[i] * 0.55
		style.set_corner_radius_all(14)
		pad.add_theme_stylebox_override("normal", style)
		var bright: StyleBoxFlat = style.duplicate()
		bright.bg_color = pad_colors[i].lightened(0.35)
		pad.add_theme_stylebox_override("pressed", bright)
		pad.add_theme_stylebox_override("hover", bright)
		var style_focus: StyleBoxFlat = style.duplicate()
		pad.add_theme_stylebox_override("focus", style_focus)
		pad.pressed.connect(_on_pad.bind(i))
		grid.add_child(pad)
		_pads.append(pad)

func _build_tones() -> void:
	_tones.clear()
	for freq in [311.0, 392.0, 466.0, 554.0]:
		_tones.append(_make_tone(freq))

func _make_tone(freq: float) -> AudioStreamWAV:
	var rate := 22050
	var length := int(rate * 0.16)
	var samples := PackedByteArray()
	samples.resize(length * 2)
	for i in length:
		var t := float(i) / rate
		var envelope := minf(t * 40.0, 1.0) * minf((0.16 - t) * 40.0, 1.0)
		var value := int(sin(TAU * freq * t) * 11000.0 * envelope)
		samples.encode_s16(i * 2, value)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = samples
	return wav

func _play_tone(index: int) -> void:
	if index < 0 or index >= _tones.size():
		return
	var player := AudioStreamPlayer.new()
	player.stream = _tones[index]
	player.volume_db = -6.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _flash(index: int) -> void:
	var pad := _pads[index]
	pad.modulate = Color(2.2, 2.2, 2.2)
	var tw := create_tween()
	tw.tween_property(pad, "modulate", Color.WHITE, 0.28)

func _next_round() -> void:
	var length := int(_rounds[_round])
	_sequence.clear()
	for i in length:
		_sequence.append(randi() % 4)
	_state = "showing"
	_status.text = "Pattern %d/%d — watch..." % [_round + 1, _rounds.size()]
	_show_sequence()

func _show_sequence() -> void:
	await get_tree().create_timer(0.7).timeout
	if _state != "showing":
		return
	for index: int in _sequence:
		_flash(index)
		_play_tone(index)
		await get_tree().create_timer(0.45).timeout
		if _state != "showing":
			return
	_state = "input"
	_input_index = 0
	_status.text = "Your turn — echo the clicks."

func _on_pad(index: int) -> void:
	if _state != "input":
		return
	_flash(index)
	_play_tone(index)
	if index != int(_sequence[_input_index]):
		_state = "showing"
		_status.text = str(_config.get("fail_line", "Again."))
		_show_sequence()
		return
	_input_index += 1
	if _input_index < _sequence.size():
		return
	_round += 1
	if _round >= _rounds.size():
		_finish(true)
	else:
		_state = "showing"
		_status.text = "Good. Next pattern..."
		_next_round()

func _finish(success: bool) -> void:
	_state = "done"
	_status.text = "The clicks settle into words..." if success else "It goes quiet."
	if success:
		StoryFlags.set_flag("signal_decoded")
		EventBus.minigame_completed.emit("signal")
	await get_tree().create_timer(1.2).timeout
	_state = "idle"
	visible = false
	Controls.input_enabled = true
