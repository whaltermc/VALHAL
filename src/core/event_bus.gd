extends Node
## Autoload: global signal hub. Keeps cross-system communication decoupled.

signal fps_overlay_toggled(shown: bool)
signal quality_preset_changed(preset: String)
signal dialogue_requested(id: String)
signal dialogue_finished(id: String)
signal phone_opened
signal minigame_requested(id: String)
signal minigame_completed(id: String)
signal objective_changed(text: String)
signal plaque_requested(title: String, body: String, flag: String)
signal landmark_discovered(id: String)
signal toast(text: String)
