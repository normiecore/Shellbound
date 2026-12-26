extends "res://tests/shot.gd"
func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://hp.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var only := OS.get_environment("ONLY")
	for each: Array in [["caves_ashore_day", {"norris": "sounding_caves", "pearl": "sounding_caves"}, [["norris", Vector2i(3, 12)], ["pearl", Vector2i(4, 6)]]],
		["pool_near_day", {"walter": "green_pool", "pearl": "green_pool", "monty": "green_pool", "button": "green_pool"}, [["walter", Vector2i(12, 0)], ["monty", Vector2i(5, -1)], ["button", Vector2i(13, -4)]]],
		["dunes_3_family_day", {"marram": "dunes", "nettle": "dunes"}, [["marram", Vector2i(9, -8)]]],
		["middle_day", {"doris": "middle"}, [["doris", Vector2i(11, -23)]]],
		["beach_ashore_day", {"agnes": "long_sand"}, [["agnes", Vector2i(12, 11)]]],
		["river_ashore_day", {"sid": "river_mouth"}, [["sid", Vector2i(5, 11)]]],
		["caves_berg_ashore_day", {"ingrid": "ice"}, [["ingrid", Vector2i(-2, 14)]]]]:
		if only != "" and not each[0].begins_with(only):
			continue
		if main.mode == main.Mode.SHORE:
			main.ashore.leave_now()
			await create_timer(0.5).timeout
		await _set_up(main, each[0])
		for who: String in each[1]:
			main.sim.state.brought[who] = {"id": Brought.all()[who].plant, "place": each[1][who], "given_utc": 1.0, "heard": true}
		for p: Shore in main.shore.parts():
			BroughtPlants.show(p, main.sim)
		for v: Array in each[2]:
			main.walker.enter(v[1], main.shore.at, main.shore.can_walk)
			for i in 45: await process_frame
			main.hud.hush()
			for i in 8: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/br_%s_%s.png" % [out, each[0].get_slice("_", 0) + ("b" if "berg" in each[0] else ""), v[0]])
	quit()
