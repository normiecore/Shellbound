extends SceneTree
## Packs what tools/make_island.py works out into look/land.res: the heights, the land in pieces with simpler copies for
## far away, and where everything on it grows. Run with -- IN_FILE


func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	var across := f.get_32()
	var pieces := f.get_32()
	var count := f.get_32()
	var keep := Resource.new()
	keep.set_meta("heights", Image.create_from_data(across, across, false, Image.FORMAT_RH, f.get_buffer(across * across * 2)))
	var meshes: Array[ArrayMesh] = []
	for i in pieces:
		var nv := f.get_32()
		var ni := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var m := ImporterMesh.new()
		m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		m.generate_lods(25.0, -1.0, [])
		var steps := []
		for l in m.get_surface_lod_count(0):
			steps.append("%d at %.2f m" % [m.get_surface_lod_indices(0, l).size() / 3, m.get_surface_lod_size(0, l)])
		print("piece %d: %d points, %d triangles, then %s" % [i, nv, ni / 3, ", ".join(steps)])
		meshes.append(m.get_mesh())
	keep.set_meta("pieces", meshes)
	keep.set_meta("things", f.get_buffer(count * 24).to_float32_array())
	ResourceSaver.save(keep, "res://look/land.res", ResourceSaver.FLAG_COMPRESS)
	quit()
