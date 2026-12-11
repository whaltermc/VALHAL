class_name ChunkManager
extends Node3D
## Owns voxel data and chunk nodes. Remeshes run on WorkerThreadPool: each task
## reads an isolated VoxelData snapshot and returns raw arrays; the main thread
## polls results and builds the ArrayMesh. One MeshInstance3D per chunk, one
## shared ShaderMaterial for all chunks.

const MAX_INFLIGHT := 3

var data := VoxelData.new()
var stats_chunks := 0
var stats_vertices := 0

var _material: ShaderMaterial
var _nodes: Dictionary = {}
var _vert_counts: Dictionary = {}
var _dirty: Dictionary = {}
var _jobs: Dictionary = {}
var _results: Array = []
var _mutex := Mutex.new()

func _ready() -> void:
	var shader: Shader = load("res://src/voxel/voxel_surface.gdshader")
	_material = ShaderMaterial.new()
	_material.shader = shader

func mark_dirty(coord: Vector3i) -> void:
	_dirty[coord] = true

func remesh_all() -> void:
	for coord in data.chunk_coords():
		mark_dirty(coord)

func _process(_delta: float) -> void:
	_dispatch()
	_collect()

func _dispatch() -> void:
	while _jobs.size() < MAX_INFLIGHT and not _dirty.is_empty():
		var coord: Vector3i = _dirty.keys()[0]
		_dirty.erase(coord)
		var snapshot := data.snapshot()
		var task_id := WorkerThreadPool.add_task(
			_mesh_task.bind(coord, snapshot), false, "voxel greedy mesh")
		_jobs[coord] = task_id

func _mesh_task(coord: Vector3i, snapshot: Dictionary) -> void:
	var arrays := ChunkMesher.build_arrays(snapshot, coord)
	_mutex.lock()
	_results.append({"coord": coord, "arrays": arrays})
	_mutex.unlock()

func _collect() -> void:
	if _results.is_empty():
		return
	_mutex.lock()
	var ready_items: Array = _results.duplicate()
	_results.clear()
	_mutex.unlock()
	for item in ready_items:
		var coord: Vector3i = item.coord
		var task_id: int = _jobs.get(coord, -1)
		if task_id != -1:
			WorkerThreadPool.wait_for_task_completion(task_id)
			_jobs.erase(coord)
		_apply(coord, item.arrays)

func _apply(coord: Vector3i, arrays: Array) -> void:
	var node: MeshInstance3D = _nodes.get(coord)
	if node == null:
		node = MeshInstance3D.new()
		node.material_override = _material
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.position = Vector3(coord.x * VoxelData.SX, 0, coord.z * VoxelData.SZ)
		add_child(node)
		_nodes[coord] = node
	if arrays.is_empty():
		node.mesh = null
		_vert_counts[coord] = 0
	else:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		node.mesh = mesh
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		_vert_counts[coord] = verts.size()
	stats_chunks = _nodes.size()
	var total := 0
	for count in _vert_counts.values():
		total += int(count)
	stats_vertices = total
