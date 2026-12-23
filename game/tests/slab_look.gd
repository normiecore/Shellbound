extends SceneTree
## Lays 8 m of ground in each stuff, seen as in play. -s res://tests/slab_look.gd -- OUT.png NAME...
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var names := args.slice(1)
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var view := SubViewport.new()
	view.size = Vector2i(800 * names.size(), 700)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_2X
	view.own_world_3d = true
	root.add_child(view)
	var stand := Node3D.new()
	view.add_child(stand)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-3, 4, 1.6), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.0
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 60, 40), Vector3(0, 40, 0))
	var env := Look.environment()
	camera.environment = env
	var shown: Dictionary = load("res://tests/stuff_sheet.gd").SHOWN
	for i in names.size():
		var m := MeshKit.new(3)
		m.stuff = names[i]
		var x := (i - names.size() * 0.5 + 0.5) * 8.0
		if names[i] in ["rock", "stone", "ice"]:
			m.surf(8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 7.8 + x, 5.0 - v * 10.0, sin(u * 5.0) * 0.6), Color(shown[names[i]]), false, false)
		else:
			m.ground = 0.0
			m.box(Vector3(x, 0, 0), Vector3(7.8, 0.2, 18.0), Color(shown[names[i]]), Vector3.ZERO, 0.0)
		look.put_mesh(m.mesh(), stand).position.y = 40.0
	look.light_scene(12.0, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()
