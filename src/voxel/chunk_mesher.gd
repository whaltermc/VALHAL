class_name ChunkMesher
extends RefCounted
## Greedy meshing for one chunk. Runs on the main thread only (the 4.1.4
## GDScript VM corrupts cross-thread method lookups), so it reads the live
## 3x3 chunk neighborhood directly: no per-call dictionary lookups or
## Vector3 allocations in the hot loops.
##
## Classic 0fps greedy algorithm with baked vertex AO: a mask cell stores block
## id, face direction and 4 corner AO levels; quads merge only when all match.
## LOD strides:
##   1 — full detail, inlined per-axis sweeps, AO baked, collision faces.
##   2 — half-resolution grid precomputed from 2x2x2 block probes, no AO,
##       collision faces (LOD 1 band).
##   4 — coarse probed occupancy, visual only.
## Collision skips WATER so rivers and pools stay wadeable.
## Returns {"arrays": mesh arrays, "col": collision faces}.

const AXIS := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]

# Per direction pair (+x, -x, +y, -y, +z, -z): subtle face shading on top of lighting.
const SHADE := [0.80, 0.80, 1.0, 0.55, 0.92, 0.92]

# AO level 0 (fully occluded corner) .. 3 (open corner).
const AO_LEVELS := [0.42, 0.62, 0.82, 1.0]

var _nb: Array = []
var _zero_slab := PackedByteArray()
var _empty := PackedByteArray()

func _init() -> void:
	_zero_slab.resize(VoxelData.SX * VoxelData.SZ)
	_empty.resize(VoxelData.SX * VoxelData.SY * VoxelData.SZ)

func build_arrays(snapshot: Dictionary, coord: Vector3i, stride: int = 1) -> Dictionary:
	_nb.resize(9)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			_nb[(dz + 1) * 3 + (dx + 1)] = snapshot.get(
				Vector3i(coord.x + dx, 0, coord.z + dz))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var col_faces := PackedVector3Array()
	if stride >= 4:
		_build_probed(stride, verts, normals, colors, indices)
	elif stride == 2:
		_build_half(verts, normals, colors, indices, col_faces)
	else:
		_build_full(verts, normals, colors, indices, col_faces)
	if verts.is_empty():
		return {}
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return {"arrays": arrays, "col": col_faces}

## Fast block read in chunk-local block coords: x, z in -16..31, y in -1..64.
## Missing neighbor chunks read as air; below the world is solid ground.
func _b(x: int, y: int, z: int) -> int:
	if y < 0:
		return 1
	if y >= VoxelData.SY:
		return BlockRegistry.AIR
	var arr: Variant = _nb[((z >> 4) + 1) * 3 + ((x >> 4) + 1)]
	if arr == null:
		return BlockRegistry.AIR
	return (arr as PackedByteArray)[(y << 8) | ((z & 15) << 4) | (x & 15)]

## Highest solid block y across the chunk and its four side neighbours, so the
## sweeps skip the empty sky. Memcmp against a zero slab makes each layer test
## near-free.
func _max_solid_y(arr: Variant) -> int:
	if arr == null:
		return -1
	var a := arr as PackedByteArray
	for y in range(VoxelData.SY - 1, -1, -1):
		if a.slice(y << 8, (y + 1) << 8) != _zero_slab:
			return y
	return -1

## Stride 1: inlined per-axis mask sweeps over the live chunk arrays.
func _build_full(verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array,
		col_faces: PackedVector3Array) -> void:
	var own: PackedByteArray = _nb[4] if _nb[4] != null else _empty
	var x0: PackedByteArray = _nb[3] if _nb[3] != null else _empty
	var x1: PackedByteArray = _nb[5] if _nb[5] != null else _empty
	var z0: PackedByteArray = _nb[1] if _nb[1] != null else _empty
	var z1: PackedByteArray = _nb[7] if _nb[7] != null else _empty
	var top := _max_solid_y(own)
	for a in [x0, x1, z0, z1]:
		top = maxi(top, _max_solid_y(a))
	var yloop := mini(VoxelData.SY, top + 2)
	var mask: Array = []
	var air := BlockRegistry.AIR

	# X axis sweep (d=0, u=1 y, v=2 z): faces between x=s and x=s+1.
	var du := yloop
	var dv := VoxelData.SZ
	mask.resize(du * dv)
	for s in range(-1, VoxelData.SX):
		var arr_a: PackedByteArray = own if s >= 0 else x0
		var xb := s + 1
		var arr_b: PackedByteArray = own if xb < VoxelData.SX else x1
		var ia := s & 15
		var ib := xb & 15
		var n := 0
		for j in dv:
			var zb := (j & 15) << 4
			for i in du:
				var ca: int = arr_a[(i << 8) | zb | ia]
				var cb: int = arr_b[(i << 8) | zb | ib]
				if ca != air and cb == air:
					var ao := _face_ao(s, i, j, 0, 1)
					mask[n] = [ca, 1, ao[0], ao[1], ao[2], ao[3]]
				elif cb != air and ca == air:
					var ao2 := _face_ao(s, i, j, 0, -1)
					mask[n] = [cb, -1, ao2[0], ao2[1], ao2[2], ao2[3]]
				else:
					mask[n] = null
				n += 1
		_sweep(mask, du, dv, s, 0, 1, 2, 1,
			verts, normals, colors, indices, col_faces)

	# Y axis sweep (d=1, u=2 z, v=0 x): faces between y=s and y=s+1.
	du = VoxelData.SZ
	dv = VoxelData.SX
	mask.resize(du * dv)
	for s in range(-1, yloop):
		var ya := 1 if s < 0 else 0
		var yb_air := s + 1 >= VoxelData.SY
		var n2 := 0
		for j in dv:
			var xbase := j & 15
			for i in du:
				var ca2: int
				if ya == 1:
					ca2 = 1
				else:
					ca2 = (own as PackedByteArray)[(s << 8) | ((i & 15) << 4) | xbase]
				var cb2 := air
				if not yb_air:
					cb2 = (own as PackedByteArray)[((s + 1) << 8) | ((i & 15) << 4) | xbase]
				if ca2 != air and cb2 == air:
					var ao3 := _face_ao(j, s, i, 1, 1)
					mask[n2] = [ca2, 1, ao3[0], ao3[1], ao3[2], ao3[3]]
				elif cb2 != air and ca2 == air:
					var ao4 := _face_ao(j, s, i, 1, -1)
					mask[n2] = [cb2, -1, ao4[0], ao4[1], ao4[2], ao4[3]]
				else:
					mask[n2] = null
				n2 += 1
		_sweep(mask, du, dv, s, 1, 2, 0, 1,
			verts, normals, colors, indices, col_faces)

	# Z axis sweep (d=2, u=0 x, v=1 y): faces between z=s and z=s+1.
	du = VoxelData.SX
	dv = yloop
	mask.resize(du * dv)
	for s in range(-1, VoxelData.SZ):
		var arr_c: PackedByteArray = own if s >= 0 else z0
		var zb2 := s + 1
		var arr_d: PackedByteArray = own if zb2 < VoxelData.SZ else z1
		var ic := s & 15
		var id2 := zb2 & 15
		var n3 := 0
		for j in dv:
			var ybase := j << 8
			for i in du:
				var ca3: int = arr_c[ybase | (ic << 4) | (i & 15)]
				var cb3: int = arr_d[ybase | (id2 << 4) | (i & 15)]
				if ca3 != air and cb3 == air:
					var ao5 := _face_ao(i, j, s, 2, 1)
					mask[n3] = [ca3, 1, ao5[0], ao5[1], ao5[2], ao5[3]]
				elif cb3 != air and ca3 == air:
					var ao6 := _face_ao(i, j, s, 2, -1)
					mask[n3] = [cb3, -1, ao6[0], ao6[1], ao6[2], ao6[3]]
				else:
					mask[n3] = null
				n3 += 1
		_sweep(mask, du, dv, s, 2, 0, 1, 1,
			verts, normals, colors, indices, col_faces)

## Stride 2: precompute a half-resolution id grid from the block data (8 probes
## per cell), then greedy-mesh that small grid. ~64x fewer live reads.
func _build_half(verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array,
		col_faces: PackedVector3Array) -> void:
	var own: Variant = _nb[4]
	var top := _max_solid_y(own)
	var x0: Variant = _nb[3]
	var x1: Variant = _nb[5]
	var z0: Variant = _nb[1]
	var z1: Variant = _nb[7]
	for a in [x0, x1, z0, z1]:
		top = maxi(top, _max_solid_y(a))
	var y2top := mini(VoxelData.SY / 2, ((top + 2) >> 1) + 1)
	var pw := 12
	var pa := PackedByteArray()
	pa.resize(pw * pw * (VoxelData.SY / 2))
	for y2 in y2top:
		for z2 in range(-1, 9):
			for x2 in range(-1, 9):
				var id := 0
				var bx := x2 * 2
				var by := y2 * 2
				var bz := z2 * 2
				for dy in 2:
					if id != 0:
						break
					for dz in 2:
						if id != 0:
							break
						for dx in 2:
							id = _b(bx + dx, by + dy, bz + dz)
							if id != 0:
								break
				pa[(y2 * pw + (z2 + 2)) * pw + (x2 + 2)] = id
	var air := BlockRegistry.AIR
	var dims := [VoxelData.SX / 2, VoxelData.SY / 2, VoxelData.SZ / 2]
	var mask: Array = []

	# X axis (d=0, u=1 y2, v=2 z2).
	var du := y2top
	var dv: int = dims[2]
	mask.resize(du * dv)
	for s in range(-1, dims[0]):
		var n := 0
		for j in dv:
			for i in du:
				var ca: int = pa[(i * pw + (j + 2)) * pw + (s + 2)]
				var cb: int = pa[(i * pw + (j + 2)) * pw + (s + 3)]
				if ca != air and cb == air:
					mask[n] = [ca, 1, 3, 3, 3, 3]
				elif cb != air and ca == air:
					mask[n] = [cb, -1, 3, 3, 3, 3]
				else:
					mask[n] = null
				n += 1
		_sweep(mask, du, dv, s, 0, 1, 2, 2,
			verts, normals, colors, indices, col_faces)

	# Y axis (d=1, u=2 z2, v=0 x2).
	du = dims[2]
	dv = dims[0]
	mask.resize(du * dv)
	for s in range(-1, y2top):
		var n2 := 0
		for j in dv:
			for i in du:
				var ca2 := air
				if s >= 0:
					ca2 = pa[(s * pw + (i + 2)) * pw + (j + 2)]
				else:
					ca2 = 1
				var cb2 := air
				if s + 1 < dims[1]:
					cb2 = pa[((s + 1) * pw + (i + 2)) * pw + (j + 2)]
				if ca2 != air and cb2 == air:
					mask[n2] = [ca2, 1, 3, 3, 3, 3]
				elif cb2 != air and ca2 == air:
					mask[n2] = [cb2, -1, 3, 3, 3, 3]
				else:
					mask[n2] = null
				n2 += 1
		_sweep(mask, du, dv, s, 1, 2, 0, 2,
			verts, normals, colors, indices, col_faces)

	# Z axis (d=2, u=0 x2, v=1 y2).
	du = dims[0]
	dv = y2top
	mask.resize(du * dv)
	for s in range(-1, dims[2]):
		var n3 := 0
		for j in dv:
			for i in du:
				var ca3: int = pa[(j * pw + (s + 2)) * pw + (i + 2)]
				var cb3: int = pa[(j * pw + (s + 3)) * pw + (i + 2)]
				if ca3 != air and cb3 == air:
					mask[n3] = [ca3, 1, 3, 3, 3, 3]
				elif cb3 != air and ca3 == air:
					mask[n3] = [cb3, -1, 3, 3, 3, 3]
				else:
					mask[n3] = null
				n3 += 1
		_sweep(mask, du, dv, s, 2, 0, 1, 2,
			verts, normals, colors, indices, col_faces)

## Stride >= 4: probed occupancy per coarse cell, generic axis loop. Visual
## only; far enough that the cost is already small.
func _build_probed(stride: int, verts: PackedVector3Array,
		normals: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array) -> void:
	var dims := [
		int(ceil(VoxelData.SX / float(stride))),
		int(ceil(VoxelData.SY / float(stride))),
		int(ceil(VoxelData.SZ / float(stride))),
	]
	var own: Variant = _nb[4]
	var top := _max_solid_y(own)
	var y4top := mini(dims[1], int((top + 2) / float(stride)) + 1)
	var mask: Array = []
	var air := BlockRegistry.AIR
	for d in 3:
		var u := (d + 1) % 3
		var v := (d + 2) % 3
		var du: int = dims[u]
		var dv: int = dims[v]
		if u == 1:
			du = y4top
		if v == 1:
			dv = y4top
		var smax: int = dims[d]
		if d == 1:
			smax = y4top
		mask.resize(du * dv)
		var q := [0, 0, 0]
		q[d] = 1
		for s in range(-1, smax):
			var x := [0, 0, 0]
			var n := 0
			for j in dv:
				for i in du:
					x[u] = i
					x[v] = j
					var ca := _cell_id(x[0], x[1], x[2], stride)
					var cb := _cell_id(
						x[0] + q[0], x[1] + q[1], x[2] + q[2], stride)
					if ca != air and cb == air:
						mask[n] = [ca, 1, 3, 3, 3, 3]
					elif cb != air and ca == air:
						mask[n] = [cb, -1, 3, 3, 3, 3]
					else:
						mask[n] = null
					n += 1
			_sweep(mask, du, dv, s, d, u, v, stride,
				verts, normals, colors, indices, PackedVector3Array())

## Occupancy id of one coarse cell: probes the 4 corners at the bottom, middle
## and top of the cell, early-exiting on the first solid block.
func _cell_id(cx: int, cy: int, cz: int, stride: int) -> int:
	var bx := cx * stride
	var by := cy * stride
	var bz := cz * stride
	var offs := [0, stride >> 1, stride - 1]
	for o in offs:
		for zc in 2:
			for xc in 2:
				var id := _b(bx + xc * (stride - 1), by + o, bz + zc * (stride - 1))
				if id != BlockRegistry.AIR:
					return id
	return BlockRegistry.AIR

## Greedy quad merge over one filled mask layer, then emit.
func _sweep(mask: Array, du: int, dv: int, s: int, d: int, u: int, v: int,
		stride: int, verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array,
		col_faces: PackedVector3Array) -> void:
	var n := 0
	for j in dv:
		var i := 0
		while i < du:
			var m: Variant = mask[n]
			if m != null:
				var w := 1
				while i + w < du and _mask_eq(mask[n + w], m):
					w += 1
				var h := 1
				var stop := false
				while j + h < dv and not stop:
					for k in w:
						if not _mask_eq(mask[n + h * du + k], m):
							stop = true
							break
					if not stop:
						h += 1
				var i_before := indices.size()
				_emit(verts, normals, colors, indices, s, i, j, w, h, d, u, v, m, stride)
				if stride <= 2 and int(m[0]) != BlockRegistry.WATER:
					for k in range(i_before, indices.size()):
						col_faces.append(verts[indices[k]])
				for hh in h:
					for ww in w:
						mask[n + hh * du + ww] = null
				i += w
				n += w
			else:
				i += 1
				n += 1

func _mask_eq(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == b
	return a[0] == b[0] and a[1] == b[1] and a[2] == b[2] \
		and a[3] == b[3] and a[4] == b[4] and a[5] == b[5]

# Corner order per face: (u0,v0), (u1,v0), (u1,v1), (u0,v1). Local block coords.
func _face_ao(x: int, y: int, z: int, d: int, face_dir: int) -> Array:
	var u := (d + 1) % 3
	var v := (d + 2) % 3
	var base := [x, y, z]
	base[d] += 1 if face_dir > 0 else 0
	var ao := [3, 3, 3, 3]
	for corner in 4:
		var a := 1 if (corner == 1 or corner == 2) else 0
		var b := corner >> 1
		var du := -1 if a == 0 else 1
		var dv := -1 if b == 0 else 1
		var q1 := [base[0], base[1], base[2]]
		q1[u] += du
		var q2 := [base[0], base[1], base[2]]
		q2[v] += dv
		var q3 := [base[0], base[1], base[2]]
		q3[u] += du
		q3[v] += dv
		var s1 := _b(q1[0], q1[1], q1[2]) != BlockRegistry.AIR
		var s2 := _b(q2[0], q2[1], q2[2]) != BlockRegistry.AIR
		var cc := _b(q3[0], q3[1], q3[2]) != BlockRegistry.AIR
		ao[corner] = 0 if (s1 and s2) else 3 - (int(s1) + int(s2) + int(cc))
	return ao

func _emit(verts: PackedVector3Array, normals: PackedVector3Array,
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
