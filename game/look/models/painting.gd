class_name PaintingModels
extends RefCounted
## A painting as dabs of thick paint on a flat canvas, about its own middle and facing +z.

static var _made := {}


## `part` is how much of it has been painted, from 0 to 1: the large pale dabs go on first, the way anybody would start.
static func mesh(sim: Sim, id: String, width: float, height: float, part := 1.0) -> ArrayMesh:
	var one := Paintings.find(sim, id)
	var key := "%s %.2f %.2f" % [id, width, height]
	if part >= 1.0 and _made.has(key) and not one.is_empty():
		return _made[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var extras := PackedVector2Array()
	var tris := PackedInt32Array()
	var face := func(at: Vector3, along: Vector2, wide: Vector2, color: Color) -> void:
		var base := points.size()
		for c: Vector2 in [-along - wide, along - wide * 0.8, along * 0.9 + wide, -along * 0.9 + wide * 0.8]:
			points.append(at + Vector3(c.x, c.y, 0))
			normals.append(Vector3(c.x * 5.0, c.y * 5.0, 1.0).normalized())
			colors.append(color)
			extras.append(Vector2(0, -2.6))
		tris.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	face.call(Vector3(0, 0, 0.001), Vector2(width * 0.5, 0), Vector2(0, height * 0.5), Color("fbf3e0"))
	if not one.is_empty():
		var w := int(one.w)
		var h := int(one.h)
		var cell := Vector2(width / w, height / h)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var order := []
		for i in w * h:
			var c := _colour(one.dabs, i)
			order.append([rng.randf() - 0.35 * c.get_luminance(), i, c, rng.randf_range(-1, 1), rng.randf_range(-1, 1)])
		order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for k in roundi(order.size() * clampf(part, 0.0, 1.0)):
			var i: int = order[k][1]
			var x := i % w
			var y := i / w
			# Strokes run along whatever they are a stroke of, across the change of light.
			var right := _colour(one.dabs, y * w + mini(x + 1, w - 1)).get_luminance() - _colour(one.dabs, y * w + maxi(x - 1, 0)).get_luminance()
			var down := _colour(one.dabs, mini(y + 1, h - 1) * w + x).get_luminance() - _colour(one.dabs, maxi(y - 1, 0) * w + x).get_luminance()
			var way := Vector2(down, right) + Vector2(0.03, 0.0)
			way = way.normalized().rotated(order[k][3] * 0.35)
			var along := way * cell.length() * 0.62
			var wide := way.orthogonal() * cell.y * 0.62
			var at := Vector2((x + 0.5) * cell.x - width * 0.5, height * 0.5 - (y + 0.5) * cell.y)
			var room := Vector2(width, height) * 0.5 - along.abs() - wide.abs()
			at = at.clamp(-room, room)
			face.call(Vector3(at.x, at.y, 0.003 + 0.005 * k / order.size()), along, wide, (order[k][2] as Color).lightened(0.05 * maxf(0.0, order[k][4])).darkened(0.05 * maxf(0.0, -order[k][4])))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = extras
	arrays[Mesh.ARRAY_INDEX] = tris
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if part >= 1.0 and not one.is_empty():
		_made[key] = out
	return out


static func _colour(dabs: String, i: int) -> Color:
	return Color.from_string("#" + dabs.substr(i * 3, 3), Color.WHITE)
