class_name ChunkManager
extends Node3D
## Owns voxel data and chunk nodes. Remeshes run on WorkerThreadPool: each task
## reads an isolated VoxelData snapshot and returns raw arrays; the main thread
## polls results and builds the ArrayMesh. One MeshInstance3D per chunk, one
## shared ShaderMaterial for all chunks.

const MAX_INFLIGHT := 4

## Per-task result holder. The worker writes `result` and touches nothing else;
## the main thread reads it only after the task reports completed, so no shared
## mutex or cross-thread member access is needed.
class MeshJob:
	var coord: Vector3i
	var result: Dictionary = {}

var data := VoxelData.new()
var stats_chunks := 0
var stats_vertices := 0

## Chunks nearest this world-space position mesh first, so the ground under
## the player is walkable before the rest of the map finishes.
var priority_center := Vector3i(-1, 0, -1)

var _material: ShaderMaterial
var _nodes: Dictionary = {}
var _bodies: Dictionary = {}
var _vert_counts: Dictionary = {}
var _dirty: Dictionary = {}
var _jobs: Dictionary = {}

func _ready() -> void:
	add_to_group("chunk_manager")
	var shader: Shader = load("res://src/voxel/voxel_surface.gdshader")
	_material = ShaderMaterial.new()
	_material.shader = shader

func mark_dirty(coord: Vector3i) -> void:
	_dirty[coord] = true

func set_wetness(value: float) -> void:
	if _material != null:
		_material.set_shader_parameter("wetness", clampf(value, 0.0, 1.0))

func remesh_all() -> void:
	for coord in data.chunk_coords():
		mark_dirty(coord)

func _process(_delta: float) -> void:
	_dispatch()
	_collect()

func _dispatch() -> void:
	while _jobs.size() < MAX_INFLIGHT and not _dirty.is_empty():
		var coord := _nearest_dirty()
		_dirty.erase(coord)
		var snapshot := data.snapshot()
		var job := MeshJob.new()
		job.coord = coord
		var task_id := WorkerThreadPool.add_task(
			_mesh_task.bind(job, snapshot), false, "voxel greedy mesh")
		_jobs[coord] = {"id": task_id, "job": job}

func _nearest_dirty() -> Vector3i:
	var best: Vector3i = _dirty.keys()[0]
	if priority_center.x >= 0:
		var best_d := 1 << 30
		for coord: Vector3i in _dirty.keys():
			var d := absi(coord.x - priority_center.x) + absi(coord.z - priority_center.z)
			if d < best_d:
				best_d = d
				best = coord
	return best

## True once the chunk containing this world position has been meshed and has
## its collision body, i.e. the ground here is solid and walkable.
func is_ready_at(world_pos: Vector3) -> bool:
	var coord := Vector3i(
		int(floor(world_pos.x / VoxelData.SX)), 0,
		int(floor(world_pos.z / VoxelData.SZ)))
	return _nodes.has(coord) and _bodies.has(coord)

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

func _mesh_task(job: MeshJob, snapshot: Dictionary) -> void:
	job.result = ChunkMesher.build_arrays(snapshot, job.coord)

func _collect() -> void:
	for coord in _jobs.keys():
		var entry: Dictionary = _jobs[coord]
		if WorkerThreadPool.is_task_completed(entry.id):
			WorkerThreadPool.wait_for_task_completion(entry.id)
			_jobs.erase(coord)
			_apply(coord, entry.job.result)

func _apply(coord: Vector3i, result: Dictionary) -> void:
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
		var faces: PackedVector3Array = result.get("col", _trimesh_faces(arrays))
		_set_collision(coord, faces)
	stats_chunks = _nodes.size()
	var total := 0
	for count in _vert_counts.values():
		total += int(count)
	stats_vertices = total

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

static func _trimesh_faces(arrays: Array) -> PackedVector3Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	faces.resize(idx.size())
	for i in idx.size():
		faces[i] = verts[idx[i]]
	return faces
