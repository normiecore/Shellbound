extends SceneTree
## Pictures of the stress test and what it draws at each size, with the counts.
##   xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/stress_shot.gd -- OUT [detail 20] [things 200] ...

const FOUND := {
	"version": "0.3.0 (dev)",
	"model": "iPhone16,1",
	"system": "20.1",
	"battery": 0.9,
	"battery_after": 0.78,
	"charging": false,
	"away": 0,
	"ended": "done",
	"warmed": 900,
	"now": {},
	"parts": {"detail": {"many": 40, "squares": 640, "triangles": 1590000, "draws": 163, "rate": 60, "why": "frames"}, "things": {"many": 400, "squares": 0, "triangles": 132000, "draws": 881, "rate": 60, "why": "frames"}, "garden": {"many": 60, "squares": 960, "triangles": 350000, "draws": 581, "rate": 60, "why": "frames"}},
	"warm": [[11, 960, 350000, 581, 60, 0], [240, 960, 350000, 581, 60, 1], [600, 880, 331000, 540, 60, 1]],
}  ## Made up, for the picture of a result.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var page: Node = (load("res://stress/stress_page.tscn") as PackedScene).instantiate()
	page.ticks = func() -> int: return Engine.get_process_frames() * 1000000 / 60
	root.add_child(page)
	while not page._built:
		await process_frame
	await _take(args[0] + "/first.png")
	for i in range(1, args.size() - 1, 2):
		page._begin(args[i])
		page._show_many(args[i], int(args[i + 1]))
		page._tell()
		page.part = ""  # So that it stays as it is.
		await _take("%s/%s_%s.png" % [args[0], args[i], args[i + 1]])
		var seen := []
		for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for info: int in [RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]:
				seen.append(RenderingServer.viewport_get_render_info(page._look.stage.get_viewport_rid(), kind, info))
		print("STRESS %s %s: %d triangles, %d draws in all; seen and shadow %s" % [args[i], args[i + 1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), seen])
	page.found.data = FOUND
	page.open_result()
	await _take(args[0] + "/result.png")
	quit()


func _take(path: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
