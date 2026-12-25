extends SceneTree
## Every kind of pottery on one sheet, a jar, a bowl and a plate of each, in its own shapes, for looking at. In the iPhone's own renderer, see things_sheet.gd:
##   -s res://tests/pottery_sheet.gd -- OUT.png [id,id] [SIZE]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = Array(args[1].split(",")) if args.size() > 1 and args[1] else Wares.all().keys() + [Wares.PLAIN]
	var size := int(args[2]) if args.size() > 2 else 300
	var look := Look.new()
	root.add_child(look)
	var view := SubViewport.new()
	view.size = Vector2i(ids.size(), 3) * size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0
	view.add_child(camera)
	camera.look_at_from_position(Vector3(5, 13, 20) + Vector3(0, 40, 0), Vector3(0, 40, 0))
	var env := Look.environment()
	env.background_color = Color("8fb161")
	camera.environment = env
	for i in ids.size():
		for k in 3:
			var node := Node3D.new()
			view.add_child(node)
			var piece: bool = ids[i] in Wares.pieces()  # Name one to see it from three sides, as it lies ashore.
			var part := look.put_mesh(TideModels.find(ids[i]) if piece else PotteryModels.made(["clay_pot", "clay_bowl", "clay_plate"][k], {"rings": Pottery.form(["pot", "bowl", "plate"][k], Wares.kind_of(ids[i])), "ware": ids[i], "glaze": "taro"}), node)
			part.material_override = look.joined
			if i == 0:
				print("%d triangles" % [part.mesh.surface_get_array_index_len(0) / 3])
			if piece:
				node.rotation.y = k * 2.1
			node.scale = Vector3.ONE * 1.35
			node.position = camera.basis * Vector3(i - ids.size() * 0.5 + 0.5, 1.0 - k, 0) + Vector3(0, 40.0 - [0.24, 0.17, 0.05][k], 0)
	await process_frame
	look.light_scene(12.0, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()
