class_name DialogueEngine
extends RefCounted
## Runs a branching dialogue tree loaded from data/dialogue/<id>.json.
## Emits node_entered for every node; the UI decides pacing. Choices may set
## story flags and be conditional on them.

signal node_entered(node: Dictionary)
signal dialogue_finished(id: String)

var _id := ""
var _nodes: Dictionary = {}
var _current: Dictionary = {}
var _choices: Array = []

func start(id: String) -> void:
	_id = id
	var path := "res://data/dialogue/%s.json" % id
	if not FileAccess.file_exists(path):
		push_error("Dialogue file missing: %s" % path)
		dialogue_finished.emit(id)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_nodes = parsed.get("nodes", {})
		_enter(parsed.get("start", ""))
	else:
		dialogue_finished.emit(id)

func advance() -> void:
	if not _choices.is_empty():
		return
	if _current.has("next"):
		_enter(str(_current["next"]))
	else:
		_finish()

func choose(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	var choice: Dictionary = _choices[index]
	for flag in choice.get("set_flags", []):
		StoryFlags.set_flag(str(flag))
	if choice.has("next"):
		_enter(str(choice["next"]))
	else:
		_finish()

func get_choices() -> Array:
	return _choices

func _enter(key: String) -> void:
	var node: Dictionary = _nodes.get(key, {})
	if node.is_empty():
		_finish()
		return
	_current = node
	for flag in node.get("set_flags", []):
		StoryFlags.set_flag(str(flag))
	_choices = []
	for choice in node.get("choices", []):
		if choice.has("if_flag") and not StoryFlags.has_flag(str(choice["if_flag"])):
			continue
		_choices.append(choice)
	node_entered.emit(node)

func _finish() -> void:
	dialogue_finished.emit(_id)
