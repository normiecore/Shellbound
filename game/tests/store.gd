extends SceneTree
## Packs the improved meshes into look/better.res, with the ones kept from before. Run with -- IN_FILE KEEP_FILE


func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	var before := load(OS.get_cmdline_user_args()[1]) as Resource
	var all: Dictionary = before.get_meta("d")
	var marks: Array = before.get_meta("marks")
	for i in f.get_32():
		var nv := f.get_32()
		var ni := f.get_32()
		var nu := f.get_32()
		var key := Vector2i(f.get_32(), f.get_32())
		var sign := f.get_buffer(48).to_float32_array()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
		a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
		if nu > 0:
			a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if not all.has(key):
			all[key] = []
		all[key].append([sign, m, marks[i]])
	var keep := Resource.new()
	keep.set_meta("d", all)
	ResourceSaver.save(keep, "res://look/better.res", ResourceSaver.FLAG_COMPRESS)
	quit()
