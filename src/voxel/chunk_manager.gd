class_name ChunkManager
extends Node3D
## Owns voxel data and chunk nodes. All generation and meshing runs on the main
## thread inside a per-frame time budget: the 4.1.4 GDScript VM corrupts method
## lookups when scripts run on worker threads while the main thread executes
## GDScript, so background meshing is not safe on this engine. One MeshInstance3D
## per chunk, one shared ShaderMaterial for all chunks.

## Wall-clock budget per frame for generation + meshing work (milliseconds).
const FRAME_BUDGET_MS := 8.0
const VIEW_RADIUS := 12
const UNLOAD_RADIUS := VIEW_RADIUS + 2
## Stride per LOD band; distance bands are Chebyshev distance in chunks from
## the stream centre: <=4 full detail with collision, <=8 half detail with
## collision, else quarter detail (visual only).
const LOD_STRIDES := [1, 2, 4]
const LOD0_RADIUS := 4
const LOD1_RADIUS := 8

var data := VoxelData.new()
var stats_chunks := 0
var stats_vertices := 0

## Chunks nearest this world-space position mesh first, so the ground under
## the player is walkable before the rest of the map finishes.
var priority_center := Vector3i(-1, 0, -1)
## Set by the world builder: generates terrain data for a chunk on demand
## (called as generator(cx, cz)) before the chunk is meshed.
var chunk_generator := Callable()
## Upper bound on chunk coordinates (chunks per side of the world).
var gen_limit := 96

var _stream_center := Vector3i(-9999, 0, -9999)
var _generated: Dictionary = {}
var _meshed: Dictionary = {}
var _chunk_lod: Dictionary = {}

var _material: ShaderMaterial
var _mesher := ChunkMesher.new()
var _nodes: Dictionary = {}
var _bodies: Dictionary = {}
var _vert_counts: Dictionary = {}
var _dirty: Dictionary = {}

func _ready() -> void:
	add_to_group("chunk_manager")
	var shader: Shader = load("res://src/voxel/voxel_surface.gdshader")
	_material = ShaderMaterial.new()
	_material.shader = shader
	## Force-compile the mesher and shader before first use so the first real
	## chunk is not inflated by lazy script/resource compilation.
	_mesher.build_arrays({}, Vector3i.ZERO)

func mark_dirty(coord: Vector3i) -> void:
	_dirty[coord] = true

func set_wetness(value: float) -> void:
	if _material != null:
		_material.set_shader_parameter("wetness", clampf(value, 0.0, 1.0))

func remesh_all() -> void:
	for coord in data.chunk_coords():
		mark_dirty(coord)

func _process(_delta: float) -> void:
	var deadline := Time.get_ticks_usec() + int(FRAME_BUDGET_MS * 1000.0)
	while not _dirty.is_empty() and Time.get_ticks_usec() < deadline:
		var coord := _nearest_dirty()
		_dirty.erase(coord)
		if chunk_generator.is_valid() and not _generated.has(coord):
			chunk_generator.call(coord.x, coord.z)
			_generated[coord] = true
		var snapshot := data.snapshot()
		var lod := _desired_lod(coord)
		_apply(coord, _mesher.build_arrays(snapshot, coord, LOD_STRIDES[lod]), lod)

## Points streaming at this chunk coordinate. Only chunks within VIEW_RADIUS
## generate terrain data and get meshes; meshes beyond UNLOAD_RADIUS are freed
## (their voxel data is kept).
func stream_around(center_chunk: Vector3i) -> void:
	var c := Vector3i(center_chunk.x, 0, center_chunk.z)
	if c == _stream_center:
		return
	_stream_center = c
	priority_center = c
	for dz in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
		for dx in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
			var coord := Vector3i(c.x + dx, 0, c.z + dz)
			if coord.x < 0 or coord.z < 0 or coord.x >= gen_limit or coord.z >= gen_limit:
				continue
			if not _meshed.has(coord):
				mark_dirty(coord)
	for coord in _meshed.keys():
		if _chunk_lod.get(coord, 0) != _desired_lod(coord):
			mark_dirty(coord)
	_unload_far(c)

func _desired_lod(coord: Vector3i) -> int:
	if _stream_center.x < -9000:
		return 0
	var dist := maxi(absi(coord.x - _stream_center.x), absi(coord.z - _stream_center.z))
	if dist <= LOD0_RADIUS:
		return 0
	if dist <= LOD1_RADIUS:
		return 1
	return 2

func _unload_far(center: Vector3i) -> void:
	for coord in _nodes.keys():
		if maxi(absi(coord.x - center.x), absi(coord.z - center.z)) > UNLOAD_RADIUS:
			(_nodes[coord] as Node).queue_free()
			_nodes.erase(coord)
			_vert_counts.erase(coord)
			_meshed.erase(coord)
			_chunk_lod.erase(coord)
			if _bodies.has(coord):
				(_bodies[coord] as Node).queue_free()
				_bodies.erase(coord)
	for coord in _dirty.keys():
		if maxi(absi(coord.x - center.x), absi(coord.z - center.z)) > UNLOAD_RADIUS:
			_dirty.erase(coord)

func _nearest_dirty() -> Vector3i:
	var best: Vector3i = _dirty.keys()[0]
	if priority_center.x >= 0:
		var best_d := 1 << 30
		for coord in _dirty.keys():
			var d := absi(coord.x - priority_center.x) + absi(coord.z - priority_center.z)
			if d < best_d:
				best_d = d
				best = coord
	return best

## True once the chunk containing this world position holds a full-detail
## (LOD 0) mesh with collision, i.e. the ground here is solid and walkable.
## Coarser LOD meshes carry no collision, so a player must never be physics-
## active over one — the player controller freezes on this check.
func is_ready_at(world_pos: Vector3) -> bool:
	var coord := Vector3i(
		int(floor(world_pos.x / VoxelData.SX)), 0,
		int(floor(world_pos.z / VoxelData.SZ)))
	return _nodes.has(coord) and _bodies.has(coord) \
		and int(_chunk_lod.get(coord, -1)) == 0

## True when the two player-height blocks at this world position are air in a
## meshed chunk, i.e. a CharacterBody3D can stand here without being embedded
## in terrain or a building.
func is_position_clear(world_pos: Vector3) -> bool:
	var cx := int(floor(world_pos.x / VoxelData.SX))
	var cz := int(floor(world_pos.z / VoxelData.SZ))
	var coord := Vector3i(cx, 0, cz)
	if not _nodes.has(coord):
		return false
	var base := Vector3i(cx * VoxelData.SX, 0, cz * VoxelData.SZ)
	var feet := Vector3i(base.x + int(floor(world_pos.x)) % VoxelData.SX,
		int(floor(world_pos.y)), base.z + int(floor(world_pos.z)) % VoxelData.SZ)
	return data.get_block(feet) == BlockRegistry.AIR \
		and data.get_block(feet + Vector3i(0, 1, 0)) == BlockRegistry.AIR

func _apply(coord: Vector3i, result: Dictionary, lod: int = 0) -> void:
	if _stream_center.x > -9000 and maxi(absi(coord.x - _stream_center.x),
			absi(coord.z - _stream_center.z)) > UNLOAD_RADIUS:
		return
	_meshed[coord] = true
	_chunk_lod[coord] = lod
	var node: MeshInstance3D = _nodes.get(coord)
	if node == null:
		node = MeshInstance3D.new()
		node.material_override = _material
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.position = Vector3(coord.x * VoxelData.SX, 0, coord.z * VoxelData.SZ)
		add_child(node)
		_nodes[coord] = node
	if result.is_empty():
		node.mesh = null
		_vert_counts[coord] = 0
		_set_collision(coord, PackedVector3Array())
	else:
		var arrays: Array = result["arrays"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		node.mesh = mesh
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		_vert_counts[coord] = verts.size()
		## LOD 0 and 1 rebuild collision from the mesh; coarser LOD 2 keeps
		## whatever collision the chunk last had: downgrading must never open a
		## hole under a nearby player, and upgrading rebuilds it here.
		if lod <= 1:
			_set_collision(coord, result.get("col", PackedVector3Array()))
		elif not _bodies.has(coord):
			_set_collision(coord, PackedVector3Array())
	stats_chunks = _nodes.size()
	var total := 0
	for count in _vert_counts.values():
		total += int(count)
	stats_vertices = total
	if _chunk_lod.get(coord, lod) != _desired_lod(coord):
		mark_dirty(coord)

func _set_collision(coord: Vector3i, faces: PackedVector3Array) -> void:
	var body: StaticBody3D = _bodies.get(coord)
	if body == null:
		body = StaticBody3D.new()
		body.position = Vector3(coord.x * VoxelData.SX, 0, coord.z * VoxelData.SZ)
		add_child(body)
		_bodies[coord] = body
	for child in body.get_children():
		child.queue_free()
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
