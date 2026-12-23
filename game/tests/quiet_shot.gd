extends SceneTree
## Pictures of what someone sees while resting, for looking at during development.
## godot --path game -s res://tests/quiet_shot.gd -- OUT_FOLDER NAME...
## A name is WHERE_VIEW_LIGHT: seat, front, crab, garden (all three terraces) or shore (long_sand unless AT says), then a
## view from play/quiet_views.gd or "first", then dawn, day, dusk or night. "ui" leaves the words and buttons there.


var main: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://quiet_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var shot: Object = load("res://tests/shot.gd") as GDScript
	shot.furnish(main)
	main.home.refresh()
	main.home.show_animals()
	main.person.action = ""
	main.crab.drowsy = false
	main.sim.mark_seen("rested")
	main.cover.visible = false
	var built := false
	for name: String in args.slice(1):
		var parts := name.split("_")
		main.quiet.wake(false)
		main.travel.leave()
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		main.light_override = parts[2] if parts.size() > 2 else "day"
		main._page = 0.0
		if parts[0] == "garden" and not built:
			built = true
			shot._build(main, PackedStringArray(["built"]))
		match parts[0]:
			"seat", "garden":
				var benches: Array = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == (OS.get_environment("SEAT") if OS.has_environment("SEAT") else "bench"))
				main.uses.sit(benches[0])
				await _until(func() -> bool: return main.walker.is_seated() and not main.walker.is_walking())
			"front":
				main.travel.go()
				await _until(func() -> bool: return main.travel.seated)
				main.travel._sweep = 0.0
			"crab":
				main.set_mode(main.Mode.LOOKING)
			"shore":
				main.sim.state.crab.place = OS.get_environment("AT") if OS.has_environment("AT") else "long_sand"
				var pose: Array = main.crab_pose()
				main.crab.jump_to(pose[0], pose[1])
				await process_frame
				main.ashore.go_down()
				await _until(func() -> bool: return main.mode == main.Mode.SHORE)
				main.uses.sit_here(0.0)
		await create_timer(1.2).timeout
		main.hud.hush()
		main.view.cut()
		main.quiet._settle()
		if parts[1] != "first":
			main.quiet.views._measure()
			var view: Dictionary = main.quiet.views.make(parts[1])
			if view.is_empty():
				print(name, ": no such view from here")
				continue
			main.quiet._show(view, true)
		if main.quiet._view.is_empty():
			print(name, ": no view at all from here")
			continue
		main.quiet._left = 999.0
		main.quiet.words_gone = 0.0 if parts.has("ui") else 1.0
		main.quiet._for = 30.0
		main.travel.untouched = 30.0
		main.view.pace = 30.0
		for i in 40:
			main.view.pace = 30.0
			await process_frame
		var c: Vector3 = root.get_camera_3d().global_position
		var near := INF
		for part: MeshInstance3D in main.crab.limbs():
			var q: Vector3 = part.global_transform.affine_inverse() * c
			var box := part.get_aabb()
			near = minf(near, q.distance_to(q.clamp(box.position, box.end)))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
		print("%s: yaw %.2f pitch %.2f distance %.1f, %d draws, %dk triangles, %.1f m from the nearest limb" % [name, main.quiet._view.yaw, main.quiet._view.pitch, main.quiet._view.distance,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, near])
	quit()


## Nothing is drawn meanwhile, which is most of the time a picture takes.
func _until(done: Callable) -> void:
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 6.0
	for i in 6000:
		if done.call():
			break
		if i == 5999:
			print("gave up waiting")
		await process_frame
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true
