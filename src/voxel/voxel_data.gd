class_name VoxelData
extends RefCounted
## Chunked voxel storage. One PackedByteArray (16 x 64 x 16) per column chunk,
## indexed [y * 256 + (z & 15) * 16 + (x & 15)]. Packed arrays are copy-on-write,
## so snapshot() hands mesher threads an isolated view: later set_block() calls
## reassign the live dictionary entry and never mutate a snapshot.

const SX := 16
const SY := 64
const SZ := 16

var _chunks: Dictionary = {}

func chunk_coords() -> Array:
	return _chunks.keys()

func snapshot() -> Dictionary:
	return _chunks.duplicate()

func get_block(p: Vector3i) -> int:
	if p.y < 0 or p.y >= SY:
		return BlockRegistry.AIR
	var arr: Variant = _chunks.get(_key(p))
	if arr == null:
		return BlockRegistry.AIR
	return (arr as PackedByteArray)[_index(p)]

func set_block(p: Vector3i, id: int) -> void:
	if p.y < 0 or p.y >= SY:
		return
	var key := _key(p)
	var arr: PackedByteArray
	if _chunks.has(key):
		arr = _chunks[key]
	else:
		arr = PackedByteArray()
		arr.resize(SX * SY * SZ)
	arr[_index(p)] = id
	_chunks[key] = arr

func _key(p: Vector3i) -> Vector3i:
	return Vector3i(p.x >> 4, 0, p.z >> 4)

func _index(p: Vector3i) -> int:
	return (p.y << 8) | ((p.z & 15) << 4) | (p.x & 15)
