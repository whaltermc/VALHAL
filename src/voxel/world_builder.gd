class_name WorldBuilder
extends Node3D
## Procedurally lays out one city street block of Ilaya into the ChunkManager's
## voxel data: road with markings and zebra crossing, raised sidewalks, a row of
## shops and apartment buildings with emissive windows and signage, a sari-sari
## store with an awning, power lines, and MultiMesh street props.

var manager: ChunkManager
var rng := RandomNumberGenerator.new()

func _init(mgr: ChunkManager) -> void:
	manager = mgr
	rng.seed = 20260214

func build() -> void:
	_ground()
	_north_buildings()
	_south_buildings()
	_waiting_shed()
	_power_lines()
	_props()
	manager.remesh_all()

func _put(x: int, y: int, z: int, id: int) -> void:
	manager.data.set_block(Vector3i(x, y, z), id)

func _fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				_put(x, y, z, id)

func _ground() -> void:
	_fill(0, 1, 0, 95, 1, 95, BlockRegistry.CONCRETE)
	for z in range(44, 52):
		for x in range(0, 96):
			_put(x, 2, z, BlockRegistry.ASPHALT)
	for x in range(0, 96):
		if x % 4 < 2:
			_put(x, 2, 47, BlockRegistry.TARMAC_LINE)
			_put(x, 2, 48, BlockRegistry.TARMAC_LINE)
	for z in range(44, 52):
		for x in range(20, 28):
			if x % 4 < 2:
				_put(x, 2, z, BlockRegistry.TARMAC_LINE)
	for x in range(0, 96):
		for z in range(40, 44):
			_put(x, 2, z, BlockRegistry.CONCRETE)
			_put(x, 3, z, BlockRegistry.SIDEWALK)
		for z in range(52, 56):
			_put(x, 2, z, BlockRegistry.CONCRETE)
			_put(x, 3, z, BlockRegistry.SIDEWALK)

func _building(x0: int, x1: int, z_front: int, depth: int, dir: int,
		floors: int, wall: int, sign: int) -> void:
	var z_back := z_front + dir * (depth - 1)
	var z0 := mini(z_front, z_back)
	var z1 := maxi(z_front, z_back)
	_fill(x0, 2, z0, x1, 3, z1, BlockRegistry.CONCRETE)
	var y_top := 4 + floors * 3
	for y in range(4, y_top):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				_put(x, y, z, wall)
	var door0 := (x0 + x1) / 2
	for y in range(4, 6):
		for x in range(x0, x1 + 1):
			if x == door0 or x == door0 + 1:
				_put(x, y, z_front, BlockRegistry.WINDOW_DARK)
			else:
				_put(x, y, z_front, BlockRegistry.STOREFRONT)
	for x in range(x0, x1 + 1):
		_put(x, 6, z_front, sign)
	var f := 8
	while f < y_top - 1:
		for y in range(f, mini(f + 2, y_top)):
			for x in range(x0 + 1, x1):
				if (x - x0) % 3 != 0:
					var id := BlockRegistry.WINDOW if rng.randf() < 0.42 else BlockRegistry.WINDOW_DARK
					_put(x, y, z_front, id)
		f += 3
	_fill(x0, y_top, z0, x1, y_top, z1, BlockRegistry.CONCRETE)
	for x in range(x0, x1 + 1):
		_put(x, y_top + 1, z0, BlockRegistry.CONCRETE)
		_put(x, y_top + 1, z1, BlockRegistry.CONCRETE)
	for z in range(z0, z1 + 1):
		_put(x0, y_top + 1, z, BlockRegistry.CONCRETE)
		_put(x1, y_top + 1, z, BlockRegistry.CONCRETE)
	var tx := rng.randi_range(x0 + 1, maxi(x0 + 1, x1 - 3))
	var tz := rng.randi_range(z0 + 1, maxi(z0 + 1, z1 - 3))
	for y in range(y_top + 1, y_top + 3):
		for z in range(tz, tz + 2):
			for x in range(tx, tx + 2):
				_put(x, y, z, BlockRegistry.WATER_TANK)

func _north_buildings() -> void:
	_building(2, 17, 39, 10, -1, 2, BlockRegistry.CONCRETE, BlockRegistry.SIGN_TEAL)
	_building(19, 34, 39, 10, -1, 3, BlockRegistry.BRICK_RED, BlockRegistry.SIGN_RED)
	_building(36, 53, 39, 10, -1, 3, BlockRegistry.PAINT_BLUE, BlockRegistry.SIGN_YELLOW)
	_building(55, 70, 39, 10, -1, 4, BlockRegistry.PAINT_GREEN, BlockRegistry.SIGN_TEAL)
	_building(72, 93, 39, 10, -1, 2, BlockRegistry.CONCRETE, BlockRegistry.SIGN_RED)

func _south_buildings() -> void:
	_sari_sari(6, 13, 56, 1)
	_building(18, 33, 56, 8, 1, 2, BlockRegistry.BRICK_RED, BlockRegistry.SIGN_YELLOW)
	_building(36, 51, 56, 8, 1, 3, BlockRegistry.PAINT_GREEN, BlockRegistry.SIGN_TEAL)
	_building(54, 69, 56, 8, 1, 2, BlockRegistry.CONCRETE, BlockRegistry.SIGN_RED)
	_building(72, 91, 56, 8, 1, 4, BlockRegistry.PAINT_BLUE, BlockRegistry.SIGN_YELLOW)

func _sari_sari(x0: int, x1: int, z_front: int, dir: int) -> void:
	var z_back := z_front + dir * 4
	_fill(x0, 2, z_front, x1, 3, z_back, BlockRegistry.CONCRETE)
	for y in range(4, 7):
		for z in range(z_front, z_back + 1):
			for x in range(x0, x1 + 1):
				_put(x, y, z, BlockRegistry.PAINT_GREEN)
	for y in range(4, 6):
		for x in range(x0 + 1, x1):
			_put(x, y, z_front, BlockRegistry.WINDOW)
	for x in range(x0, x1 + 1):
		_put(x, 7, z_front, BlockRegistry.SIGN_YELLOW)
		_put(x, 7, z_front - dir, BlockRegistry.ROOF)
	for z in range(z_front, z_back + 1):
		for x in range(x0, x1 + 1):
			_put(x, 8, z, BlockRegistry.ROOF)

func _waiting_shed() -> void:
	for x in [74, 86]:
		for z in [52, 55]:
			_fill(x, 4, z, x, 6, z, BlockRegistry.WOOD)
	_fill(73, 7, 51, 87, 7, 55, BlockRegistry.ROOF)
	_fill(77, 4, 54, 84, 4, 54, BlockRegistry.WOOD)

func _power_lines() -> void:
	for px in [8, 28, 48, 68, 88]:
		for y in range(3, 15):
			_put(px, y, 42, BlockRegistry.WOOD)
		_put(px - 1, 14, 42, BlockRegistry.WOOD)
		_put(px + 1, 14, 42, BlockRegistry.WOOD)
	for x in range(0, 96):
		_put(x, 14, 42, BlockRegistry.WIRE)
		_put(x, 13, 42, BlockRegistry.WIRE)

func _props() -> void:
	var props := PropBatches.new()
	props.name = "Props"
	add_child(props)

	var pots: Array[Transform3D] = []
	for x in range(6, 90, 12):
		pots.append(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 4.0, 41.5)))
		pots.append(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 4.0, 54.5)))
	props.add_boxes(Vector3(0.9, 0.7, 0.9), Color(0.70, 0.42, 0.30), pots)

	var plants: Array[Transform3D] = []
	for pot in pots:
		plants.append(pot.translated(Vector3(0.0, 1.05, 0.0)))
	props.add_boxes(Vector3(1.1, 1.4, 1.1), Color(0.28, 0.52, 0.28), plants)

	var barrels: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(15.5, 4.65, 54.0)),
		Transform3D(Basis.IDENTITY, Vector3(16.6, 4.65, 54.4)),
		Transform3D(Basis.IDENTITY, Vector3(15.9, 5.95, 54.2)),
	]
	props.add_boxes(Vector3(0.9, 1.3, 0.9), Color(0.30, 0.42, 0.62), barrels)

	var crates: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(34.5, 4.45, 54.2)),
		Transform3D(Basis.IDENTITY, Vector3(35.5, 4.45, 54.6)),
		Transform3D(Basis.IDENTITY, Vector3(35.0, 5.4, 54.4)),
		Transform3D(Basis.IDENTITY, Vector3(60.5, 4.45, 53.9)),
	]
	props.add_boxes(Vector3(0.9, 0.9, 0.9), Color(0.75, 0.42, 0.16), crates)

	var bollards: Array[Transform3D] = []
	for x in range(4, 92, 8):
		bollards.append(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 3.45, 43.6)))
		bollards.append(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 3.45, 52.4)))
	props.add_boxes(Vector3(0.4, 0.9, 0.4), Color(0.95, 0.80, 0.20), bollards)
