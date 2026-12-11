extends Node
## Autoload: global signal hub. Keeps cross-system communication decoupled.

signal fps_overlay_toggled(shown: bool)
signal quality_preset_changed(preset: String)
signal dialogue_requested(id: String)
