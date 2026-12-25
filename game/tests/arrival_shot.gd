extends "res://tests/shot.gd"
## Pictures of something new to do as it arrives, and of the line it goes to.
##   godot --path game --fixed-fps 15 -s res://tests/arrival_shot.gd -- FOLDER


func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://arrival_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "beach_ashore_x8y9_day")
	main.sim.state.visit.number = 3
	main.sim.state.secrets = ["s_teapot"]
	main.hud.hush()
	var take := func(name: String) -> void:
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var row := func() -> int: return main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.id == "prints")
	for i in 400:
		if row.call() >= 0:
			main.nipper._pick = row.call()
			main.nipper.idea = main.nipper._all[main.nipper._pick]
			main.nipper._since = 0.0
			main.nipper.show_line()
		await process_frame
		if main.arrivals.is_showing():
			break
	for name: Array in [["1_comes", 4], ["2_reads", 16], ["3_goes", 40]]:
		while main.arrivals.is_showing() and main.arrivals.sign._t * 15.0 < name[1]:
			await process_frame
		await take.call(name[0])
	for i in 45:
		await process_frame
	await take.call("4_line")
	main.nipper.choose(main.nipper.key_now())
	for i in 18:
		await process_frame
	await take.call("5_walks")
	quit()
