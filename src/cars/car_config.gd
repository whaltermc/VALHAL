extends Node
## Autoload: the player's car configuration — paint, rims, spoiler and camber.
## Garage UI edits it; the car rebuilds its visual when it changes; SaveManager
## persists it.

signal changed

const PAINTS := [
	Color("c0392b"), Color("2980b9"), Color("f1c40f"), Color("27ae60"),
	Color("8e44ad"), Color("e67e22"), Color("ecf0f1"), Color("2c3e50"),
]
const RIMS := [
	Color("f5f5f5"), Color("2b2b2b"), Color("d4af37"), Color("b87333"),
]
const CAMBERS := [0.0, -3.0, -6.0]

var paint := PAINTS[0]
var rim := RIMS[0]
var spoiler := true
var camber_deg := -3.0
var best_lap := 0.0

func to_dict() -> Dictionary:
	return {
		"paint": [paint.r, paint.g, paint.b],
		"rim": [rim.r, rim.g, rim.b],
		"spoiler": spoiler,
		"camber": camber_deg,
		"best_lap": best_lap,
	}

func from_dict(dict: Dictionary) -> void:
	var paint_arr: Variant = dict.get("paint")
	if paint_arr is Array and paint_arr.size() == 3:
		paint = Color(paint_arr[0], paint_arr[1], paint_arr[2])
	var rim_arr: Variant = dict.get("rim")
	if rim_arr is Array and rim_arr.size() == 3:
		rim = Color(rim_arr[0], rim_arr[1], rim_arr[2])
	spoiler = bool(dict.get("spoiler", spoiler))
	camber_deg = float(dict.get("camber", camber_deg))
	best_lap = float(dict.get("best_lap", best_lap))

func notify_changed() -> void:
	changed.emit()
