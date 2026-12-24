extends SceneTree
## While the player rests, the world moves and is drawn less often, no time is lost, and a wake is felt at once.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://rest_test.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var bad := 0
	for step: int in [0, 1, 2, 0]:
		main.look.rest(step)
		await process_frame
		var from: float = main._time
		var moved := 0
		var before: float = from
		for i in 60:
			await process_frame
			moved += int(main._time != before)
			before = main._time
		var want: int = [60, 30, 20][step]
		if absi(moved - want) > 1:
			bad += 1
			print("At rest %d the world moved in %d of 60 frames, not %d" % [step, moved, want])
		if absf(before - from - 60.0 * root.get_process_delta_time()) > 3.1 * root.get_process_delta_time():
			bad += 1
			print("At rest %d the world's clock went %.3f s in %.3f s" % [step, before - from, 60.0 * root.get_process_delta_time()])
	if main.look.stage.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		bad += 1
		print("The picture did not wake up")
	main.crabs.open_book()
	for step: int in [0, 2, 0]:
		main.look.rest(step)
		for i in 12:
			await process_frame
			if main.look.stage.render_target_update_mode != SubViewport.UPDATE_DISABLED:
				bad += 1
				print("At rest %d the world was drawn behind the crab book" % step)
				break
	main.crabs.close_book()
	for i in 3:
		await process_frame
	if main.look.stage.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		bad += 1
		print("The picture did not come back after the crab book")
	bad += await _behind_pages(main)
	print("Rest test: %s" % ("fine" if bad == 0 else "%d problems" % bad))
	quit(int(bad > 0))


## Behind the satchel, Settings and a page the world is drawn less often, and never for longer than they are open.
func _behind_pages(main: Node) -> int:
	var bad := 0
	for i in 3200:  # Whatever is being told about the time away comes first.
		if not main.hud.is_open() and not main.crabs.busy():
			break
		main.hud.close()
		await process_frame
	for step: Array in [["nothing", func() -> void: pass, 60], ["the satchel", main.satchel.open.bind("", ""), 30], ["Settings", main.open_settings, 30], ["the crab book", main.crabs.open_book, 20]]:
		main.hud.close()
		step[1].call()
		for i in 160:
			await process_frame
		var moved := await _moved(main)
		if absi(moved - step[2]) > 1:
			bad += 1
			print("Behind %s the world moved in %d of 60 frames, not %d (satchel open: %s, hands busy: %s, mode %d)" % [step[0], moved, step[2], main.hud.cloth.open, main.hands.busy(), main.mode])
		if step[0] == "the satchel":
			main._touches[0] = Vector2(200, 300)
			await process_frame
			if await _moved(main) != 60:
				bad += 1
				print("With a finger on it the world was still slow")
			main._touches.clear()
		if step[0] == "the crab book":
			main.crabs.close_book()
		main.hud.close()
		for i in 3:
			await process_frame
		if await _moved(main) != 60 or main.look.stage.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			bad += 1
			print("After %s the world did not wake up" % step[0])
	return bad


func _moved(main: Node) -> int:
	var moved := 0
	for i in 60:
		var before: float = main._time
		await process_frame
		moved += int(main._time != before)
	return moved
