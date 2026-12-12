class_name ChunkMesher
extends RefCounted
## Greedy meshing for one chunk against a VoxelData snapshot (safe to call from
## worker threads: reads the snapshot only, returns mesh arrays + collision).
##
## Classic 0fps greedy algorithm extended with baked vertex AO: a mask cell
## stores block id, face direction and the 4 corner AO levels, and quads only
## merge when all of those match, so AO stays correct on merged faces.
## `stride` builds LOD geometry: cells of stride^3 blocks (occupancy probed at
## corners and centre, no AO), roughly stride^3 fewer cells to mesh. Collision
## faces are only produced at stride 1 — distant LOD chunks are not walkable.
## Returns {"arrays": mesh arrays, "col": collision faces} — collision skips
## WATER blocks so rivers and pools are wadeable.

const AXIS := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]

# Per direction pair (+x, -x, +y, -y, +z, -z): subtle face shading on top of lighting.
const SHADE := [0.80, 0.80, 1.0, 0.55, 0.92, 0.92]

# AO level 0 (fully occluded corner) .. 3 (open corner).
const AO_LEVELS := [0.42, 0.62, 0.82, 1.0]

static func build_arrays(snapshot: Dictionary, coord: Vector3i, stride: int = 1) -> Dictionary:
	var origin := Vector3i(coord.x * VoxelData.SX, 0, coord.z * VoxelData.SZ)
	var dims := [
		int(ceil(VoxelData.SX / float(stride))),
		int(ceil(VoxelData.SY / float(stride))),
		int(ceil(VoxelData.SZ / float(stride))),
	]

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var col_faces := PackedVector3Array()

	for d in 3:
		var u := (d + 1) % 3
		var v := (d + 2) % 3
		var q := [0, 0, 0]
		q[d] = 1
		var x := [0, 0, 0]
		var mask: Array = []
		mask.resize(dims[u] * dims[v])

		for s in range(-1, dims[d]):
			x[d] = s
			var n := 0
			for j in dims[v]:
				for i in dims[u]:
					x[u] = i
					x[v] = j
					var ca := _cell_at(snapshot, origin, x, stride)
					var cb := _cell_at(snapshot, origin,
						[x[0] + q[0], x[1] + q[1], x[2] + q[2]], stride)
					var face_dir := 0
					var id := 0
					if ca != BlockRegistry.AIR and cb == BlockRegistry.AIR:
						face_dir = 1
						id = ca
					elif cb != BlockRegistry.AIR and ca == BlockRegistry.AIR:
						face_dir = -1
						id = cb
					else:
						mask[n] = null
						n += 1
						continue
					var ao: Array
					if stride == 1:
						ao = _face_ao(snapshot, origin, s, i, j, d, u, v, face_dir)
					else:
						ao = [3, 3, 3, 3]
					mask[n] = [id, face_dir, ao[0], ao[1], ao[2], ao[3]]
					n += 1

			n = 0
			for j in dims[v]:
				var i := 0
				while i < dims[u]:
					var m: Variant = mask[n]
					if m != null:
						var w := 1
						while i + w < dims[u] and _mask_eq(mask[n + w], m):
							w += 1
						var h := 1
						var stop := false
						while j + h < dims[v] and not stop:
							for k in w:
								if not _mask_eq(mask[n + h * dims[u] + k], m):
									stop = true
									break
							if not stop:
								h += 1
						var v_before := verts.size()
						var i_before := indices.size()
						_emit(verts, normals, colors, indices, s, i, j, w, h, d, u, v, m, stride)
						if stride <= 2 and int(m[0]) != BlockRegistry.WATER:
							for k in range(i_before, indices.size()):
								col_faces.append(verts[indices[k]])
						for hh in h:
							for ww in w:
								mask[n + hh * dims[u] + ww] = null
						i += w
						n += w
					else:
						i += 1
						n += 1

	if verts.is_empty():
		return {}

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return {"arrays": arrays, "col": col_faces}

static func _mask_eq(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == b
	return a[0] == b[0] and a[1] == b[1] and a[2] == b[2] \
		and a[3] == b[3] and a[4] == b[4] and a[5] == b[5]

static func _block_at(snapshot: Dictionary, p: Vector3i) -> int:
	if p.y < 0:
		return 1
	if p.y >= VoxelData.SY:
		return BlockRegistry.AIR
	var arr: Variant = snapshot.get(Vector3i(p.x >> 4, 0, p.z >> 4))
	if arr == null:
		return BlockRegistry.AIR
	return (arr as PackedByteArray)[(p.y << 8) | ((p.z & 15) << 4) | (p.x & 15)]

# Occupancy of one strided cell: any solid block among probes at the corners
# and centre. Cheap, and catches walls and roofs at all three LOD strides.
static func _cell_at(snapshot: Dictionary, origin: Vector3i, cell: Array,
		stride: int) -> int:
	if stride == 1:
		return _block_at(snapshot, Vector3i(
			origin.x + cell[0], origin.y + cell[1], origin.z + cell[2]))
	var id := BlockRegistry.AIR
	var lo := [0, 0, 0]
	var hi := [stride - 1, stride - 1, stride - 1]
	var mid := [stride >> 1, stride >> 1, stride >> 1]
	for off in [lo, mid, hi]:
		if id != BlockRegistry.AIR:
			return id
		for corner in 8:
			var p := [origin.x + cell[0], origin.y + cell[1], origin.z + cell[2]]
			p[0] += off[0] if (corner & 1) != 0 else 0
			p[1] += off[1] if (corner & 2) != 0 else 0
			p[2] += off[2] if (corner & 4) != 0 else 0
			id = _block_at(snapshot, Vector3i(p[0], p[1], p[2]))
			if id != BlockRegistry.AIR:
				break
	return id

# Corner order per face: (u0,v0), (u1,v0), (u1,v1), (u0,v1).
static func _face_ao(snapshot: Dictionary, origin: Vector3i, s: int, i: int, j: int,
		d: int, u: int, v: int, face_dir: int) -> Array:
	var layer := s + (1 if face_dir > 0 else 0)
	var o := [origin.x, origin.y, origin.z]
	var ao: Array = []
	ao.resize(4)
	for corner in 4:
		var a := 1 if (corner == 1 or corner == 2) else 0
		var b := corner >> 1
		var du := -1 if a == 0 else 1
		var dv := -1 if b == 0 else 1
		var s1 := _solid_uv(snapshot, o, layer, i + du, j, d, u, v)
		var s2 := _solid_uv(snapshot, o, layer, i, j + dv, d, u, v)
		var cc := _solid_uv(snapshot, o, layer, i + du, j + dv, d, u, v)
		ao[corner] = 0 if (s1 and s2) else 3 - (int(s1) + int(s2) + int(cc))
	return ao

static func _solid_uv(snapshot: Dictionary, o: Array, layer: int, ui: int, vi: int,
		d: int, u: int, v: int) -> bool:
	var p := [0, 0, 0]
	p[d] = o[d] + layer
	p[u] = o[u] + ui
	p[v] = o[v] + vi
	return _block_at(snapshot, Vector3i(p[0], p[1], p[2])) != BlockRegistry.AIR

static func _emit(verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array,
		s: int, i: int, j: int, w: int, h: int, d: int, u: int, v: int, m: Array,
		stride: int = 1) -> void:
	var id := int(m[0])
	var face_dir := int(m[1])
	var ao := [m[2], m[3], m[4], m[5]]
	var base := verts.size()

	var p0a := [0.0, 0.0, 0.0]
	p0a[d] = float((s + 1) * stride)
	p0a[u] = float(i * stride)
	p0a[v] = float(j * stride)
	var p0 := Vector3(p0a[0], p0a[1], p0a[2])

	var eu := [0.0, 0.0, 0.0]
	eu[u] = float(w * stride)
	var ev := [0.0, 0.0, 0.0]
	ev[v] = float(h * stride)
	var pu := Vector3(eu[0], eu[1], eu[2])
	var pv := Vector3(ev[0], ev[1], ev[2])
	var puv := p0 + pu + pv

	var nrm: Vector3 = AXIS[d] * float(face_dir)
	var shade: float = SHADE[d * 2 + (0 if face_dir > 0 else 1)]
	var col := BlockRegistry.color_of(id)

	var pts: Array
	var aos: Array
	if face_dir > 0:
		pts = [p0, p0 + pu, puv, p0 + pv]
		aos = [ao[0], ao[1], ao[2], ao[3]]
	else:
		pts = [p0, p0 + pv, puv, p0 + pu]
		aos = [ao[0], ao[3], ao[2], ao[1]]

	for k in 4:
		verts.append(pts[k])
		normals.append(nrm)
		var l: float = AO_LEVELS[aos[k]]
		colors.append(Color(col.r * shade * l, col.g * shade * l, col.b * shade * l, col.a))

	if int(ao[0]) + int(ao[2]) >= int(ao[1]) + int(ao[3]):
		indices.append(base)
		indices.append(base + 1)
		indices.append(base + 2)
		indices.append(base)
		indices.append(base + 2)
		indices.append(base + 3)
	else:
		indices.append(base + 1)
		indices.append(base + 2)
		indices.append(base + 3)
		indices.append(base + 1)
		indices.append(base + 3)
		indices.append(base)
