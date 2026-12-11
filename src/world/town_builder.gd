class_name TownBuilder
extends Node3D
## Builds San Vicente, Camarines Norte (4609) as a 160×160 voxel world:
## the landlocked town between Daet and the Mt. Labo ridges — rolling forested
## hills west with Mananap Falls and its plunge pool, a wadeable river winding
## through the valley, rice lands east, coconut groves north, and the poblacion
## (Kanluran/Silangan): plaza with fountain, St. Vincent Ferrer Parish,
## munisipyo, covered court, public market, the Daet road with its welcome
## arch, barangay roads with waiting sheds, bahay kubo clusters, and a fiesta
## kite over the plaza. All 9 barangays are signed on the roads.

const SIZE := 160

var manager: ChunkManager

func _init(mgr: ChunkManager) -> void:
	manager = mgr

func build() -> void:
	_terrain()
	_poblacion()
	_houses()
	_kubos()
	_palms_and_trees()
	_sheds_and_signs()
	manager.remesh_all()
	_festival_kite()

func _put(x: int, y: int, z: int, id: int) -> void:
	if x < 0 or z < 0 or x >= SIZE or z >= SIZE:
		return
	manager.data.set_block(Vector3i(x, y, z), id)

func _column(x: int, z: int, top: int, ground: int, sub: int) -> void:
	for y in range(1, top):
		_put(x, y, z, sub)
	_put(x, top, z, ground)

func _hash(x: int, z: int, salt: int = 0) -> float:
	var n := x * 374761393 + z * 668265263 + salt * 1274126177
	n = (n ^ (n >> 13)) * 1274126177
	return float(absi(n) % 1000) / 1000.0

func _dist_to_poly(x: float, z: float, pts: Array) -> float:
	var best := 9999.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t := clampf((Vector2(x, z) - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, Vector2(x, z).distance_to(a + ab * t))
	return best

const RIVER := [
	Vector2(16, 53), Vector2(36, 57), Vector2(52, 63), Vector2(62, 73),
	Vector2(64, 92), Vector2(70, 112), Vector2(80, 132), Vector2(86, 159),
]
const DAET_ROAD := [Vector2(159, 90), Vector2(96, 90)]
const ROAD_NORTH := [Vector2(68, 78), Vector2(68, 58), Vector2(78, 40), Vector2(92, 22)]
const ROAD_WEST := [Vector2(60, 87), Vector2(44, 75), Vector2(30, 63), Vector2(24, 57)]
const ROAD_SOUTH := [Vector2(67, 95), Vector2(67, 106), Vector2(76, 124), Vector2(88, 146)]

func _terrain() -> void:
	for z in SIZE:
		for x in SIZE:
			var h := _terrain_h(x, z)
			var top := BlockRegistry.FOLIAGE
			var river_d := _dist_to_poly(x, z, RIVER)
			if river_d < 1.6:
				_column(x, z, 2, BlockRegistry.CONCRETE, BlockRegistry.CONCRETE)
				_put(x, 2, z, BlockRegistry.CONCRETE)
				_put(x, 3, z, BlockRegistry.WATER)
				continue
			if _dist_to_poly(x, z, DAET_ROAD) < 2.6:
				top = BlockRegistry.ASPHALT
			elif _dist_to_poly(x, z, ROAD_NORTH) < 2.0 \
					or _dist_to_poly(x, z, ROAD_WEST) < 2.0 \
					or _dist_to_poly(x, z, ROAD_SOUTH) < 2.0:
				top = BlockRegistry.CONCRETE
			elif x >= 100 and x <= 150 and z >= 60 and z <= 110:
				if (x % 12 < 1) or (z % 12 < 1):
					top = BlockRegistry.SIDEWALK
				else:
					top = BlockRegistry.RICE
				h = 3
			_column(x, z, h, top, BlockRegistry.CONCRETE)
	_falls_and_pool()
	_bridge()

func _terrain_h(x: int, z: int) -> int:
	if x >= 100 and x <= 150 and z >= 60 and z <= 110:
		return 3
	var h := 3
	if x < 26 and (z < 44 or z > 62):
		h += int((26 - x) * 0.30)
	elif x < 22:
		h += int((22 - x) * 0.25)
	if z > 128:
		h += int((z - 128) * 0.18)
	if x > 118 and z < 26:
		h += int((26 - z) * 0.12)
	h += int(1.4 * (sin(x * 0.21) * sin(z * 0.17) + 1.0))
	return clampi(h, 3, 14)

func _falls_and_pool() -> void:
	for z in range(46, 64):
		for x in range(7, 14):
			var h := 8 + int(2.0 * sin(z * 0.5))
			for y in range(4, h):
				_put(x, y, z, BlockRegistry.STONE)
			_put(x, h, z, BlockRegistry.STONE)
	for z in range(50, 60):
		for x in range(14, 25):
			_put(x, 2, z, BlockRegistry.CONCRETE)
			_put(x, 3, z, BlockRegistry.WATER)
	for z in range(52, 56):
		for y in range(4, 10):
			_put(13, y, z, BlockRegistry.WATER)
	for z in range(50, 58):
		for x in range(27, 40):
			if _hash(x, z, 7) < 0.65:
				_put(x, 4, z, BlockRegistry.FOLIAGE)
				_put(x, 5, z, BlockRegistry.FOLIAGE)
	var raft_x := 18
	for dz in range(0, 2):
		for dx in range(0, 3):
			_put(raft_x + dx, 4, 53 + dz, BlockRegistry.WOOD)

func _bridge() -> void:
	for z in range(90, 96):
		for x in range(62, 67):
			_put(x, 4, z, BlockRegistry.WOOD)
	for z in [90, 95]:
		for x in range(62, 67):
			_put(x, 5, z, BlockRegistry.WOOD)
			if x % 2 == 0:
				_put(x, 6, z, BlockRegistry.WOOD)

func _poblacion() -> void:
	for z in range(78, 95):
		for x in range(58, 78):
			_column(x, z, 3, BlockRegistry.CONCRETE, BlockRegistry.CONCRETE)
	for x in range(58, 79):
		_put(x, 3, 78, BlockRegistry.SIDEWALK)
		_put(x, 3, 94, BlockRegistry.SIDEWALK)
	for z in range(78, 95):
		_put(58, 3, z, BlockRegistry.SIDEWALK)
		_put(77, 3, z, BlockRegistry.SIDEWALK)
	for z in range(84, 89):
		for x in range(66, 71):
			_put(x, 3, z, BlockRegistry.WATER)
	for dx in [-2, 2]:
		for dz in [-2, 2]:
			_put(68 + dx, 4, 86 + dz, BlockRegistry.STONE)
	_put(68, 4, 86, BlockRegistry.STONE)
	_put(68, 5, 86, BlockRegistry.STONE)
	_put(68, 6, 86, BlockRegistry.WATER)
	for x in range(61, 66):
		_put(x, 4, 91, BlockRegistry.WOOD)
		_put(x, 4, 81, BlockRegistry.WOOD)
	_church()
	_munisipyo()
	_court()
	_market()
	_acacia(62, 92)
	_acacia(75, 79)
	for y in range(4, 11):
		_put(75, y, 92, BlockRegistry.METAL)
	_put(75, 11, 92, BlockRegistry.PAINT_BLUE)
	_put(75, 10, 92, BlockRegistry.SIGN_RED)

func _church() -> void:
	for z in range(64, 74):
		for x in range(64, 75):
			for y in range(4, 10):
				_put(x, y, z, BlockRegistry.CONCRETE)
			_put(x, 10, z, BlockRegistry.ROOF)
	for x in range(65, 74):
		_put(x, 11, 68, BlockRegistry.ROOF)
		_put(x, 12, 68, BlockRegistry.ROOF)
	for z in range(64, 74):
		_put(64, 11, z, BlockRegistry.CONCRETE)
		_put(74, 11, z, BlockRegistry.CONCRETE)
	for z in range(67, 70):
		_put(69, 7, z, BlockRegistry.STOREFRONT)
		_put(70, 7, z, BlockRegistry.STOREFRONT)
		_put(69, 5, z, BlockRegistry.STOREFRONT)
		_put(70, 5, z, BlockRegistry.STOREFRONT)
	_put(69, 8, 73, BlockRegistry.WINDOW)
	_put(70, 8, 73, BlockRegistry.WINDOW)
	_put(69, 8, 64, BlockRegistry.WINDOW)
	_put(70, 8, 64, BlockRegistry.WINDOW)
	for z in range(64, 67):
		for x in range(64, 67):
			for y in range(4, 15):
				_put(x, y, z, BlockRegistry.CONCRETE)
	_put(65, 15, 65, BlockRegistry.WINDOW_DARK)
	for y in range(16, 19):
		_put(65, y, 65, BlockRegistry.METAL)
	_put(64, 18, 65, BlockRegistry.METAL)
	_put(66, 18, 65, BlockRegistry.METAL)
	_put(65, 19, 65, BlockRegistry.METAL)
	_put(65, 18, 65, BlockRegistry.SIGN_YELLOW)

func _munisipyo() -> void:
	for z in range(80, 91):
		for x in range(80, 93):
			for y in range(4, 9):
				_put(x, y, z, BlockRegistry.PAINT_BLUE)
			_put(x, 9, z, BlockRegistry.CONCRETE)
	for x in range(81, 92, 2):
		_put(x, 6, 80, BlockRegistry.WINDOW)
		_put(x, 6, 90, BlockRegistry.WINDOW_DARK)
	for x in range(83, 90):
		_put(x, 9, 79, BlockRegistry.SIGN_TEAL)
	for z in range(85, 88):
		_put(80, 5, z, BlockRegistry.STOREFRONT)
		_put(80, 4, z, BlockRegistry.SIDEWALK)

func _court() -> void:
	for z in range(99, 110):
		for x in range(58, 74):
			_column(x, z, 3, BlockRegistry.SIDEWALK, BlockRegistry.CONCRETE)
	for x in range(59, 74):
		_put(x, 3, 99, BlockRegistry.TARMAC_LINE)
		_put(x, 3, 109, BlockRegistry.TARMAC_LINE)
	for z in range(99, 110):
		_put(58, 3, z, BlockRegistry.TARMAC_LINE)
		_put(73, 3, z, BlockRegistry.TARMAC_LINE)
	for pt in [Vector2(59, 100), Vector2(72, 100), Vector2(59, 108), Vector2(72, 108)]:
		for y in range(4, 8):
			_put(int(pt.x), y, int(pt.y), BlockRegistry.METAL)
	for z in range(99, 110):
		for x in range(58, 74):
			_put(x, 8, z, BlockRegistry.ROOF)
	_put(59, 6, 104, BlockRegistry.SIDEWALK)
	_put(59, 6, 105, BlockRegistry.METAL)

func _market() -> void:
	for z in range(79, 91, 4):
		for x in range(44, 57, 6):
			for dx in range(0, 5):
				for y in range(4, 6):
					_put(x + dx, y, z, BlockRegistry.WOOD)
				_put(x + dx, 6, z, BlockRegistry.ROOF)
			var awning: int = [BlockRegistry.SIGN_RED, BlockRegistry.SIGN_TEAL,
				BlockRegistry.SIGN_YELLOW][(x / 6 + z / 4) % 3]
			_put(x + 2, 5, z - 1, awning)
			_put(x + 1, 4, z + 1, BlockRegistry.CRATE)
			_put(x + 3, 4, z + 1, BlockRegistry.CRATE)

func _house(x: int, z: int, wall: int) -> void:
	for dz in range(0, 5):
		for dx in range(0, 6):
			for y in range(4, 7):
				_put(x + dx, y, z + dz, wall)
			_put(x + dx, 7, z + dz, BlockRegistry.ROOF)
	for dx in [0, 5]:
		for dz in range(0, 5):
			_put(x + dx, 5, z + dz, BlockRegistry.WINDOW_DARK if dz % 2 == 0 else wall)
	for dx in range(2, 4):
		_put(x + dx, 4, z, BlockRegistry.STOREFRONT)
		_put(x + dx, 5, z, BlockRegistry.WINDOW)

func _kubo(x: int, z: int) -> void:
	for dx in [0, 3]:
		for dz in [0, 3]:
			_put(x + dx, 4, z + dz, BlockRegistry.WOOD)
			_put(x + dx, 5, z + dz, BlockRegistry.WOOD)
	for dz in range(0, 4):
		for dx in range(0, 4):
			_put(x + dx, 6, z + dz, BlockRegistry.WOOD)
	for dz in range(0, 4):
		for dx in range(0, 4):
			_put(x + dx, 7, z + dz, BlockRegistry.ROOF)
	for dz in range(0, 2):
		for dx in range(0, 2):
			_put(x + dx, 8, z + dz, BlockRegistry.ROOF)

func _palm(x: int, z: int) -> void:
	var h := 4 + int(_hash(x, z, 3) * 3.0)
	for y in range(4, 4 + h):
		_put(x, y, z, BlockRegistry.WOOD)
	var top := 4 + h
	_put(x, top, z, BlockRegistry.FOLIAGE)
	for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_put(x + off.x, top, z + off.y, BlockRegistry.FOLIAGE)
		_put(x + off.x * 2, top - 1, z + off.y * 2, BlockRegistry.FOLIAGE)

func _acacia(x: int, z: int) -> void:
	for y in range(4, 9):
		_put(x, y, z, BlockRegistry.WOOD)
		_put(x + 1, y, z, BlockRegistry.WOOD)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if dx * dx + dz * dz <= 10:
				_put(x + dx, 9, z + dz, BlockRegistry.FOLIAGE)
				if absi(dx) + absi(dz) < 3:
					_put(x + dx, 10, z + dz, BlockRegistry.FOLIAGE)

func _palms_and_trees() -> void:
	for z in range(14, 52, 5):
		for x in range(30, 96, 7):
			if _hash(x, z, 11) < 0.45:
				_palm(x + int(_hash(x, z, 5) * 3.0), z + int(_hash(x, z, 9) * 3.0))
	for z in range(120, 150, 7):
		for x in range(30, 90, 9):
			if _hash(x, z, 17) < 0.4:
				_palm(x, z)
	for z in range(60, 120, 8):
		for x in range(6, 24, 6):
			if _hash(x, z, 23) < 0.5:
				_acacia(x, z)

func _kubos() -> void:
	for z in range(28, 44, 7):
		for x in range(112, 136, 9):
			_kubo(x, z)
	for z in range(126, 140, 7):
		for x in range(34, 58, 9):
			_kubo(x, z)

func _houses() -> void:
	var walls := [BlockRegistry.PAINT_GREEN, BlockRegistry.BRICK_RED,
		BlockRegistry.PAINT_BLUE, BlockRegistry.CONCRETE]
	var i := 0
	for x in range(104, 154, 9):
		_house(x, 82, walls[i % walls.size()])
		_house(x, 96, walls[(i + 1) % walls.size()])
		i += 1
	for x in range(60, 92, 10):
		_house(x, 116, walls[i % walls.size()])
		i += 1

func _shed(x: int, z: int) -> void:
	_put(x, 4, z, BlockRegistry.WOOD)
	_put(x, 5, z, BlockRegistry.WOOD)
	_put(x + 3, 4, z, BlockRegistry.WOOD)
	_put(x + 3, 5, z, BlockRegistry.WOOD)
	for dx in range(0, 4):
		_put(x + dx, 6, z, BlockRegistry.ROOF)
	_put(x + 1, 4, z + 1, BlockRegistry.WOOD)
	_put(x + 2, 4, z + 1, BlockRegistry.WOOD)

func _signpost(x: int, z: int) -> void:
	_put(x, 4, z, BlockRegistry.METAL)
	_put(x, 5, z, BlockRegistry.SIGN_YELLOW)

func _sheds_and_signs() -> void:
	_shed(84, 87)
	_shed(124, 87)
	_signpost(96, 87)
	_signpost(70, 60)
	_signpost(80, 38)
	_signpost(94, 24)
	_signpost(46, 72)
	_signpost(26, 60)
	_signpost(69, 112)
	_signpost(80, 132)
	_signpost(90, 152)
	_signpost(66, 44)
	_shed(79, 42)
	_shed(48, 76)
	_shed(90, 150)
	_welcome_arch()

func _welcome_arch() -> void:
	for z in [86, 94]:
		for x in range(152, 156):
			for y in range(4, 9):
				_put(x, y, z, BlockRegistry.CONCRETE)
	for x in range(152, 156):
		_put(x, 9, 87, BlockRegistry.SIGN_TEAL)
		_put(x, 9, 93, BlockRegistry.SIGN_TEAL)
	for z in range(87, 94):
		_put(153, 9, z, BlockRegistry.SIGN_TEAL)
		_put(154, 9, z, BlockRegistry.SIGN_TEAL)
	_put(153, 10, 90, BlockRegistry.SIGN_YELLOW)
	_put(154, 10, 90, BlockRegistry.SIGN_YELLOW)

func _festival_kite() -> void:
	var props := PropBatches.new()
	props.name = "Kite"
	add_child(props)
	var diamond: Array[Transform3D] = [Transform3D(Basis.IDENTITY,
		Vector3(72, 16.5, 84))]
	props.add_boxes(Vector3(0.15, 2.4, 2.4), Color(0.98, 0.80, 0.22), diamond)
	var tail: Array[Transform3D] = []
	for i in 4:
		tail.append(Transform3D(Basis.IDENTITY, Vector3(72 + i * 0.15, 15.2 - i * 0.9, 84.6 + i * 0.3)))
	props.add_boxes(Vector3(0.12, 0.12, 0.12), Color(0.95, 0.42, 0.30), tail)
