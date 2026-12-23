extends SceneTree
## Turns what tools/make_clouds.py wrote into look/clouds.res, one mesh for the whole sky.
## godot --headless --path game -s res://tools/store_clouds.gd -- /path/to/clouds.bin


func _initialize() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	var points := file.get_32()
	var corners := file.get_32()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(points * 12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(points * 8).to_vector2_array()
	arrays[Mesh.ARRAY_CUSTOM0] = file.get_buffer(points * 16).to_float32_array()  # Pace, cloudiness it waits for, 1 or -1 for mirrored, lean.
	arrays[Mesh.ARRAY_CUSTOM1] = file.get_buffer(points * 16).to_float32_array()  # Its middle, to grow from, and 1 if it goes with the sun.
	arrays[Mesh.ARRAY_INDEX] = file.get_buffer(corners * 4).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	print("%d points, %d triangles, saved: %s" % [points, corners / 3, ResourceSaver.save(mesh, "res://look/clouds.res", ResourceSaver.FLAG_COMPRESS) == OK])
	quit()
