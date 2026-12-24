extends "res://tests/faults.gd"
## Pictures of the neighbours along the water, in the iPhone's renderer as in scripts/places.py:
##   ... -s res://tests/strand_shot.gd -- OUT NAME...     NAME is row, talk, keith, turtle, tracks, line or peg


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
		var place: String = {"turtle": "long_sand", "tracks": "long_sand", "line": "home", "peg": "home"}.get(name_, "river_mouth")
		main.light_override = "night" if name_ == "turtle" else "dawn" if name_ == "tracks" else "day"
		if place != "home":
			sim.state.crab.place = place
			Hoard.of(sim).visit = 20
			if place == "long_sand":
				while not TurtleNights.is_hers(sim, TurtleNights.night_of(main.clock.now())):
					sim.state.save_id = str(sim.state.save_id) + "x"
			var pose: Array = main.crab_pose()
			main.crab.jump_to(pose[0], pose[1])
			main.whereabouts.begin()
			main.ashore.go_down()
			while main.mode != main.Mode.SHORE:
				await process_frame
			main.walker.enter({"keith": Vector2i(12, 9), "turtle": Vector2i(11, 11), "tracks": Vector2i(12, 10)}.get(name_, Vector2i(3, 11)), main.shore.at, main.shore.can_walk)
		else:
			for id: String in Named.all():
				Named._kept(sim, id).told["met"] = 5.0
			Hoard.of(sim).visit = 0
			main.home.refresh()
			main.whereabouts.begin()
			if name_ == "peg":
				await frames(int(OS.get_environment("PEG_FRAMES")) if OS.has_environment("PEG_FRAMES") else 80)
		await frames(260 if name_ == "turtle" else 40)
		var who: String = {"row": "", "talk": "sid", "keith": "keith", "turtle": "agnes"}.get(name_, "")
		if who != "":
			main.whereabouts.talk(who)
			await frames(45)
		elif name_ in ["row", "tracks"]:
			main.close.talk(main.shore.extras[name_], "It", ["~ ..."])
			await frames(45)
		main.nipper._queue.clear()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name_])
		print("SHOT %s" % name_)
		main.hud.close()
		if main.shore:
			main.ashore.leave_now()
			main.set_mode(main.Mode.HOME)
	quit()


func frames(n: int) -> void:
	for i in n:
		await process_frame
