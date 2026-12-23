extends SceneTree
## Draws sculpted models side by side, each filling its place, seen from a little above as in the game.
## xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/sculpt_look.gd -- OUT.png [HOUR] [yaw=DEGREES] [far=N] NAME...


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var names: Array = Array(args.slice(1))
	var hour := 12.0
	var yaw := 0.0
	if names[0].is_valid_float():
		hour = names.pop_front().to_float()
	if names[0].begins_with("yaw="):
		yaw = deg_to_rad(names.pop_front().substr(4).to_float())
	var far := 0  # Draws the first simpler copy with this many triangles or fewer, else the full model.
	if names[0].begins_with("far="):
		far = names.pop_front().substr(4).to_int()
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var columns := mini(4, names.size())
	var rows := ceili(names.size() / float(columns))
	var view := SubViewport.new()
	view.size = Vector2i(columns, rows) * 600
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	var stand := Node3D.new()
	view.add_child(stand)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-3, 4, 1.6), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows * 2.0
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 9.0, 16.0) + Vector3(0, 40, 0), Vector3(0, 40, 0))
	var env := Look.environment()
	env.background_color = Color("cfd8d0")
	camera.environment = env
	for i in names.size():
		var mesh := Sculpt.mesh(names[i])
		var also: Mesh = null
		if names[i].begins_with("plant:"):  # A garden plant with what it gives: plant:taro, or plant:taro:1 for a younger one.
			var stage: int = names[i].get_slice(":", 2).to_int() if names[i].count(":") > 1 else 2
			mesh = PlantModels.body(names[i].get_slice(":", 1), stage)
			also = PlantModels.gift(names[i].get_slice(":", 1)) if stage == 2 else null
		if mesh == null:
			push_error("No sculpture called " + names[i])
			continue
		if far > 0:
			var parts := Better.parts_of(mesh)
			for off: float in parts[1]:
				if parts[1][off].size() <= far * 3:
					var arrays: Array = parts[0].duplicate()
					arrays[Mesh.ARRAY_INDEX] = parts[1][off]
					mesh = Better.build(arrays, {})
					break
		var box := mesh.get_aabb()
		var size := 1.7 / maxf(box.size.length() * 0.86, 0.01)
		var node := look.put_mesh(mesh, stand)
		var middle := camera.basis * Vector3(((i % columns) - columns * 0.5 + 0.5) * 2.0, (rows * 0.5 - 0.5 - i / columns) * 2.0, 0) + Vector3(0, 40, 0)
		node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), middle) * Transform3D(Basis.IDENTITY, -box.get_center())
		if also != null and also.get_surface_count() > 0:
			look.put_mesh(also, stand).transform = node.transform
	look.light_scene(hour, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()
