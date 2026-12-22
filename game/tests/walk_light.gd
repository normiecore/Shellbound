extends "res://tests/shot.gd"
## Walks along a line of tiles at one hour and saves a picture on each, to see what jumps between two steps. The view
## stays at one angle. A second picture of each tile, "all", has every shadow on.
## xvfb-run godot --path game --rendering-driver vulkan -s res://tests/walk_light.gd -- FOLDER SHOT TURN X,Y X,Y...


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://walk_light.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	await _set_up(main, args[1])
	for i in 40:
		await process_frame
	main.nipper.set_process(false)
	for y in range(-12, 13):
		print("%4d %s" % [y, "".join(range(-2, 20).map(func(x: int) -> String: return "." if main.shore.can_walk(Vector2i(x, y)) else " "))])
	for tile: String in args.slice(3):
		var to := Vector2i(tile.split(",")[0].to_int(), tile.split(",")[1].to_int())
		if not main.shore.can_walk(to):
			print("%s can't be walked on" % to)
			continue
		main.walker.enter(to, main.shore.at, main.shore.can_walk)
		main.hud.hush()
		for i in 50:
			main.view.turn = args[2].to_float()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d_%d.png" % [args[0], args[1], to.x, to.y])
		var cut: Array = main._shades.duplicate()
		main.set_process(false)
		main.look.set_casting(main.crab, true)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d_%d_all.png" % [args[0], args[1], to.x, to.y])
		main.set_process(true)
		main._shades = [true, true]
		print("%s shades %s, sun yaw %.2f, draws %d" % [to, cut, main._light_yaw, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
