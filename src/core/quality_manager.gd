extends Node
## Autoload: quality presets loaded from data/quality/presets.json.
## Emits preset_changed; main.gd applies settings to viewport, sky and sun.

signal preset_changed(preset: String, settings: Dictionary)

const PRESETS_PATH := "res://data/quality/presets.json"
const ORDER: Array[String] = ["low", "medium", "high"]

var presets: Dictionary = {}
var current: String = "medium"

func _ready() -> void:
	_load_presets()
	if presets.is_empty():
		presets = {
			"low": {"render_scale": 0.65, "msaa_3d": 0, "glow": false, "fog": false, "shadows": false, "rain": false},
			"medium": {"render_scale": 0.85, "msaa_3d": 0, "glow": true, "fog": true, "shadows": true, "rain": true},
			"high": {"render_scale": 1.0, "msaa_3d": 1, "glow": true, "fog": true, "shadows": true, "rain": true},
		}
	if not presets.has(current):
		current = ORDER[0]

func settings_for(preset: String) -> Dictionary:
	return presets.get(preset, {})

func set_preset(preset: String) -> void:
	if not presets.has(preset):
		return
	current = preset
	preset_changed.emit(current, settings_for(current))

func cycle() -> void:
	var idx := ORDER.find(current)
	set_preset(ORDER[(idx + 1) % ORDER.size()])

func _load_presets() -> void:
	if not FileAccess.file_exists(PRESETS_PATH):
		return
	var file := FileAccess.open(PRESETS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		presets = parsed
