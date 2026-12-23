class_name Rig
extends MeshInstance3D
## One drawing whose parts move: finished meshes put together into one, on a few joints. A creature or a person is one of these.
## Everything is drawn where it is at rest, in the figure's own space, and each joint says where it hinges. A joint can turn,
## shift and stretch, and it takes the joints that hang from it along. A joint shrunk to nothing hides what is on it.
## Set what you like in a frame and call show_pose() once. Nothing is made while moving.

var names := {}  ## What each joint is called, to its number.
var _parent := PackedInt32Array()
var _hinge := PackedVector3Array()
var _turn := PackedVector3Array()
var _shift := PackedVector3Array()
var _size := PackedVector3Array()
var _whole := {}  ## Joints placed with a full transform of their own, by number.
var _bent: Array[Transform3D] = []  ## From rest to where each joint's part is now, in the figure's own space.
var _bones: RID
var _stirred := true


func _init() -> void:
	_bones = RenderingServer.skeleton_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		RenderingServer.free_rid(_bones)


func _enter_tree() -> void:
	RenderingServer.instance_attach_skeleton(get_instance(), _bones)  # The node lets go of it whenever it enters the tree.


## A new joint, hinged at this point of the figure at rest. Name the one it hangs from first.
func joint(called: String, hinge := Vector3.ZERO, from := "") -> int:
	names[called] = _parent.size()
	_parent.append(names[from] if from != "" else -1)
	_hinge.append(hinge)
	_turn.append(Vector3.ZERO)
	_shift.append(Vector3.ZERO)
	_size.append(Vector3.ONE)
	_bent.append(Transform3D.IDENTITY)
	return names[called]


## What it is made of: a list of [mesh, joint name], or [mesh, joint name, second joint name, how much of the second], where
## the last takes a point at rest and gives 0 to 1. Can be called again, as when somebody changes clothes.
func wear(parts: Array) -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var sway := PackedVector2Array()
	var marks := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tris := PackedInt32Array()
	for part: Array in parts:
		if part[0] == null or (part[0] as Mesh).get_surface_count() == 0:
			continue
		var a: Array = (part[0] as Mesh).surface_get_arrays(0)
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var base := p.size()
		p.append_array(points)
		n.append_array(a[Mesh.ARRAY_NORMAL])
		c.append_array(a[Mesh.ARRAY_COLOR])
		sway.append_array(a[Mesh.ARRAY_TEX_UV2])
		for i: int in a[Mesh.ARRAY_INDEX]:
			tris.append(base + i)
		var first: int = names[part[1]]
		var second: int = names[part[2]] if part.size() > 2 else 0
		for at in points:
			marks.append(Vector2(at.x + at.y * 0.55, at.z + at.y * 0.83))  # Where the glaze's marks go, fixed to the unbent shape.
			var share: float = clampf(part[3].call(at), 0.0, 1.0) if part.size() > 3 else 0.0
			bones.append_array([first, second, 0, 0])
			weights.append_array([1.0 - share, share, 0.0, 0.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_TEX_UV2] = sway
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	RenderingServer.skeleton_allocate_data(_bones, _parent.size())
	if is_inside_tree():
		RenderingServer.instance_attach_skeleton(get_instance(), _bones)
	_stirred = true
	show_pose()


# --- Moving -------------------------------------------------------------------------------------------------------


func turn(i: int, to: Vector3) -> void:
	if _turn[i] != to:
		_turn[i] = to
		_stirred = true


func shift(i: int, to: Vector3) -> void:
	if _shift[i] != to:
		_shift[i] = to
		_stirred = true


func stretch(i: int, to: Vector3) -> void:
	if _size[i] != to:
		_size[i] = to
		_stirred = true


## Puts a part exactly here, from the space it was drawn in to the figure's own, whatever it hangs from.
func place(i: int, to: Transform3D) -> void:
	_whole[i] = to
	_stirred = true


## Works out where every part is now and tells the phone's graphics chip.
func show_pose() -> void:
	if not _stirred:
		return
	_stirred = false
	for i in _parent.size():
		var here: Transform3D
		if _whole.has(i):
			here = _whole[i]
		else:
			var hinge := _hinge[i]
			var basis_ := Basis.from_euler(_turn[i]).scaled_local(_size[i])
			here = Transform3D(basis_, hinge + _shift[i] - basis_ * hinge)
			if _parent[i] >= 0:
				here = _bent[_parent[i]] * here
		_bent[i] = here
		RenderingServer.skeleton_bone_set_transform(_bones, i, here)


## From rest to where this joint's part is now, in the figure's own space.
func of(i: int) -> Transform3D:
	return _bent[i]


## Where a point of a part at rest is now, in the world.
func spot(i: int, at_rest: Vector3) -> Vector3:
	return global_transform * (_bent[i] * at_rest)


## The shape as it is bent right now, as an ordinary mesh. For tests, which look for things going through each other.
func frozen(only := PackedInt32Array()) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in p.size():
		var at := Vector3.ZERO
		var normal := Vector3.ZERO
		for k in 2:
			var w := weights[i * 4 + k]
			if w > 0.0:
				at += _bent[bones[i * 4 + k]] * p[i] * w
				normal += _bent[bones[i * 4 + k]].basis * n[i] * w
		p[i] = at
		n[i] = normal.normalized()
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	if not only.is_empty():  # Only the triangles that belong mostly to these joints.
		var kept := PackedInt32Array()
		var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, tris.size(), 3):
			var v := tris[t]
			if (bones[v * 4] if weights[v * 4] >= 0.5 else bones[v * 4 + 1]) in only:
				kept.append_array([tris[t], tris[t + 1], tris[t + 2]])
		a[Mesh.ARRAY_INDEX] = kept
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	var m := ArrayMesh.new()
	if not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
