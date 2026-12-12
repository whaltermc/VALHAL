class_name TownBuilder
extends Node3D
## Builds San Vicente, Camarines Norte (4609) as a 1,536-block voxel map of
## the whole municipality at 1:4 land scale — 1 block = 1 m visually, walking
## distances between barangays compressed 4:1. The poblacion (Kanluran and
## Silangan) sits at the crossroads with plaza, fountain, St. Vincent Ferrer
## Parish, munisipyo, covered court and public market; barangay roads radiate
## to Fabrica, Asdum, Cabanbanan, Calabagas, San Jose, Iraya Sur and Man-Ogob;
## the Daet road enters from the west under the welcome arch; rice lands fill
## the Iraya Sur plain, coconut groves Man-Ogob and Fabrica; the Mananap River
## rises at the falls in the northwest hills and winds south past the town.
## Buildings and roads are painted up front; rolling terrain generates per
## chunk on demand — ChunkManager streams chunks around the camera, so the
## full map never exists in memory or on screen at once.

const SIZE := 1536
const GEN_LIMIT := SIZE >> 4
const CENTER := Vector2i(768, 768)
## Poblacion content keeps its original local coordinates, shifted by ORIGIN.
const ORIGIN := Vector3i(710, 0, 710)
## Falls content keeps its original local coordinates, shifted by FALLS_ORIGIN.
const FALLS_ORIGIN := Vector3i(228, 0, 398)

const RICE_RECT := Rect2i(890, 690, 220, 150)
const TOWN_RECT := Rect2i(730, 730, 170, 170)
const BRIDGE_VALLEY := Rect2i(596, 748, 70, 40)

## Real-ish bearings from the poblacion, compressed 4:1.
const BARANGAYS := [
	{"name": "Fabrica", "c": Vector2i(768, 468)},
	{"name": "Asdum", "c": Vector2i(520, 560)},
	{"name": "Cabanbanan", "c": Vector2i(500, 1000)},
	{"name": "Calabagas", "c": Vector2i(760, 1090)},
	{"name": "San Jose", "c": Vector2i(1030, 1030)},
	{"name": "Iraya Sur", "c": Vector2i(1080, 760)},
	{"name": "Man-Ogob", "c": Vector2i(1030, 500)},
]

const RIVER := [
	Vector2(268, 452), Vector2(360, 540), Vector2(470, 620), Vector2(560, 680),
	Vector2(618, 730), Vector2(632, 790), Vector2(680, 900), Vector2(740, 1050),
	Vector2(790, 1250), Vector2(830, 1528),
]
const DAET_ROAD := [
	Vector2(60, 768), Vector2(300, 768), Vector2(560, 768), Vector2(758, 768),
]
const BARANGAY_ROADS := [
	[Vector2(768, 748), Vector2(768, 600), Vector2(770, 480)],
	[Vector2(730, 745), Vector2(620, 650), Vector2(540, 585)],
	[Vector2(705, 795), Vector2(600, 900), Vector2(520, 985)],
	[Vector2(768, 830), Vector2(762, 950), Vector2(758, 1075)],
	[Vector2(825, 820), Vector2(920, 920), Vector2(1015, 1015)],
	[Vector2(862, 790), Vector2(950, 775), Vector2(1060, 765)],
	[Vector2(825, 715), Vector2(930, 600), Vector2(1020, 520)],
]

var manager: ChunkManager
var _off := Vector3i.ZERO
var _road_cells: Dictionary = {}
var _river_cells: Dictionary = {}

func _init(mgr: ChunkManager) -> void:
	manager = mgr

func build() -> void:
	_rasterize_polylines()
	_off = ORIGIN
	_poblacion()
	_houses()
	_kubos()
	_palms_and_trees()
	_sheds_and_signs()
	_off = FALLS_ORIGIN
	_falls_and_pool()
	_off = Vector3i.ZERO
	_welcome_arch()
	_bridge()
	_barangays()
	manager.chunk_generator = _generate_chunk
	manager.gen_limit = GEN_LIMIT
	_festival_kite()

func _put(x: int, y: int, z: int, id: int) -> void:
	_put_abs(x + _off.x, y, z + _off.z, id)

func _put_abs(x: int, y: int, z: int, id: int) -> void:
	if x < 0 or z < 0 or x >= SIZE or z >= SIZE:
		return
	manager.data.set_block(Vector3i(x, y, z), id)

## Writes only into air, so scattered trees never overwrite painted buildings.
func _put_soft(x: int, y: int, z: int, id: int) -> void:
	if x < 0 or z < 0 or x >= SIZE or z >= SIZE:
		return
	var p := Vector3i(x, y, z)
	if manager.data.get_block(p) == BlockRegistry.AIR:
		manager.data.set_block(p, id)

func _hash(x: int, z: int, salt: int = 0) -> float:
	var n := x * 374761393 + z * 668265263 + salt * 1274126177
	n = (n ^ (n >> 13)) * 1274126177
	return float(absi(n) % 1000) / 1000.0

func _rasterize_polylines() -> void:
	for pts: Array in [DAET_ROAD]:
		_stamp_polyline(pts, 3.4, BlockRegistry.ASPHALT)
	for pts: Array in BARANGAY_ROADS:
		_stamp_polyline(pts, 2.4, BlockRegistry.CONCRETE)
	_stamp_river()

func _stamp_polyline(pts: Array, radius: float, id: int) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := int(a.distance_to(b)) + 1
		for s in steps + 1:
			var p := a.lerp(b, float(s) / steps)
			_stamp_disc(int(p.x), int(p.y), radius, _road_cells, id)

func _stamp_disc(cx: int, cz: int, radius: float, cells: Dictionary, id: int) -> void:
	var r := int(ceil(radius))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if float(dx * dx + dz * dz) <= radius * radius:
				var x := cx + dx
				var z := cz + dz
				if x >= 0 and z >= 0 and x < SIZE and z < SIZE:
					cells[x * 16384 + z] = id

func _stamp_river() -> void:
	for i in RIVER.size() - 1:
		var a: Vector2 = RIVER[i]
		var b: Vector2 = RIVER[i + 1]
		var steps := int(a.distance_to(b)) + 1
		for s in steps + 1:
			var p := a.lerp(b, float(s) / steps)
			_stamp_disc(int(p.x), int(p.y), 2.2, _river_cells, BlockRegistry.WATER)

## Per-chunk terrain, called by ChunkManager when the chunk enters view.
func _generate_chunk(cx: int, cz: int) -> void:
	_off = Vector3i.ZERO
	var base_x := cx * 16
	var base_z := cz * 16
	for lz in 16:
		for lx in 16:
			var x := base_x + lx
			var z := base_z + lz
			if manager.data.get_block(Vector3i(x, 3, z)) != BlockRegistry.AIR:
				continue
			var key := x * 16384 + z
			if _river_cells.has(key):
				for y in 2:
					_put_abs(x, y, z, BlockRegistry.CONCRETE)
				_put_abs(x, 2, z, BlockRegistry.CONCRETE)
				_put_abs(x, 3, z, BlockRegistry.WATER)
				continue
			var h := _terrain_h(x, z)
			var top: int = _road_cells.get(key, BlockRegistry.FOLIAGE)
			if _road_cells.has(key):
				h = maxi(h, 3)
			if RICE_RECT.has_point(Vector2i(x, z)):
				top = BlockRegistry.SIDEWALK if (x % 12 < 1 or z % 12 < 1) \
					else BlockRegistry.RICE
				h = 3
			for y in h:
				_put_abs(x, y, z, BlockRegistry.CONCRETE)
			_put_abs(x, h, z, top)
			_scatter(x, z, h)

func _terrain_h(x: int, z: int) -> int:
	var h := 3
	var wx := x - CENTER.x
	var wz := z - CENTER.y
	if wx < 0 and wz < 0:
		h += maxi(0, int((-wx - 180) * 0.045) + int((-wz - 180) * 0.03))
	if wz > 300:
		h += int((wz - 300) * 0.03)
	if wx > 250 and wz < -200:
		h += int((wx - 250) * 0.03)
	h += int(1.4 * (sin(x * 0.05) * sin(z * 0.043) + 1.0))
	h = clampi(h, 3, 16)
	if TOWN_RECT.has_point(Vector2i(x, z)) or BRIDGE_VALLEY.has_point(Vector2i(x, z)) \
			or RICE_RECT.has_point(Vector2i(x, z)):
		h = 3
	for b: Dictionary in BARANGAYS:
		var c: Vector2i = b["c"]
		if absi(x - c.x) <= 18 and absi(z - c.y) <= 14:
			h = 3
			break
	return h

func _scatter(x: int, z: int, h: int) -> void:
	var r := _hash(x, z, 31)
	if r >= _scatter_density(x, z):
		return
	var base := h + 1
	if _hash(x, z, 41) < 0.65:
		_palm(x, z, base)
	else:
		_acacia(x, z, base)

func _scatter_density(x: int, z: int) -> float:
	if Rect2i(940, 420, 200, 190).has_point(Vector2i(x, z)):
		return 0.14
	if Rect2i(680, 370, 190, 190).has_point(Vector2i(x, z)):
		return 0.12
	if Rect2i(90, 300, 430, 420).has_point(Vector2i(x, z)):
		return 0.10
	if Vector2(x, z).distance_to(Vector2(CENTER)) < 220.0:
		return 0.02
	return 0.045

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
	for z in range(765, 772):
		for x in range(618, 633):
			_put_abs(x, 4, z, BlockRegistry.WOOD)
	for z in [765, 771]:
		for x in range(618, 633):
			_put_abs(x, 5, z, BlockRegistry.WOOD)
			if x % 2 == 0:
				_put_abs(x, 6, z, BlockRegistry.WOOD)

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

func _column(x: int, z: int, top: int, ground: int, sub: int) -> void:
	for y in range(0, top):
		_put(x, y, z, sub)
	_put(x, top, z, ground)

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

func _palm(x: int, z: int, base: int = 4) -> void:
	var h := 4 + int(_hash(x, z, 3) * 3.0)
	for y in range(base, base + h):
		_put_soft(x, y, z, BlockRegistry.WOOD)
	var top := base + h
	_put_soft(x, top, z, BlockRegistry.FOLIAGE)
	for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_put_soft(x + off.x, top, z + off.y, BlockRegistry.FOLIAGE)
		_put_soft(x + off.x * 2, top - 1, z + off.y * 2, BlockRegistry.FOLIAGE)

func _acacia(x: int, z: int, base: int = 4) -> void:
	for y in range(base, base + 5):
		_put_soft(x, y, z, BlockRegistry.WOOD)
		_put_soft(x + 1, y, z, BlockRegistry.WOOD)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if dx * dx + dz * dz <= 10:
				_put_soft(x + dx, base + 5, z + dz, BlockRegistry.FOLIAGE)
				if absi(dx) + absi(dz) < 3:
					_put_soft(x + dx, base + 6, z + dz, BlockRegistry.FOLIAGE)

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

func _welcome_arch() -> void:
	for z in [762, 773]:
		for x in range(751, 756):
			for y in range(4, 9):
				_put_abs(x, y, z, BlockRegistry.CONCRETE)
	for x in range(751, 756):
		_put_abs(x, 9, 763, BlockRegistry.SIGN_TEAL)
		_put_abs(x, 9, 772, BlockRegistry.SIGN_TEAL)
	for z in range(763, 773):
		_put_abs(752, 9, z, BlockRegistry.SIGN_TEAL)
		_put_abs(753, 9, z, BlockRegistry.SIGN_TEAL)
	_put_abs(752, 10, 768, BlockRegistry.SIGN_YELLOW)
	_put_abs(753, 10, 768, BlockRegistry.SIGN_YELLOW)

func _barangays() -> void:
	var walls := [BlockRegistry.PAINT_GREEN, BlockRegistry.BRICK_RED,
		BlockRegistry.PAINT_BLUE, BlockRegistry.CONCRETE]
	for b: Dictionary in BARANGAYS:
		var c: Vector2i = b["c"]
		for z in range(c.y - 12, c.y + 12):
			for x in range(c.x - 16, c.x + 16):
				_put_abs(x, 0, z, BlockRegistry.CONCRETE)
				_put_abs(x, 1, z, BlockRegistry.CONCRETE)
				_put_abs(x, 2, z, BlockRegistry.CONCRETE)
				_put_abs(x, 3, z, BlockRegistry.CONCRETE)
		var i := 0
		for dz in range(-9, 9, 6):
			for dx in range(-14, 14, 9):
				if absi(dx) < 4 and absi(dz) < 4:
					continue
				_house(c.x + dx, c.y + dz, walls[i % walls.size()])
				i += 1
		for g in range(3):
			_kubo(c.x - 12 + g * 5, c.y + 13)
		_shed(c.x + 8, c.y - 11)
		_signpost(c.x - 6, c.y - 11)

func _festival_kite() -> void:
	var props := PropBatches.new()
	props.name = "Kite"
	add_child(props)
	var kite_pos := Vector3(ORIGIN.x + 72, 16.5, ORIGIN.z + 84)
	var diamond: Array[Transform3D] = [Transform3D(Basis.IDENTITY, kite_pos)]
	props.add_boxes(Vector3(0.15, 2.4, 2.4), Color(0.98, 0.80, 0.22), diamond)
	var tail: Array[Transform3D] = []
	for i in 4:
		tail.append(Transform3D(Basis.IDENTITY, kite_pos
			+ Vector3(i * 0.15, -1.3 - i * 0.9, 0.6 + i * 0.3)))
	props.add_boxes(Vector3(0.12, 0.12, 0.12), Color(0.95, 0.42, 0.30), tail)
