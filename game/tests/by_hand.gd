extends SceneTree
## Plays the game from the command line, one touch at a time, to try it the way someone with only the screen would.
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy -s res://tests/by_hand.gd -- FOLDER
## Reads commands from FOLDER/in (made if missing), one per line, answers in FOLDER/out and saves pictures in FOLDER.
##   tap X Y | hold X Y X2 Y2 (carry) | drag X Y X2 Y2 | pinch in|out | slide X Y (two fingers) | wait S | shot NAME
##   gather N (touch the nearest N things lying about) | where (what stands where on screen)
##   leave HOURS (close, come back later) | evening HOUR (come back when it is next that time) | text (what is written on screen)
## The home is kept in user://by_hand.json. NEW=1 starts afresh, HOUR=19.5 moves the clock on to that time.

var main: Node
var folder := ""
var _read := 0
var _ahead := 0.0
var _heard := ""
var _log: FileAccess


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	_log = FileAccess.open(folder + "/out", FileAccess.WRITE)
	if FileAccess.file_exists(folder + "/in"):
		_read = FileAccess.get_file_as_string(folder + "/in").count("\n")
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.max_fps = 0
	if OS.has_environment("HOUR"):
		_ahead = fposmod(float(OS.get_environment("HOUR")) - GameClock.new().local_hour(), 24.0) * 3600.0
	await open(OS.has_environment("NEW"))
	tell("ready")
	while true:
		var lines := FileAccess.get_file_as_string(folder + "/in").split("\n") if FileAccess.file_exists(folder + "/in") else PackedStringArray()
		while _read < lines.size() - 1:
			var line := lines[_read].strip_edges()
			_read += 1
			if line == "quit":
				main.save()
				tell("bye")
				quit()
				return
			if line != "":
				await obey(line.split(" ", false))
				tell("> " + line)
		await quiet(0.02)


func open(fresh := false) -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://by_hand.json")
	if fresh:
		main.save_file.erase()
	else:
		var kept: Dictionary = main.save_file.read()
		if not kept.is_empty() and _ahead > 0.0:
			kept.test_skip_seconds = _ahead
			main.save_file.write(kept)
	root.add_child(main)
	while main.mode == main.Mode.LOADING or main._page > 0.05:
		await process_frame
	await quiet(1.0)


func obey(w: PackedStringArray) -> void:
	var n: Array = Array(w.slice(1)).map(func(s: String) -> float: return float(s))
	match w[0]:
		"tap":
			touch(Vector2(n[0], n[1]), true)
			await process_frame
			touch(Vector2(n[0], n[1]), false)
			await quiet(0.4)
		"hold", "drag":
			var a := Vector2(n[0], n[1])
			var b := Vector2(n[2], n[3])
			touch(a, true)
			if w[0] == "hold":
				await quiet(0.8)
			for i in 14:
				await quiet(0.04)
				slide_to(a.lerp(b, (i + 1) / 14.0), a.lerp(b, i / 14.0))
			if w[0] == "hold":
				await quiet(0.6)
				if w.size() > 5:
					await shot(w[5])
			touch(b, false)
			await quiet(0.5)
		"pinch", "slide":
			var a := Vector2(150, 420)
			var b := Vector2(240, 420)
			var c := Vector2(80, 420)
			var d := Vector2(310, 420)
			if w[0] == "slide":
				c = a + Vector2(n[0], n[1])
				d = b + Vector2(n[0], n[1])
			elif w[1] == "in":  # Fingers together: further away.
				var keep := [a, b]
				a = c
				b = d
				c = keep[0]
				d = keep[1]
			touch(a, true, 0)
			await quiet(0.04)
			touch(b, true, 1)
			for i in 12:
				await quiet(0.04)
				slide_to(a.lerp(c, (i + 1) / 12.0), a.lerp(c, i / 12.0), 0)
				slide_to(b.lerp(d, (i + 1) / 12.0), b.lerp(d, i / 12.0), 1)
			touch(d, false, 1)
			await process_frame
			touch(c, false, 0)
			await quiet(0.5)
		"wait":
			await quiet(n[0])
		"shot":
			await shot(w[1])
		"text":
			tell(text())
		"where":
			tell(where())
		"gather":
			for i in int(n[0]):
				await gather()
		"leave", "evening":
			_ahead = main.clock.skipped + 3600.0 * (n[0] if w[0] == "leave" else fposmod(n[0] - main.clock.local_hour(), 24.0))
			main.save()
			main.free()
			await open()


## Lets time pass without drawing, faster than real time where the machine can.
func quiet(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 8.0 if seconds > 1.0 else 1.0
	var left := seconds

	while left > 0.0:
		await process_frame
		var dt := minf(root.get_process_delta_time(), 0.1)
		left -= dt
		if main:
			main.clock.skipped += dt * (1.0 - 1.0 / Engine.time_scale)
			var said: String = main.hud.toast_text()
			if said != "" and said != _heard:
				tell("   says: " + said)
			_heard = said if said != "" else _heard
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true


func shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, what])


func text() -> String:
	var out := []
	for node in main.hud.find_children("*", "Control", true, false):
		if node.is_visible_in_tree() and (node is Label or node is Button) and node.text != "":
			var r: Rect2 = node.get_global_rect()
			out.append("   %s \"%s\" at %d,%d" % ["button" if node is Button else "words", node.text, r.get_center().x, r.get_center().y])
	return "\n".join(out)


## Touches the nearest thing lying about, sliding the view to it first when it is out of sight.
func gather() -> void:
	if main.shore == null:
		return
	var area: Shore = main.ashore.part()
	var spots: Array = main.sim.state.places[area.place].spots
	var best := -1
	var near := INF
	for i in spots.size():
		var gap := Vector2(area.pickup_tile(i) - main.walker.tile).length()
		if not spots[i].taken and gap < near:
			near = gap
			best = i
	if best < 0:
		tell("   nothing left")
		return
	var at := func() -> Vector2: return main.view.unproject_position(area.pickup_nodes[best].global_position)
	if not Rect2(20, 90, 350, 620).has_point(at.call()):
		main.turn_towards(area.pickup_nodes[best].global_position)
		await quiet(1.5)
	var kind: String = spots[best].kind
	await obey(PackedStringArray(["tap", str(at.call().x), str(at.call().y)]))
	await quiet(4.0)
	tell("   %s at %s: %s" % [kind, at.call().round(), "got it" if spots[best].taken else "NOT TAKEN"])


func where() -> String:
	var out := []
	for uid: int in main.home.things:
		var thing: Dictionary = main.sim.by_uid(uid)
		if not thing.is_empty():
			out.append("   %s %s" % [thing.id, main.view.unproject_position(main.home.things[uid].global_position + Vector3(0, 0.3, 0)).round()])
	return "\n".join(out)


func tell(what: String) -> void:
	_log.store_line(what)
	_log.flush()


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger + 5
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func slide_to(at: Vector2, from: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger + 5
	e.position = root.get_final_transform() * at
	e.relative = root.get_final_transform().basis_xform(at - from)
	Input.parse_input_event(e)
	Input.flush_buffered_events()
