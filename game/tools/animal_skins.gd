extends SceneTree
## Draws the animals beforehand, with soft light, into look/skins. Run it after changing how one looks:
##   godot --headless --path game -s res://tools/animal_skins.gd -- [ids, or nothing for those that have changed]

const RAYS := 44
const LEAST := 0.18


func _initialize() -> void:
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var ids := Array(OS.get_cmdline_user_args())
	if ids.is_empty():
		for file in DirAccess.get_files_at(Animal.FOLDER):
			if file.ends_with(".gd") and Skins.of(file.get_basename()).get("from", "") != Skins.signature(file.get_basename()):
				ids.append(file.get_basename())
	for id: String in ids:
		if Animal.code(id) == null or not Animal.code(id).can_instantiate():
			print(id, " can't be read")
			continue
		var began := Time.get_ticks_msec()
		var shapes := []
		var kinds := []
		for kind in Animal.kinds(id).size():
			var a := Animal.make(look, id, kind, true)
			var arrays := a.arrays()
			var joints := []
			for called: String in a.names:
				joints.append([called, a._hinge[a.names[called]], a._parent[a.names[called]]])
			var shape := -1
			for i in shapes.size():
				if shapes[i].joints == joints and shapes[i].points == arrays[Mesh.ARRAY_VERTEX] and shapes[i].held[Mesh.ARRAY_INDEX] == arrays[Mesh.ARRAY_INDEX]:
					shape = i
			if shape < 0:
				shape = shapes.size()
				shapes.append({"joints": joints, "points": arrays[Mesh.ARRAY_VERTEX], "light": _soft_light(a, arrays), "held": Skins.pack(arrays)})
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in colors.size():
				colors[i] = Color(colors[i].clamp(), shapes[shape].light[i])
			kinds.append({"shape": shape, "colors": Skins.small(Mesh.ARRAY_COLOR, colors.to_byte_array())})
			a.free()
		for shape: Dictionary in shapes:
			shape.erase("points")
			shape.erase("light")
		var file := Resource.new()
		file.set_meta("d", {"shapes": shapes, "kinds": kinds, "from": Skins.signature(id)})
		DirAccess.make_dir_recursive_absolute(Skins.FOLDER)
		ResourceSaver.save(file, Skins.FOLDER + id + ".res", ResourceSaver.FLAG_COMPRESS)
		print("%s: %d colourings of %d shapes, %d KB, %.1f s" % [id, kinds.size(), shapes.size(), FileAccess.get_file_as_bytes(Skins.FOLDER + id + ".res").size() / 1024, (Time.get_ticks_msec() - began) / 1000.0])
	quit()


## How open every point is to the light, as it stands at rest: under a belly and between legs it is dim. The square root is
## stored, as in the other models. What is put away at rest, such as open wings, doesn't get in the way.
func _soft_light(a: Animal, arrays: Array) -> PackedFloat32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var who: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var away := {}
	for i in a._parent.size():
		if absf(a.of(i).basis.determinant()) < 0.001:
			away[i] = true
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	var size := box.size[box.get_longest_axis_index()]
	var faces := PackedVector3Array()
	for t in range(0, tris.size(), 3):
		if not away.has(who[tris[t] * 4]):
			for k in 3:
				faces.append(points[tris[t + k]])
	if a.about.get("gait", "walk") != "swim" and not a.about.get("swims", false):  # The ground, which most of them stand on.
		var far := size * 3.0
		for p: Vector3 in [Vector3(-far, 0, -far), Vector3(far, 0, -far), Vector3(far, 0, far), Vector3(-far, 0, -far), Vector3(far, 0, far), Vector3(-far, 0, far)]:
			faces.append(p)
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	var reach := size * 0.35
	var open := PackedFloat32Array()
	open.resize(points.size())
	open.fill(0.97)
	for i in points.size():
		if away.has(who[i * 4]) or shares[i * 4] < 0.5 and away.has(who[i * 4 + 1]):
			continue
		var n := normals[i]
		var from := points[i] + n * size * 0.006
		var whole := 0.0
		var lost := 0.0
		for r in RAYS:
			var up := 1.0 - 2.0 * (r + 0.5) / RAYS
			var turn := r * 2.39996
			var way := Vector3(cos(turn) * sqrt(1.0 - up * up), up, sin(turn) * sqrt(1.0 - up * up))
			var c := way.dot(n)
			if c < 0.0:
				way = -way
				c = -c
			if c <= 0.05:
				continue
			whole += c
			var hit := solid.intersect_ray(from, way)
			if not hit.is_empty():
				var off := from.distance_to(hit.position)
				if off < reach:
					lost += c * (1.0 - 0.5 * off / reach)
		open[i] = sqrt(maxf(0.0, 1.0 - lost / maxf(whole, 0.000001)))
	# Evened out between neighbours.
	var sum := open.duplicate()
	var count := PackedFloat32Array()
	count.resize(points.size())
	count.fill(1.0)
	for t in range(0, tris.size(), 3):
		for k in 3:
			var one := tris[t + k]
			var two := tris[t + (k + 1) % 3]
			sum[one] += open[two]
			count[one] += 1.0
	for i in points.size():
		open[i] = clampf(sum[i] / count[i], LEAST, 1.0)
	return open
