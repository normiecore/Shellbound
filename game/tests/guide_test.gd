extends "res://tests/play_test.gd"
## The guide at the top left by touch: tucked away, brought back, unrolled, and an idea picked from it. Also that every
## idea has a kind, and so a sign of its own.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	var path := "user://guide_test_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	await open(path)
	kinds()
	if failures.is_empty():
		await tuck(path)
	if failures.is_empty():
		await unroll()
		await everything()
		await large()
		await light()
	for f in failures:
		printerr("FAILED: " + f)
	print("Guide test passed" if failures.is_empty() else "Guide test failed")
	quit(0 if failures.is_empty() else 1)


func open(path: String) -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	for i in 80:  # An older home meets Nipper first.
		if main.hud.note.there >= 1.0:
			break
		if main.hud._sheet:
			await tap_at(Vector2(195, 300))
		await wait(1.0)
	await until(func() -> bool: return main.hud.note.at(main.hud.note.middle()) == "button" and main.hud._goal.modulate.a >= 1.0, "the sign and the line are there", 60.0)


func kinds() -> void:
	for id: String in main.words.guide:
		var kind := IdeaKinds.known(id)
		check(kind != "", "%s has no kind in core/idea_kinds.gd" % id)
		check(kind == "" or kind in SignModels.KINDS and main.words.note.has(kind), "%s has a sign and a name" % kind)


func on_line() -> Vector2:
	return main.hud._goal.position + Vector2(24, main.hud._goal.get_line_height() * 0.5)


## The small arrow at the end of the line, which brings the tray up.
func on_more() -> Vector2:
	return main.hud.note._more_at()


func tuck(path: String) -> void:
	var note: GuideNote = main.hud.note
	var said: String = main.hud.goal_text()
	check(said != "" and not note.tucked, "an older home opens with the line showing")
	await tap_at(on_more())
	await wait(1.0)
	await tap_at(note._tidy.get_center())
	await wait(1.0)
	check(note.tucked and note.line_shows() == 0.0 and note.visible, "the foot of the tray tucks the line behind its sign")
	check(note.at(on_line()) == "", "and where it was, the world can be touched")
	main.save()
	main.queue_free()
	await wait(1.0)
	await open(path)
	check(main.hud.note.tucked, "it is still tucked away the next time")
	await tap_at(main.hud.note.middle())
	await wait(1.0)
	check(not main.hud.note.tucked and main.hud.note.line_shows() == 1.0, "another touch brings it back")


func unroll() -> void:
	var note: GuideNote = main.hud.note
	await tap_at(on_more())
	await wait(1.0)
	check(note.open and note.out == 1.0, "a touch on the arrow at its end unrolls the cloth")
	check(note.rows.size() > 1 and note.rows.size() <= GuideNote.MOST, "with a few ideas: %d" % note.rows.size())
	check(note.rows[0].text == main.hud._goal.text, "the first is the one that was at the top")
	var turned: float = main.view.turn
	var stood: Vector2i = main.walker.tile
	await tap_at(Vector2(195, 560))
	await wait(1.0)
	check(not note.open and main.walker.tile == stood and main.view.turn == turned, "a touch beside it only rolls it up")
	await tap_at(on_more())
	await wait(1.0)
	var one := range(1, note.rows.size()).filter(func(i: int) -> bool: return not note.rows[i].key.begins_with("choose"))[0] as int  # That one opens a page and is done with.
	var other: Dictionary = note.rows[one]
	await tap_at(note._boxes[one].get_center())
	await wait(1.0)
	check(not note.open and main.nipper._key(main.nipper.idea) == other.key, "a touch on another idea makes it the one: %s" % other.text)
	main.hud.close()
	await wait(1.0)  # A touch right at the end of a talk does nothing.
	main.travel.leave()
	await until(func() -> bool: return main.mode == main.Mode.HOME and note.there >= 1.0 and main.hud._goal.modulate.a >= 1.0 and not main.travel.busy, "back in the garden")
	await tap_at(on_more())
	await wait(1.0)
	await tap_at(note._tidy.get_center())
	await wait(1.0)
	check(note.tucked and not note.open, "the foot of the cloth tucks it all away")
	await tap_at(note.middle())
	await wait(1.0)


## The page with all of it: one touch on from the cloth, its steps under a touch, and one kept at the top.
func everything() -> void:
	var note: GuideNote = main.hud.note
	sim.mark_seen("made")
	sim.state.places.get_or_add("sounding_caves", {"spots": [], "visits": 0, "refills_utc": 0.0}).visits = 1
	sim.state.creatures.erase("penguin")
	await tap_at(on_more())
	await wait(1.0)
	check(note.at(note._all.get_center()) == GuideNote.ALL, "the cloth leads to everything there is")
	await tap_at(note._all.get_center())
	await wait(1.0)
	var page: HopePage = main.hopes.page
	check(main.hud.is_covered() and is_instance_valid(page), "a touch opens the page")
	var line := func(says: String) -> Button:
		for b: Button in page.find_children("*", "Button", true, false):
			if not b.is_queued_for_deletion() and (b.text == says or b.get_meta("says", "") == says):
				return b
		return null
	var penguin: Button = line.call(main.words.guide.penguin.goal)
	check(penguin != null, "the penguin is on it")
	if penguin == null:
		return
	(page._list.get_parent() as ScrollContainer).ensure_control_visible(penguin)
	await wait(0.5)
	await tap_at(penguin.get_global_rect().get_center())
	await wait(1.0)
	var keep: Button = line.call(main.words.mind.keep)
	check(keep != null, "a touch shows its steps and what can be done")
	if keep == null:
		return
	(page._list.get_parent() as ScrollContainer).ensure_control_visible(keep)
	await wait(0.5)
	await tap_at(keep.get_global_rect().get_center())
	await wait(3.0)
	check(not main.hud.is_covered() and sim.state.hope == "animal:penguin", "kept, the page closes: %s" % sim.state.hope)
	Hopes.pick(sim, "")
	await until(func() -> bool: return note.there >= 1.0 and main.hud._goal.modulate.a >= 1.0, "back in the garden")


func large() -> void:
	var note: GuideNote = main.hud.note
	for size: float in Paper.SIZES:
		sim.state.options.text = size
		main.apply_wishes()
		note.unroll([{"key": "a", "text": "Touch Old Bartholomew's eyes to choose where next", "kind": "go", "have": 0, "need": 0}, {"key": "b", "text": "Give the water dragon somewhere warm", "kind": "animal", "have": 2, "need": 5},
			{"key": "c", "text": "Take your old things out of the satchel", "kind": "make", "have": 0, "need": 0}, {"key": "d", "text": "Banana plant: in about 12 hours", "kind": "wait", "have": 0, "need": 0}], true)
		await wait(1.0)
		check(note._box.position.y > 844.0 * 0.36 and not note._box.intersects(main.hud.cog.get_global_rect()), "the cloth fits at size %s: %s" % [size, note._box])
		check(note._boxes.all(func(b: Rect2) -> bool: return b.size.y >= 48.0), "with room for a thumb on each")
		note.open = false
		await wait(1.0)
		check(note._line_box().end.x < main.hud.cog.position.x, "the line keeps clear of the cog at size %s" % size)
	sim.state.options.text = 1.0
	main.apply_wishes()


## Nipper's idea of another time of day leads to where the four of them are.
func light() -> void:
	sim.state.steps_seen.erase("sky")
	main.nipper._rethink()
	var sky: Array = main.nipper.rows().filter(func(r: Dictionary) -> bool: return r.key.begins_with("sky"))
	check(sky.size() == 1 and sky[0].kind == "try", "he suggests it")
	main.nipper.choose(sky[0].key)
	await wait(1.0)
	check(main.hud._sheet is SettingsFold, "picking it folds Settings out")
	await press("night")
	check(main.light_now() == "night" and sim.seen("sky") and main.hud.is_open(), "night is one touch")
	check(main.hud._sheet._caption.text.begins_with("Night"), "and it says which it is")
	await tap_at(main.hud.cog.get_global_rect().get_center())
	check(not main.hud.is_open(), "the cog folds it away again")
	main.light_override = ""
