extends SceneTree
## Packs the ground made by tools/make_ground.py into look/ground/PLACE.res. Run with -- FOLDER


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://look/ground")
	for place: String in Shore.LAYOUTS:
		var f := FileAccess.open(folder.path_join(place + ".bin"), FileAccess.READ)
		if f == null:
			continue
		var nv := f.get_32()
		var ni := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
		a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.set_meta("heights", f.get_buffer(128 * 128 * 4).to_float32_array())
		ResourceSaver.save(mesh, "res://look/ground/%s.res" % place, ResourceSaver.FLAG_COMPRESS)
	quit()
