extends "res://tests/shot.gd"
## What each place costs to draw and to run: separate drawings, triangles, and milliseconds of script a frame.
## Pictures here are drawn in software, so frame times only mean something side by side. Add "full" to an iPhone's own
## renderer with --rendering-driver vulkan --rendering-method mobile. "crabs" in a name adds seven small crabs, and
## "who" as the first name lists what is in view, dearest first.
## xvfb-run godot --path game --rendering-driver vulkan -s res://tests/perf.gd -- [who] NAME...

const CRABS := ["garden", "teacup", "berry", "reed", "musicbox", "lantern_keeper", "barnacle"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var who := "who" in args
	OS.low_processor_usage_mode_sleep_usec = 1  # Without a screen the game would otherwise wait between frames.
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://perf.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	for shot: String in args:
		if shot == "who":
			continue
		await _set_up(main, shot)
		if "crabs" in shot.split("_") and ResourceLoader.exists("res://tests/crab_film.gd"):
			load("res://tests/crab_film.gd").fill(main, CRABS)
		main.hud.hush()
		var t0 := Time.get_ticks_msec()
		var n := 0
		while Time.get_ticks_msec() - t0 < 4000 or n < 40:  # Things standing still get joined into one.
			await process_frame
			n += 1
		var began := Time.get_ticks_usec()
		var count := 20 if DisplayServer.get_name() != "headless" else 300
		for i in count:
			await process_frame
		var each := (Time.get_ticks_usec() - began) / 1000.0 / count
		if DisplayServer.get_name() == "headless":
			print("%-26s %s" % [shot, await _script_time(main)])
			continue
		print("%-26s %6.2f ms  %4d draws  %4dk triangles" % [shot, each, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		if who:
			_list(main)
	quit()


## With nothing drawn, a frame is all script: the usual one, the slowest in a hundred, and the slowest while a thing is
## put down, which joins its group up again.
func _script_time(main: Node) -> String:
	var took: Array[float] = []
	var stirred: Array[float] = []
	for i in 900:
		if i == 600 and main.shore == null:
			main.home.pop(main.home.things.keys()[3])
		var from := Time.get_ticks_usec()
		await process_frame
		(took if i < 600 else stirred).append((Time.get_ticks_usec() - from) / 1000.0)
	took.sort()
	stirred.sort()
	return "%5.2f ms usually, %5.2f ms one frame in 100, %5.2f ms at worst, %5.2f ms after a change" % [took[300], took[594], took[599], stirred[-1]]


func _list(main: Node) -> void:
	var eye: Camera3D = main.view
	var planes := eye.get_frustum()
	var groups := {}
	for node: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not node.is_visible_in_tree() or node.layers == 0:
			continue
		var box: AABB = node.global_transform * node.get_aabb()
		var seen := true
		for plane in planes:
			seen = seen and box.intersects_plane(plane) or not plane.is_point_over(box.get_center()) and seen
		var mesh: Mesh = node.mesh if node is MeshInstance3D else (node.multimesh.mesh if node is MultiMeshInstance3D else null)
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var many: int = node.multimesh.instance_count if node is MultiMeshInstance3D else 1
		var casts := node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and node.layers & 1
		if not seen and not casts:
			continue
		var at: Node = node
		var path := []
		while at != main and at != null:
			var called := "%s" % (at.get_script().get_global_name() if at.get_script() else "")
			if called != "":
				path.push_front(called)
			at = at.get_parent()
		var key := ">".join(path) + ("" if seen else " (out of view)")
		var g: Array = groups.get(key, [0, 0, 0])
		g[0] += 1
		g[1] += int(casts)
		g[2] += (many * mesh.surface_get_array_index_len(0) / 3 if mesh is ArrayMesh else 0)
		groups[key] = g
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return groups[a][0] + groups[a][1] > groups[b][0] + groups[b][1])
	for key: String in keys:
		print("    %3d things, %3d with shadows, %6d triangles  %s" % [groups[key][0], groups[key][1], groups[key][2], key])
