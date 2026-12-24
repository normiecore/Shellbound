extends SceneTree
## Draws every kind of small crab in every age and form on one sheet, for looking at. In the iPhone's own renderer:
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 390x844 -s res://tests/crab_sheet.gd -- OUT.png [HOUR] [GLAZE or all] [KIND...]
## A KIND may have clothes on: biscuit+straw_hat+bow


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var hour := args[1].to_float() if args.size() > 1 else 12.0
	var glazes: Array = [0, 1, 2] if args.size() > 2 and args[2] == "all" else [args[2].to_int() if args.size() > 2 else 0]
	var look := Look.new()
	root.add_child(look)
	var forms := [["little", ""], ["grown", ""], ["grand", "smooth"], ["grand", "ridged"]]
	var kinds: Array = Array(args.slice(3)) if args.size() > 3 else SmallCrabModels.KINDS.keys()
	var most := 0
	var view := SubViewport.new()
	var columns := 8 if glazes.size() == 1 else 12
	var rows := ceili(kinds.size() * forms.size() * glazes.size() / float(columns))
	view.size = Vector2i(columns, rows) * (190 if kinds.size() > 4 else 260)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	var stand := Node3D.new()
	view.add_child(stand)
	var i := 0
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows * 1.15
	view.add_child(camera)
	camera.look_at_from_position(Vector3(4.0, 5.5, 10.0) * 2.0 + Vector3(0, 40, 0), Vector3(0, 40, 0))
	var env := Look.environment()
	env.background_color = Color("8fb161")
	camera.environment = env
	for wearer: String in kinds:
		var kind := wearer.get_slice("+", 0)
		var worn := {}
		for on: String in wearer.split("+").slice(1):
			worn[Wardrobe.about(on).slot] = {"id": on, "dye": ""}
		for glaze: int in glazes:
			for f: Array in forms:
				var mesh := SmallCrabModels.get_mesh(kind, f[0], f[1], glaze, "all", Color("f3a0b4"), [], worn)
				var tris := mesh.surface_get_array_index_len(0) / 3
				most = maxi(most, tris)
				if tris > 1600:
					print("%s %s %s has %d triangles" % [kind, f[0], f[1], tris])
				var node := look.put_mesh(mesh, stand)
				node.scale = Vector3.ONE * SmallCrabModels.size_of(f[0])
				node.position = camera.basis * (Vector3((i % columns) - columns * 0.5 + 0.5, rows * 0.5 - 0.75 - i / columns, 0) * 1.15)
				node.position.y += 40.0
				i += 1
	look.light_scene(hour, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	print("%d drawn, at most %d triangles" % [i, most])
	quit()
