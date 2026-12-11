class_name BlockRegistry
extends RefCounted
## Static block palette. Color RGB is the albedo baked into vertex color;
## the alpha channel carries the emissive strength used by voxel_surface.gdshader.

const AIR := 0
const ASPHALT := 1
const SIDEWALK := 2
const CONCRETE := 3
const BRICK_RED := 4
const PAINT_BLUE := 5
const PAINT_GREEN := 6
const ROOF := 7
const WINDOW := 8
const WINDOW_DARK := 9
const SIGN_RED := 10
const SIGN_TEAL := 11
const SIGN_YELLOW := 12
const WOOD := 13
const METAL := 14
const FOLIAGE := 15
const POT := 16
const WATER_TANK := 17
const TARMAC_LINE := 18
const STOREFRONT := 19
const CRATE := 20
const WIRE := 21
const WATER := 22
const RICE := 23
const STONE := 24

const BLOCK_COUNT := 25

# Indexed by block id. alpha = emissive strength (0 = fully lit by lights only).
const DEFS := [
	Color(0.0, 0.0, 0.0, 0.0),        # AIR
	Color(0.16, 0.16, 0.18, 0.0),     # ASPHALT
	Color(0.62, 0.58, 0.52, 0.0),     # SIDEWALK
	Color(0.78, 0.73, 0.64, 0.0),     # CONCRETE
	Color(0.62, 0.36, 0.28, 0.0),     # BRICK_RED
	Color(0.36, 0.49, 0.60, 0.0),     # PAINT_BLUE
	Color(0.42, 0.58, 0.40, 0.0),     # PAINT_GREEN
	Color(0.48, 0.34, 0.26, 0.0),     # ROOF
	Color(1.0, 0.83, 0.55, 1.0),      # WINDOW (lit, emissive)
	Color(0.14, 0.19, 0.26, 0.12),    # WINDOW_DARK
	Color(1.0, 0.30, 0.28, 1.0),      # SIGN_RED
	Color(0.24, 0.85, 0.95, 1.0),     # SIGN_TEAL
	Color(1.0, 0.80, 0.22, 1.0),      # SIGN_YELLOW
	Color(0.52, 0.38, 0.25, 0.0),     # WOOD
	Color(0.55, 0.58, 0.62, 0.0),     # METAL
	Color(0.28, 0.52, 0.28, 0.0),     # FOLIAGE
	Color(0.68, 0.40, 0.28, 0.0),     # POT
	Color(0.82, 0.82, 0.80, 0.0),     # WATER_TANK
	Color(0.85, 0.80, 0.68, 0.0),     # TARMAC_LINE
	Color(0.13, 0.18, 0.24, 0.35),    # STOREFRONT
	Color(0.75, 0.42, 0.16, 0.0),     # CRATE
	Color(0.12, 0.13, 0.15, 0.0),     # WIRE
	Color(0.22, 0.44, 0.62, 0.15),    # WATER
	Color(0.66, 0.74, 0.30, 0.0),     # RICE
	Color(0.54, 0.54, 0.55, 0.0),     # STONE
]

static func color_of(id: int) -> Color:
	if id >= 0 and id < DEFS.size():
		return DEFS[id]
	return Color(1.0, 0.0, 1.0, 0.0)
