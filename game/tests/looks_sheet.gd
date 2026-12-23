extends SceneTree
## Heads side by side, for looking at: one row for each way of wearing hair, one column for each way of looking at it.
## Run it as tests/studio.gd is run, with -- OUT.png [STYLES] [COLUMNS], both with commas between.
## A column is DEGREES[:HAT[:NECK]], as in 25,90,180,25:rain_hat,90:straw_hat:scarf. CELL is the pixels of one picture, WIDE its
## metres, and SHADE, SKIN, EYES and EXTRAS dress everybody alike. MIX=1 gives each row a shade and a skin of its own.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var styles := args[1].split(",") if args.size() > 1 and args[1] != "" else PackedStringArray(HeadModels.STYLES)
	var columns := args[2].split(",") if args.size() > 2 else PackedStringArray(["20", "90", "180", "20:rain_hat", "90:rain_hat"])
	var cell := int(_env("CELL", "220"))
	var wide := _env("WIDE", "1.15").to_float()
	var look := Look.new()
	root.add_child(look)
	look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var view := SubViewport.new()
	view.size = Vector2i(columns.size(), styles.size()) * cell
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2.2, 4.2, 3.0), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = styles.size() * wide
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 41.6, 12), Vector3(0, 40, 0))
	camera.environment = Look.environment()
	camera.environment.background_color = Color("9fb6b8")
	for row in styles.size():
		for i in columns.size():
			var how := columns[i].split(":")
			var p := PersonModel.new()
			view.add_child(p)
			p.build(look)
			p.looks = {"hair": styles[row], "shade": _env("SHADE", "chestnut"), "skin": int(_env("SKIN", "0")), "eyes": _env("EYES", "dark"), "extras": Array(_env("EXTRAS", "").split(",", false))}
			if OS.has_environment("MIX"):
				p.looks.merge({"shade": HeadModels.SHADES.keys()[row % HeadModels.SHADES.size()], "skin": (row * 3) % HeadModels.SKINS.size(), "eyes": HeadModels.EYES.keys()[row % 5]}, true)
			var worn := {"body": {"id": "striped_shirt" if row % 2 else "yellow_coat", "dye": ""}}
			if how.size() > 1 and how[1] != "":
				worn.head = {"id": how[1], "dye": ""}
			if how.size() > 2:
				worn.neck = {"id": how[2], "dye": ""}
			p.dress(worn)
			p._glance_t = 99.0
			p.step(0.05, false)
			p.rotation.y = deg_to_rad(how[0].to_float())
			p.position = Vector3(0, 40, 0) + camera.basis * Vector3(i - columns.size() * 0.5 + 0.5, styles.size() * 0.5 - 0.5 - row, 0) * wide - Vector3(0, _env("MIDDLE", "1.24").to_float(), 0)
	look.light_scene(12.0, camera, 6.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	RenderingServer.global_shader_parameter_set("g_sun", Vector3(-2.2, 4.2, 3.0).normalized())
	for n in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()


static func _env(what: String, usual: String) -> String:
	return OS.get_environment(what) if OS.has_environment(what) else usual
