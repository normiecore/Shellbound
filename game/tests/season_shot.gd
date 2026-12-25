extends "res://tests/shot.gd"
## The same views at different times of the year. Names are those of tests/shot.gd with the day and what happens put before:
##   aug,storm:beach_ashore_day   sep,whale:look_day   jan,h19:home   (h19 is the clock's own light at 7 PM)
## xvfb-run godot --path game --rendering-driver opengl3 --fixed-fps 15 -s res://tests/season_shot.gd -- OUT_FOLDER NAME...

const DAYS := {"jan": 20.0, "mar": 75.0, "may": 135.0, "jul": 200.0, "aug": 237.0, "sep": 268.0, "nov": 318.0, "now": -1.0}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://season_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	for shot: String in args.slice(1):
		seed(7)
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var how := shot.get_slice(":", 0).split(",")
		Season.want = DAYS[how[0]]
		Weather.want = "clear"
		Weather.want_storm = false
		main.weather.show_now("clear")
		await _set_up(main, shot.get_slice(":", 1))
		main.hud.hush()
		var wait := 66
		for what in how.slice(1):
			if what.begins_with("h"):
				var hour := what.substr(1).to_float()
				main.clock.skipped += fposmod(hour - main.clock.local_hour(), 24.0) * 3600.0
				main.light_override = ""
			elif what == "storm":
				Weather.want_storm = true
				main.weather.show_now("shower")
			elif what == "whale":
				for i in 40:
					await process_frame
				var out: bool = main.pastimes.named("passing").passing("whale")
				print("whale: ", out)
				wait = 60 if not out else int(20.6 * 15.0)
				main.tides._calm = -9999.0  # Or dolphins come as well.
			else:
				main.weather.show_now(what)
		for i in wait:
			await process_frame
		for p: Dictionary in main.pastimes.named("passing")._now:
			if p.kind == "whale":  # Turned until it is in the middle.
				for i in 60:
					main.view.turn += 0.1 * signf(195.0 - main.view.unproject_position(p.at + p.go * 4.0).x) * (0.3 if i > 30 else 1.0)
					main.view.cut()
					await process_frame
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var name_ := shot.replace(":", "_").replace(",", "_")
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name_])
		print("PLACE %s %d %d" % [name_, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
