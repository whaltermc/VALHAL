class_name VoxelFigure
extends Node3D
## Procedural voxel character figure (~1.9 tall) built from box meshes.
## Shared by the player and NPCs. set_walk_swing() animates the limbs.

var _limbs: Array[Node3D] = []

func build(palette: Dictionary) -> void:
	var skin: Color = palette.get("skin", Color(0.91, 0.72, 0.58))
	var hair: Color = palette.get("hair", Color(0.16, 0.12, 0.10))
	var top: Color = palette.get("top", Color(0.95, 0.94, 0.90))
	var bottom: Color = palette.get("bottom", Color(0.16, 0.20, 0.32))
	var accent: Color = palette.get("accent", Color(0.55, 0.38, 0.22))

	_limb(Vector3(-0.15, 0.75, 0.0), Vector3(0.22, 0.75, 0.24), bottom, Vector3(0.0, -0.375, 0.0))
	_limb(Vector3(0.15, 0.75, 0.0), Vector3(0.22, 0.75, 0.24), bottom, Vector3(0.0, -0.375, 0.0))
	_box(Vector3(0.56, 0.62, 0.30), top, Vector3(0.0, 1.06, 0.0))
	_box(Vector3(0.60, 0.10, 0.32), top.lightened(0.1), Vector3(0.0, 1.34, 0.0))
	_limb(Vector3(-0.37, 1.30, 0.0), Vector3(0.16, 0.58, 0.20), top, Vector3(0.0, -0.29, 0.0), skin)
	_limb(Vector3(0.37, 1.30, 0.0), Vector3(0.16, 0.58, 0.20), top, Vector3(0.0, -0.29, 0.0), skin)
	_box(Vector3(0.44, 0.42, 0.42), skin, Vector3(0.0, 1.63, 0.0))
	_box(Vector3(0.48, 0.16, 0.46), hair, Vector3(0.0, 1.88, 0.0))
	_box(Vector3(0.48, 0.30, 0.10), hair, Vector3(0.0, 1.70, -0.20))
	if palette.get("hair_bun", false):
		_box(Vector3(0.22, 0.22, 0.22), hair, Vector3(0.0, 1.98, -0.12))
	if palette.get("satchel", false):
		_box(Vector3(0.10, 0.34, 0.22), accent, Vector3(-0.34, 1.02, 0.0))

func _limb(joint: Vector3, size: Vector3, color: Color, offset: Vector3, hand_color: Color = Color.TRANSPARENT) -> void:
	var pivot := Node3D.new()
	pivot.position = joint
	add_child(pivot)
	_box_parent(pivot, size, color, offset)
	if hand_color.a > 0.0:
		_box_parent(pivot, Vector3(0.14, 0.12, 0.16), hand_color, Vector3(0.0, offset.y - size.y / 2.0 - 0.05, 0.0))
	_limbs.append(pivot)

func _box(size: Vector3, color: Color, pos: Vector3) -> void:
	_box_parent(self, size, color, pos)

func _box_parent(parent: Node3D, size: Vector3, color: Color, pos: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)

func set_walk_swing(swing: float) -> void:
	if _limbs.size() < 4:
		return
	_limbs[0].rotation.x = swing
	_limbs[1].rotation.x = -swing
	_limbs[2].rotation.x = -swing
	_limbs[3].rotation.x = swing
