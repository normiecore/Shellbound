extends SceneTree
## Draws pots shaped in different ways on one sheet, for looking at. Run like things_sheet.gd: -- OUT.png [flowers]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var look := Look.new()
	root.add_child(look)
	var pots := []
	var shape := func(pushes: Array) -> Array:
		var rings := Pottery.lump()
		for p: Array in pushes:
			for i in 12:
				rings = Pottery.push(rings, p[0], p[1] / 12.0, p[2] / 12.0)
		return rings
	var bottle: Array = shape.call([[7, 0.20, -0.07], [6, 0.05, -0.05], [2, 0.03, 0.06]])
	var bowl: Array = shape.call([[7, -0.04, 0.08], [0, 0, -0.04]])
	var jar: Array = shape.call([[4, 0.12, 0.05], [7, 0.02, -0.03]])
	var vase: Array = shape.call([[7, 0.26, 0.0], [5, 0, -0.07], [2, 0, 0.05], [7, 0, 0.05]])
	var tube: Array = shape.call([[7, 0.3, -0.05], [3, 0, -0.06]])
	if args.size() > 1 and args[1] == "flowers":
		for id: String in PotteryModels.FLOWERS:
			pots.append(PotteryModels.pot({"rings": bottle if pots.size() % 2 else tube, "glaze": ["white", "taro", "sea_spinach"][pots.size() % 3], "bands": [], "flower": id}))
	else:
		for look_of: Array in [[Pottery.lump(), "", []], [bottle, "coast_rosemary", [[0.3, "white"]]], [bowl, "pigface", [[0.85, "white"]]], [jar, "sea_daisy", [[0.62, "ginger"], [0.75, "white"]]],
				[vase, "white", [[0.35, "beach_glory"], [0.5, "pandanus"]]], [tube, "sea_spinach", []], [vase, "", [[0.3, "white"]]], [bowl, "taro", []]]:
			pots.append(PotteryModels.pot({"rings": look_of[0], "glaze": look_of[1], "bands": look_of[2]}))
	seed(4)
	while pots.size() < 16:
		var rings := Pottery.lump()
		for i in 25:
			rings = Pottery.push(rings, randf_range(0, 7), randf_range(-0.03, 0.05), randf_range(-0.05, 0.05))
		pots.append(PotteryModels.pot({"rings": rings, "glaze": Wardrobe.dyes().keys()[pots.size()], "bands": [[randf(), Wardrobe.dyes().keys()[pots.size() - 7]]]}))
	print("triangles: %d" % (pots[0].surface_get_array_index_len(0) / 3))
	var view := SubViewport.new()
	view.size = Vector2i(1200, 1200)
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
	camera.size = 4.9
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 45.0, 10.0), Vector3(0, 40, 0))
	var env := Look.environment()
	env.background_color = Color("8fb161")
	camera.environment = env
	var stand := Node3D.new()
	view.add_child(stand)
	for i in pots.size():
		look.put_mesh(pots[i], stand, camera.basis * Vector3((i % 4) * 1.1 - 1.65, 1.35 - i / 4 * 1.1, 0) + Vector3(0, 39.7, 0))
	look.light_scene(12.0, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()
