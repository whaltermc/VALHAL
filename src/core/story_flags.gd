extends Node
## Autoload: story flags set by dialogue choices and events. Saves serialize
## this dictionary later.

signal flag_changed(flag: String)

var _flags: Dictionary = {}

func has_flag(flag: String) -> bool:
	return _flags.get(flag, false)

func set_flag(flag: String) -> void:
	if _flags.get(flag, false):
		return
	_flags[flag] = true
	flag_changed.emit(flag)

func to_dict() -> Dictionary:
	return _flags.duplicate()

func from_dict(dict: Dictionary) -> void:
	_flags = dict.duplicate()
