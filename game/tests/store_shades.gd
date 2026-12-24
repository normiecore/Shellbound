extends SceneTree
## Makes a rough copy of every improved model for its shadow to be thrown with, one file each in look/shades/. Only where
## it saves something. scripts/improve-meshes.sh runs it last. Run with -- all to make them all again.

const OFF := 0.045  ## Metres the outline may be off, or this part of the model's size if that is less.
const PART := 0.04
const WORTH := 60  ## Triangles saved, below which there is no file.
const WIDEST := 100.0  ## Metres. Land and sky throw no shadow.


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(Better.SHADES)
	var wanted := {}
	for file in ResourceLoader.list_directory(Better.FOLDER):
		wanted[file] = true
	for file in ResourceLoader.list_directory(Better.SHADES):
		if not wanted.has(file) or "all" in OS.get_cmdline_user_args():
			DirAccess.remove_absolute(Better.SHADES.path_join(file))
	var made := 0
	var before := 0
	var after := 0
	for file: String in wanted:
		var to := Better.SHADES.path_join(file)
		var kept := load(Better.FOLDER.path_join(file)) as Resource
		if FileAccess.file_exists(to):
			if load(to).get_meta("size") == kept.get_meta("size"):
				continue
			DirAccess.remove_absolute(to)
		var parts := Better.read(kept)
		if parts[0][Mesh.ARRAY_CUSTOM1] != null:  # These sink into the ground piece by piece, and have their own.
			continue
		var full := Better.shade_of(parts)
		var corners := _rough(parts[0], full)
		if corners.is_empty() or full.size() - corners.size() < WORTH * 3:
			continue
		var out := Resource.new()
		out.set_meta("corners", corners)
		out.set_meta("size", kept.get_meta("size"))
		ResourceSaver.save(out, to, ResourceSaver.FLAG_COMPRESS)
		made += 1
		before += full.size() / 3
		after += corners.size() / 3
	print("%d shadows stored. Triangles %d -> %d" % [made, before, after])
	quit()


## Nothing but the outline counts, so points at the same place are taken as one.
static func _rough(arrays: Array, full: PackedInt32Array) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box := AABB(points[0], Vector3.ZERO)
	var one_of := {}
	var first := PackedInt32Array()
	var now := PackedInt32Array()
	var kit := SurfaceTool.new()
	kit.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		box = box.expand(points[i])
		var place := Vector3i((points[i] * 2000.0).round())
		if not one_of.has(place):
			one_of[place] = first.size()
			first.append(i)
			kit.add_vertex(points[i])
		now.append(one_of[place])
	var many := 0
	for i in range(0, full.size(), 3):
		var a := now[full[i]]
		var b := now[full[i + 1]]
		var c := now[full[i + 2]]
		if a != b and b != c and a != c:
			for each: int in [a, b, c]:
				kit.add_index(each)
			many += 3
	var size := box.get_longest_axis_size()
	if size > WIDEST or many == 0:
		return PackedInt32Array()
	var part := minf(OFF / size, PART)
	for less: float in [1.0, 0.5, 0.25]:  # Something small can vanish altogether.
		var out := kit.generate_lod(part * less, 3)
		if out.size() >= 12 and out.size() < many:
			for i in out.size():
				out[i] = first[out[i]]
			return out
	return PackedInt32Array()
