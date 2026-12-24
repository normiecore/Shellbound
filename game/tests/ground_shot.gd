extends "res://tests/shot.gd"
## Pictures of drawn ground and of the Build tray, for looking at: OUT NAME... where a name is ground, button, tray, drawing, remove or animals.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://ground_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "home_day")
	var sim: Sim = main.sim
	sim.state.bag.materials = {"driftwood": 14, "stone": 12, "fibre": 22}
	if "lawnly" not in args:
		for one: Array in [["sand", [[5, 3], [5, 4], [5, 5], [6, 3], [6, 4], [6, 5], [7, 4]]], ["stone", [[3, 2], [3, 3], [3, 4]]], ["moss", [[0, 0], [1, 0], [0, 1]]], ["soil", [[6, 0], [6, 1]]], ["boards", [[1, 3], [2, 3], [7, 0]]], ["grass", [[7, 1], [7, 2], [6, 2]]]]:
			for t: Array in one[1]:
				Groundwork.change(sim, one[0], Vector2i(t[0], t[1]), main.clock.now() - 9000.0)
	if "animals" in args:
		for at: Array in [[2, 5], [3, 5], [4, 5], [4, 4], [2, 4], [3, 4], [2, 3], [1, 5], [1, 4]]:  # Out of the way.
			for thing: Dictionary in sim.state.home.items.duplicate() + sim.state.home.plants.duplicate():
				if sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))).has(Vector2i(at[0], at[1])) and sim.content.objects.has(thing.id) and not Groundwork.is_surface(thing.id):
					sim.state.home.items.erase(thing)
				elif sim.content.plants.has(thing.id) and Sim.tile_of(thing) == Vector2i(at[0], at[1]):
					sim.state.home.plants.erase(thing)  # A pond, and somebody for each piece of ground.
		sim.state.bag.materials.stone = 40
		for t: Array in [[2, 5], [3, 5], [4, 5], [4, 4], [2, 4], [3, 4], [2, 3], [5, 2]]:
			Groundwork.change(sim, "water" if t[0] < 5 else "sand", Vector2i(t[0], t[1]), main.clock.now() - 9000.0)
		for i in 24:  # The lawn above, in four parts.
			for what: String in [["moss", "soil", "stone", "moss"][i / 6]]:
				Groundwork.change(sim, what, Vector2i(i / 3, -4 + i % 3), main.clock.now() - 9000.0)
	sim.state.bag.materials = {"driftwood": 14, "stone": 12, "fibre": 22}
	main.home.refresh()
	main.light_override = "day"
	for name: String in Array(args.slice(1)).filter(func(n: String) -> bool: return n != "dusk"):
		main.build.close()
		main.view.recentre()
		main.hud.hush()
		main.build.what = "sand"
		if name != "ground" and name != "button" and name != "lawnly":
			main.build.open()
		await _wait(40)
		if name in ["drawing", "remove"]:
			main.build._choose("moss" if name == "drawing" else Groundwork.REMOVE)
			var way := [Vector2i(5, 2), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0)] if name == "drawing" else [Vector2i(7, 4), Vector2i(6, 5), Vector2i(6, 4)]
			for i in way.size():
				var at: Vector2 = main.view.unproject_position(main.home.to_global(main.home.tile_middle(way[i])))
				var event: InputEvent = InputEventScreenTouch.new() if i == 0 else InputEventScreenDrag.new()
				event.index = 0
				event.position = at
				if i == 0:
					event.pressed = true
				main.build.takes(event)
				await process_frame
		if name == "animals":
			main.build.close()
			main.light_override = "dusk" if "dusk" in args else "day"
			await _wait(20)
			main.wildlife._came.clear()
			main.wildlife._patches = {"none": []}
			main.wildlife._laid = 0
			await _wait(150)
			print(main.wildlife.at_home.ones.map(func(o: Critters.One) -> Array: return [o.id, o.on, o.tile]))
		await _wait(12)
		main.hud.hush()
		main.hud._fps.visible = false
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await _wait(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
		print("DREW %s %d draws %d triangles" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		main.build._drop_stroke()
		main.build._finger = -1
	main.save_file.erase()
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
