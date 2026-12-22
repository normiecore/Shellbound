class_name MeshKit
extends RefCounted
## Small mesh builder. Everything visible in the game is made from these few shapes.
## Colour lives on the vertices, so nearly everything shares one material.
## UV2.x is how much a point sways in the wind, UV2.y is how much it glows at night.

## Improved copies of the meshes, made by tools/improve_meshes.py: rounder, with stored soft light in the colour's alpha.
static var better: Dictionary = _load_better()
static var seen: Variant = null  ## Set to an array to collect every mesh made, for that tool.

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var extras := PackedVector2Array()
var indices := PackedInt32Array()
var anchors := PackedVector2Array()  ## Where the thing each point belongs to stands. Only for things that get out of the way.
var xf := Transform3D.IDENTITY
var sway := 0.0
var keep_shape := false  ## Round enough already, or drawn far away: the improved copy only adds stored light.
var glow := 0.0
var rng := RandomNumberGenerator.new()
var _marks := []  ## Where each part begins: first point, order, how.


func _init(seed_value := 1) -> void:
	rng.seed = seed_value


## What is drawn from here on goes in as step `order` when the thing is put together, in the manner of `how`.
func part(order: int, how: String) -> void:
	_marks.append([points.size(), order, how])


## The finished mesh cut into the parts marked while drawing, in order: {how, mesh, box}. The improved copy has other
## points than this one, so each separate lump of it goes to the part whose lump has nearly the same bounds.
func split() -> Array:
	var whole := mesh()
	var a := whole.surface_get_arrays(0)
	var mine := _lumps(points, indices)
	var theirs := _lumps(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX])
	for lump: Dictionary in mine:
		for mark: Array in _marks:
			if lump.first >= mark[0]:
				lump.order = mark[1]
				lump.how = mark[2]
	var parts := {}
	for lump: Dictionary in theirs:
		var best := INF
		var home := {}
		for other: Dictionary in mine:
			var off: float = lump.box.position.distance_to(other.box.position) + lump.box.end.distance_to(other.box.end)
			if off < best:
				best = off
				home = other
		if not parts.has(home.order):
			parts[home.order] = {"how": home.how, "triangles": PackedInt32Array(), "box": lump.box}
		parts[home.order].triangles.append_array(lump.triangles)
		parts[home.order].box = parts[home.order].box.merge(lump.box)
	var orders := parts.keys()
	orders.sort()
	return orders.map(func(order: int) -> Dictionary:
		var each: Dictionary = parts[order]
		return {"how": each.how, "box": each.box, "mesh": _only(a, each.triangles)})


## The separate lumps of a mesh: triangles joined through points at the same place.
static func _lumps(p: PackedVector3Array, tris: PackedInt32Array) -> Array:
	var places := {}
	var at := PackedInt32Array()
	at.resize(p.size())
	for i in p.size():
		at[i] = places.get_or_add(Vector3i((p[i] * 2000.0).round()), places.size())
	var root := PackedInt32Array(range(places.size()))
	for i in range(0, tris.size(), 3):
		var one := _top(root, at[tris[i]])
		for j: int in [1, 2]:
			root[_top(root, at[tris[i + j]])] = one
	var out := {}
	for i in range(0, tris.size(), 3):
		var r := _top(root, at[tris[i]])
		if not out.has(r):
			out[r] = {"first": tris[i], "box": AABB(p[tris[i]], Vector3.ZERO), "triangles": PackedInt32Array()}
		for j in 3:
			out[r].triangles.append(tris[i + j])
			out[r].box = out[r].box.expand(p[tris[i + j]])
	return out.values()


static func _top(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		i = root[i]
	return i


## The same mesh with only some of its triangles, and only the points they use.
static func _only(a: Array, tris: PackedInt32Array) -> ArrayMesh:
	var new_of := {}
	var keep := PackedInt32Array()
	var out_tris := PackedInt32Array()
	for i in tris:
		if not new_of.has(i):
			new_of[i] = keep.size()
			keep.append(i)
		out_tris.append(new_of[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2]:
		var from: Variant = a[kind]
		var to: Variant = from.duplicate()
		to.resize(keep.size())
		for i in keep.size():
			to[i] = from[keep[i]]
		out[kind] = to
	out[Mesh.ARRAY_INDEX] = out_tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m


## A sheet bent into any shape. `shape` takes (u, v) and gives a point. `color` is a Color, or takes (u, v, point).
func surf(nu: int, nv: int, shape: Callable, color: Variant, wrap := false, face_out := true, sway_at: Variant = null) -> void:
	var base := points.size()
	var row := nu + 1
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	p.resize(row * (nv + 1))
	n.resize(p.size())
	var middle := Vector3.ZERO
	for j in nv + 1:
		for i in row:
			var at: Vector3 = shape.call(float(i) / nu, float(j) / nv)
			p[j * row + i] = at
			middle += at
	middle /= p.size()
	var tris := PackedInt32Array()
	var volume := 0.0
	for j in nv:
		for i in nu:
			var a := j * row + i
			for t: Vector3i in [Vector3i(a, a + 1, a + row), Vector3i(a + 1, a + row + 1, a + row)]:
				var cross := (p[t.z] - p[t.x]).cross(p[t.y] - p[t.x])
				if cross.length_squared() < 1e-14:
					continue
				volume += cross.dot(p[t.x] - middle)
				n[t.x] += cross
				n[t.y] += cross
				n[t.z] += cross
				tris.append_array([t.x, t.y, t.z])
	var flip := face_out and volume < 0.0
	if not face_out:
		# An open sheet faces up, towards the light. Facing down it would throw its own shadow on itself.
		var up := 0.0
		for each in n:
			up += each.y
		flip = up < 0.0
	if wrap:
		for j in nv + 1:
			var both := n[j * row] + n[j * row + nu]
			n[j * row] = both
			n[j * row + nu] = both
	for k in p.size():
		var u := float(k % row) / nu
		var v := float(k / row) / nv
		var normal := n[k].normalized() * (-1.0 if flip else 1.0)
		_point(p[k], normal, color if color is Color else color.call(u, v, p[k]), sway if sway_at == null else sway_at.call(u, v))
	for k in range(0, tris.size(), 3):
		if flip:
			indices.append_array([base + tris[k], base + tris[k + 2], base + tris[k + 1]])
		else:
			indices.append_array([base + tris[k], base + tris[k + 1], base + tris[k + 2]])


func _point(at: Vector3, normal: Vector3, color: Color, sways: float) -> void:
	points.append(xf * at)
	normals.append((xf.basis * normal).normalized())
	colors.append(color)
	extras.append(Vector2(sways, glow))


## The same colour, a little lighter or darker, so repeated things do not look stamped.
func vary(color: Color, amount := 0.06) -> Color:
	var d := rng.randf_range(-amount, amount)
	return Color(clampf(color.r + d, 0, 1), clampf(color.g + d, 0, 1), clampf(color.b + d * 0.7, 0, 1))


func ball(at: Vector3, radius: Variant, color: Variant, nu := 12, nv := 8, lumps := 0.0) -> void:
	var r: Vector3 = radius if radius is Vector3 else Vector3.ONE * radius
	var o := rng.randf() * 100.0
	surf(nu, nv, func(a: float, b: float) -> Vector3:
		var d := Vector3(sin(b * PI) * cos(a * TAU), cos(b * PI), sin(b * PI) * sin(a * TAU))
		var k := 1.0 + lumps * (sin(d.x * 5.0 + o) * sin(d.y * 4.0 + o * 2.0) + sin(d.z * 6.0 + o * 3.0) * 0.6)
		return at + d * r * k, color, true)


## A tube through points, with a radius at each point and closed ends.
func tube(path: Array, radii: Array, color: Variant, nu := 8, segments := 0, sway_at: Variant = null) -> void:
	var m := path.size() - 1
	var sg := segments if segments > 0 else m * 3
	var nv := sg + 2  # One extra row at each end closes the tube.
	var along := func(t: float) -> Vector3:
		var x := clampf(t, 0, 1) * m
		var i := mini(int(x), m - 1)
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var before: Vector3 = path[i - 1] if i > 0 else a * 2.0 - b
		var after: Vector3 = path[i + 2] if i + 2 <= m else b * 2.0 - a
		return a.cubic_interpolate(b, before, after, x - i)
	surf(nu, nv, func(a: float, b: float) -> Vector3:
		var ring := roundi(b * nv)
		var t := clampf((ring - 1.0) / sg, 0, 1)
		var p: Vector3 = along.call(t)
		var d: Vector3 = (along.call(t + 0.02) - along.call(t - 0.02)).normalized()
		var s := d.cross(Vector3(0.13, 0.2, 0.97) if absf(d.z) < 0.9 else Vector3(1, 0.1, 0)).normalized()
		var x := t * m
		var i := mini(int(x), m - 1)
		var r := lerpf(radii[i], radii[i + 1], smoothstep(0, 1, x - i))
		if ring == 0 or ring == nv:
			r *= 0.02
		return p + (s * cos(a * TAU) + s.cross(d) * sin(a * TAU)) * r, color, true, true, sway_at)


## A straight stick.
func stick(from: Vector3, to: Vector3, radius: float, color: Color, sides := 6) -> void:
	tube([from, to], [radius, radius * 0.88], color, sides, 1)


## A box with slightly uneven corners, so it looks made by hand.
func box(at: Vector3, size: Vector3, color: Color, turn := Vector3.ZERO, wobble := 0.015) -> void:
	var b := Basis.from_euler(turn)
	var q := PackedVector3Array()
	for i in 8:
		var d := Vector3((i & 1) * 2 - 1, (i >> 1 & 1) * 2 - 1, (i >> 2 & 1) * 2 - 1) * 0.5 * size
		q.append(at + b * d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * wobble)
	var shade := vary(color, 0.02)
	for f: Array in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		quad(q[f[0]], q[f[1]], q[f[2]], q[f[3]], shade, at)


## A flat four-sided face, turned to point away from `inside`.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, inside: Vector3) -> void:
	var k := points.size()
	var normal := (c - a).cross(b - a).normalized()
	var flip := normal.dot((a + c) * 0.5 - inside) < 0.0
	for p: Vector3 in [a, b, c, d]:
		_point(p, -normal if flip else normal, color, sway)
	if flip:
		indices.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	else:
		indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## A blade of grass or a leaf: a bent sliver that sways at the tip.
func blade(at: Vector3, d: Vector3, width: float, color: Color, tip: Color, bend := 0.3, sways := 0.12) -> void:
	var k := points.size()
	var s := d.cross(Vector3(rng.randf_range(-1, 1), 0.2, rng.randf_range(-1, 1))).normalized() * width
	var normal := (Vector3.UP * 0.8 + s.cross(d).normalized() * 0.4).normalized()
	var o := Vector3(d.x, 0, d.z) * bend
	var mid := at + d * 0.5 + o * 0.3
	_point(at - s * 0.6, normal, color, 0.0)
	_point(at + s * 0.6, normal, color, 0.0)
	_point(mid - s, normal, color.lerp(tip, 0.5), sways * 0.4)
	_point(mid + s, normal, color.lerp(tip, 0.5), sways * 0.4)
	_point(at + d + o, normal, tip, sways)
	indices.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3, k + 2, k + 4, k + 3])


func tuft(at: Vector3, count: int, height: float, color: Color, tip: Color, width := 0.05, spread := 0.5) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		blade(at + o * height * 0.18 * rng.randf(), (Vector3.UP + o * spread * rng.randf()) * height * rng.randf_range(0.6, 1.1),
				width, color, tip, 0.3, height * 0.2)


func daisy(at: Vector3, radius: float, petal: Color, middle: Color, count := 8) -> void:
	for i in count:
		var a := i * TAU / count
		blade(at, Vector3(cos(a), 0.18, sin(a)) * radius, radius * 0.3, petal, petal.lightened(0.15), 0.0, 0.03)
	ball(at + Vector3(0, 0.02, 0), Vector3(radius * 0.32, radius * 0.22, radius * 0.32), middle, 7, 5)


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if points.is_empty():
		return m
	if seen != null:
		seen.append([points, normals, colors, extras, anchors, indices, keep_shape])
	var found := _find_better()
	if found:
		return found
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = extras
	arrays[Mesh.ARRAY_INDEX] = indices
	if anchors.size() == points.size():
		arrays[Mesh.ARRAY_TEX_UV] = anchors
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


static func _load_better() -> Dictionary:
	var path := "res://look/better.res"
	return (load(path) as Resource).get_meta("d") if ResourceLoader.exists(path) and not OS.has_environment("PLAIN") else {}


## A few numbers that tell one mesh from another, compared loosely because phones round sines differently.
static func signature(p: PackedVector3Array, c: PackedColorArray) -> PackedFloat32Array:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var low := Vector3.INF
	var high := -Vector3.INF
	for i in p.size():
		a += p[i]
		b += Vector3(c[i].r, c[i].g, c[i].b)
		low = low.min(p[i])
		high = high.max(p[i])
	a /= p.size()
	b /= p.size()
	return PackedFloat32Array([a.x, a.y, a.z, b.x, b.y, b.z, low.x, low.y, low.z, high.x, high.y, high.z])


func _find_better() -> ArrayMesh:
	var some: Array = better.get(Vector2i(points.size(), indices.size()), [])
	if some.is_empty():
		return null
	var mine := signature(points, colors)
	for each: Array in some:
		var off := 0.0
		for i in mine.size():
			off = maxf(off, absf(mine[i] - each[0][i]))
		if off < 0.002:
			return each[1]
	return null
