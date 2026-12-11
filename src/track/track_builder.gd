class_name TrackBuilder
extends Node3D
## Lays the OVERHAUL drift circuit into the ChunkManager's voxel data: a banked
## annulus of asphalt with red/white kerbs, an outer tire barrier, grass
## infield and outfield, a checkered start/finish line under a glowing gantry,
## and floodlight pylons. The chunk mesher turns it into meshes + collision.

const CENTER := Vector2(48.0, 48.0)
const R_INNER := 24.0
const R_OUTER := 34.0
const START_ANGLE := 0.0

var manager: ChunkManager
var rng := RandomNumberGenerator.new()

func _init(mgr: ChunkManager) -> void:
	manager = mgr
	rng.seed = 771122

func build() -> void:
	_ground()
	_track_surface()
	_barrier()
	_start_line()
	_gantry()
	_floodlights()
	manager.remesh_all()

func _put(x: int, y: int, z: int, id: int) -> void:
	manager.data.set_block(Vector3i(x, y, z), id)

func _fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				_put(x, y, z, id)

func _ground() -> void:
	_fill(0, 1, 0, 95, 2, 95, BlockRegistry.CONCRETE)
	for z in range(0, 96):
		for x in range(0, 96):
			var r := Vector2(x + 0.5, z + 0.5).distance_to(CENTER)
			if r > R_OUTER + 1.5 or r < R_INNER - 1.5:
				_put(x, 3, z, BlockRegistry.FOLIAGE)
			else:
				_put(x, 3, z, BlockRegistry.CONCRETE)

func _track_surface() -> void:
	for z in range(0, 96):
		for x in range(0, 96):
			var pos := Vector2(x + 0.5, z + 0.5)
			var r := pos.distance_to(CENTER)
			var ang := atan2(pos.y - CENTER.y, pos.x - CENTER.x)
			if r >= R_INNER and r <= R_OUTER:
				var id := BlockRegistry.ASPHALT
				var edge := minf(r - R_INNER, R_OUTER - r)
				if edge < 1.0:
					id = BlockRegistry.SIGN_RED if int(absf(ang) * 4.0) % 2 == 0 \
						else BlockRegistry.SIDEWALK
				_put(x, 3, z, id)

func _barrier() -> void:
	var steps := 220
	for i in steps:
		var ang := TAU * i / steps
		var r := R_OUTER + 1.0
		var x := int(CENTER.x + cos(ang) * r)
		var z := int(CENTER.y + sin(ang) * r)
		_fill(x, 4, z, x, 4, z, BlockRegistry.SIGN_RED if i % 2 == 0 else BlockRegistry.SIDEWALK)
		if i % 18 == 0:
			_fill(x, 5, z, x, 5, z, BlockRegistry.METAL)
	var inner_steps := 180
	for i in inner_steps:
		var ang := TAU * i / inner_steps
		var r := R_INNER - 1.0
		var x := int(CENTER.x + cos(ang) * r)
		var z := int(CENTER.y + sin(ang) * r)
		_fill(x, 4, z, x, 4, z, BlockRegistry.SIDEWALK if i % 2 == 0 else BlockRegistry.SIGN_RED)

func _start_line() -> void:
	for dz in range(-5, 6):
		for w in range(0, 10):
			var x := int(CENTER.x + R_INNER + w)
			var z := int(CENTER.y + dz)
			_put(x, 3, z, BlockRegistry.SIDEWALK if w % 2 == 0 else BlockRegistry.WIRE)

func _gantry() -> void:
	var x0 := int(CENTER.x + R_INNER - 0.5)
	var x1 := int(CENTER.x + R_OUTER + 0.5)
	var z := int(CENTER.y)
	_fill(x0, 4, z - 1, x0, 7, z - 1, BlockRegistry.METAL)
	_fill(x1, 4, z - 1, x1, 7, z - 1, BlockRegistry.METAL)
	_fill(x0, 8, z - 1, x1, 8, z - 1, BlockRegistry.METAL)
	_fill(x0 + 2, 7, z - 1, x1 - 2, 7, z - 1, BlockRegistry.SIGN_TEAL)

func _floodlights() -> void:
	for i in 4:
		var ang := TAU * i / 4.0 + PI / 4.0
		var r := R_OUTER + 3.0
		var x := int(CENTER.x + cos(ang) * r)
		var z := int(CENTER.y + sin(ang) * r)
		_fill(x, 4, z, x, 9, z, BlockRegistry.METAL)
		_fill(x - 1, 10, z, x + 1, 10, z, BlockRegistry.SIGN_YELLOW)
