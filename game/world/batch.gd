class_name Batch
extends Node3D
## Draws many things that are standing still as one, because a phone slows down with the number of separate things
## more than with their detail. While a thing moves, its group is drawn separately again.

const GROUPS := 4
const CALM := 1.0  ## Seconds without change before a group is joined up.

var _look: Look
var _groups: Array[Dictionary] = []
var held := {}  ## Things in the hand. They are never joined.
var _cache := {}  ## Mesh to its arrays.


func _init(look: Look) -> void:
	_look = look
	for i in GROUPS:
		var whole := MeshInstance3D.new()
		whole.material_override = look.joined
		whole.visible = false
		add_child(whole)
		_groups.append({"whole": whole, "wait": 0.0, "parts": [], "next": 0, "arrays": [], "done": false, "joined": []})


## Something in this thing's group is about to change or move.
func disturb(uid: int) -> void:
	var g := _groups[uid % GROUPS]
	g.wait = CALM
	g.next = 0
	g.parts = []
	if g.done:
		g.done = false
		g.whole.visible = false
		g.whole.mesh = null
		for thing: Variant in g.joined:  # At once, or the whole group would be missing for one frame.
			if is_instance_valid(thing):
				_show_parts(thing, true)
		g.joined = []


## Call every frame. `things` is uid to node, all children of the same parent as this. Returns whether there was
## anything left to do.
func step(dt: float, things: Dictionary) -> bool:
	for i in GROUPS:
		var g := _groups[i]
		if g.done:
			continue
		if g.wait == CALM:
			for uid: int in things:
				if uid % GROUPS == i:
					_show_parts(things[uid], true)
		g.wait -= dt
		if g.wait > 0.0:
			continue
		if g.parts.is_empty():
			for uid: int in things:
				if uid % GROUPS == i and things[uid].visible and not held.has(uid):
					g.parts.append(things[uid])
			g.arrays = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
			if g.parts.is_empty():
				g.done = true
				continue
		if g.next < g.parts.size():
			_append(g.parts[g.next], g.arrays)
			g.next += 1
		else:
			_finish(g)
		return true  # A little each frame, so that joining never shows as a stutter.
	return _groups.any(func(g: Dictionary) -> bool: return not g.done)


func _show_parts(thing: Node3D, on: bool) -> void:
	for part in thing.get_children():
		if part is MeshInstance3D:
			part.layers = 1 if on else 0


func _append(thing: Node3D, to: Array) -> void:
	for part in thing.get_children():
		if not part is MeshInstance3D or part.mesh == null or part.mesh.get_surface_count() == 0:
			continue
		if not _cache.has(part.mesh):
			_cache[part.mesh] = _read(part.mesh)
		var from: Array = _cache[part.mesh]
		var place: Transform3D = thing.transform * part.transform
		var base: int = to[0].size()
		to[0].append_array(place * (from[0] as PackedVector3Array))
		to[1].append_array(Transform3D(place.basis, Vector3.ZERO) * (from[1] as PackedVector3Array))
		to[2].append_array(from[2])
		to[3].append_array(from[3])
		to[4].append_array(from[4])
		var indices: PackedInt32Array = from[5].duplicate()
		for i in indices.size():
			indices[i] += base
		to[5].append_array(indices)


## The brush marks follow each thing's own shape, so where they fall is worked out before joining.
func _read(mesh: Mesh) -> Array:
	var a := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var marks := PackedVector2Array()
	marks.resize(points.size())
	for i in points.size():
		marks[i] = Vector2(points[i].x + points[i].y * 0.55, points[i].z + points[i].y * 0.83)
	return [points, a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], marks, a[Mesh.ARRAY_TEX_UV2], a[Mesh.ARRAY_INDEX]]


func _finish(g: Dictionary) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for pair: Array in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_COLOR, 2], [Mesh.ARRAY_TEX_UV, 3], [Mesh.ARRAY_TEX_UV2, 4], [Mesh.ARRAY_INDEX, 5]]:
		arrays[pair[0]] = g.arrays[pair[1]]
	if not g.arrays[0].is_empty():
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		g.whole.mesh = mesh
		g.whole.visible = true
		for thing: Node3D in g.parts:
			_show_parts(thing, false)
		g.joined = g.parts.duplicate()
	g.arrays = []
	g.done = true
