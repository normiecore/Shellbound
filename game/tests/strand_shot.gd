extends "res://tests/faults.gd"
## Pictures of the neighbours along the water, in the iPhone's renderer as in scripts/places.py:
##   ... -s res://tests/strand_shot.gd -- OUT NAME...     NAME is row, talk, keith, turtle, tracks, line, peg, step, bun, night or night_start


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://strand.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var shot: GDScript = load("res://tests/shot.gd")
	shot.furnish(main)
	main.cover.visible = false
	main.crabs.close_book()
	main.set_mode(main.Mode.HOME)
	sim = main.sim
	sim.state.visit.number = 20
	Hoard.of(sim).pegs = 3
	for name_: String in args.slice(1):
		var place: String = {"night": "long_sand", "night_start": "long_sand", "turtle": "long_sand", "tracks": "long_sand", "step": "washing_cove", "line": "home", "peg": "home"}.get(name_, "river_mouth")
		main.light_override = "night" if name_ in ["turtle", "night", "night_start"] else "dawn" if name_ == "tracks" else "day"
		if name_ == "talk":
			Named._kept(sim, "button").told["wants"] = 5.0
			Named._kept(sim, "button").told["met"] = 5.0
		if place != "home":
			sim.state.crab.place = place
			Hoard.of(sim).visit = 20
			if name_ == "step":
				for each: Dictionary in Named.chapters("sid"):
					if each.id == "stops":
						break
					Named._kept(sim, "sid").told[each.id] = 5.0
				Named._kept(sim, "doris").told["hers"] = 5.0
			if name_ in ["night", "night_start"]:  # With TEST_CLOCK at night.
				for id: String in StrandNight.STANDS.keys() + ["agnes"]:
					for each: Dictionary in Named.chapters(id):
						if each.id == "night":
							break
						Named._kept(sim, id).told[each.id] = 5.0
			if name_ == "bun":
				Named._kept(sim, "sid").told["back"] = 5.0
			if place == "long_sand":
				while not TurtleNights.is_hers(sim, TurtleNights.night_of(main.clock.now())):
					sim.state.save_id = str(sim.state.save_id) + "x"
			var pose: Array = main.crab_pose()
			main.crab.jump_to(pose[0], pose[1])
			main.whereabouts.begin()
			main.ashore.go_down()
			while main.mode != main.Mode.SHORE:
				await process_frame
			main.walker.enter({"keith": Vector2i(12, 9), "step": Vector2i(6, 8), "turtle": Vector2i(11, 11), "tracks": Vector2i(12, 10), "row": Vector2i(3, 12)}.get(name_, Vector2i(3, 11)), main.shore.at, main.shore.can_walk)
		else:
			for id: String in Named.all():
				Named._kept(sim, id).told["met"] = 5.0
				Named._kept(sim, id).told["rude"] = 5.0
			Hoard.of(sim).visit = 0
			main.home.refresh()
			main.whereabouts.begin()
			if name_ == "peg":
				await frames(int(OS.get_environment("PEG_FRAMES")) if OS.has_environment("PEG_FRAMES") else 80)
		await frames(260 if name_ == "turtle" else 40)
		var who: String = {"row": "", "talk": "sid", "keith": "keith", "turtle": "agnes", "night": "agnes", "step": "sid"}.get(name_, "")
		if who != "":
			main.whereabouts.talk(who)
			await frames(45)
			if name_ == "night":
				for each: Dictionary in Named.chapters("agnes"):
					if each.id == "night":
						main.neighbours._tell("agnes", main.neighbours.node_of("agnes"), each)
						for i in 3:
							await frames(60)
							main.shore.extras.night.step_on(i + 1)
				await frames(30)
		elif name_ in ["row", "tracks", "bun"]:
			main.close.talk(main.shore.extras["tracks" if name_ == "tracks" else "row"], "It", ["~ ..."])
			await frames(45)
		main.nipper._queue.clear()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name_])
		print("SHOT %s %d draws %d triangles" % [name_, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		main.hud.close()
		if main.shore:
			main.ashore.leave_now()
			main.set_mode(main.Mode.HOME)
	quit()


func frames(n: int) -> void:
	for i in n:
		await process_frame
