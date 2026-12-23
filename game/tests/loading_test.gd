extends SceneTree
## The picture shown while the game starts keeps moving while the game is built behind it, and the game that comes out is
## the same one. Here it stops at every breath, which is the hardest on whatever is only half built.
## godot --headless --path game --fixed-fps 160 -s res://tests/loading_test.gd

var _failed := 0


func _initialize() -> void:
	Cover.work = Cover.WORK
	var plain := await _start({})
	var all := _count(plain.main)
	check(plain.frames < 10, "without a screen nothing waits")
	var kept: Dictionary = plain.main.sim.state.duplicate(true)
	plain.main.queue_free()
	await process_frame
	Cover.work = 0

	var first := await _start({})
	check(first.frames > 40, "%d frames while it is built" % first.frames)
	check(first.moved > 0.9 and first.blinked, "the sea moves and the crab blinks")
	check(first.held, "the game waits until all of it is there")
	check(_count(first.main) == all, "the same home and island: %d parts, not %d" % [_count(first.main), all])
	check(not first.main.look.covered and first.main.can_process(), "then it goes on")
	check(Cover._building == null, "and nothing waits any more")
	for i in 400:
		await process_frame
	check(not first.main.cover.visible and first.main.cover._picture.material == null, "the picture fades and lets go of its layers")
	first.main.cover.put_back()
	first.main.cover.lift()
	for i in 400:
		await process_frame
	check(not first.main.cover.visible, "and does so again for another home")
	first.main.queue_free()
	await process_frame

	kept.options = {"still": true}
	var calm := await _start(kept)
	check(calm.moved == 0.0 and calm.blinked, "with less movement it only blinks")
	calm.main.queue_free()
	await process_frame
	print("loading_test: %s" % ("all well" if _failed == 0 else "%d failed" % _failed))
	quit(1 if _failed else 0)


func _start(home: Dictionary) -> Dictionary:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)  # The same luck each time.
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://loading_test.json")
	main.save_file.erase()
	if not home.is_empty():
		main.save_file.write(home)
	root.add_child(main)
	var out := {"main": main, "frames": 0, "moved": 0.0, "blinked": false, "held": true}
	while main.mode == main.Mode.LOADING:
		await process_frame
		out.frames += 1
		if main.mode == main.Mode.LOADING and main.cover._paint:
			out.moved = maxf(out.moved, main.cover._paint.get_shader_parameter("move"))
			out.blinked = out.blinked or main.cover._paint.get_shader_parameter("lids") > 1.0
			out.held = out.held and not main.can_process()
	for i in 3:  # What lies on the beach is put out in the first frame of play.
		await process_frame
	return out


func _count(main: Node) -> int:
	return main.island.find_children("*", "", true, false).size() + main.crab.find_children("*", "", true, false).size() \
			+ main.ashore.shores.values().reduce(func(sum: int, shore: Node) -> int: return sum + shore.find_children("*", "", true, false).size(), 0)


func check(good: bool, what: String) -> void:
	print(("  ok  " if good else "FAILED ") + what)
	_failed += int(not good)
