extends "res://tests/shot.gd"
## What the fullest garden there can be costs to draw: a home after sixty days with every extra square laid, all of it
## planted. From all round, near and far, standing in two places. Prints each view and the worst.
##   xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/garden_cost.gd -- OUT [bare] [pictures] [night]

const TURNS := 10
const ZOOMS := [1.0, 0.6, 0.34]  ## As it opens, nearer, and as near as it goes.
const STANDS := {"front": Vector2i(2, 4), "middle": Vector2i(3, -2)}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://places.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "full_night" if "night" in args else "full_day")
	if "bare" not in args:
		lay_all(main)
	var began := Time.get_ticks_msec()
	main.home.join_now()
	print("joined in %d ms" % (Time.get_ticks_msec() - began))
	for i in 60:
		await process_frame
	var stage: RID = main.look.stage.get_viewport_rid()
	var worst := [0, 0]
	for stand: String in STANDS:
		main.walker.enter(STANDS[stand], main.home.tile_middle, main.open_at_home)
		for zoom: float in ZOOMS:
			for i in TURNS:
				main.hud.hush()
				main._close_for = 0.0  # Nor what the game would have shown by itself.
				main.set_mode(main.Mode.HOME)
				main.view.recentre()
				main.view.turn = i * TAU / TURNS
				main.view.zoom = zoom
				main.view.cut()
				await process_frame
				main.home.join_now()
				main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				for k in 2:
					await process_frame
				await RenderingServer.frame_post_draw
				var name := "%s_z%d_t%d" % [stand, zoom * 100, i * 360 / TURNS]
				var cost := [0, 0]
				var each := ""
				for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					var draws := RenderingServer.viewport_get_render_info(stage, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
					var corners := RenderingServer.viewport_get_render_info(stage, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
					each += " %6d" % corners
				cost = [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))]
				print("VIEW %-18s %4d %7d  seen, shadow:%s" % [name, cost[0], cost[1], each])
				worst = [maxi(worst[0], cost[0]), maxi(worst[1], cost[1])]
				if "pictures" in args:
					root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
				main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("WORST %d draws, %d triangles" % worst)
	quit()
