extends SceneTree
## Plays the first visit and six more evenings using only taps and drags on the screen, as a player would.
##   godot --headless --path game -s res://tests/play_test.gd
## Add `-- FOLDER` (and a real display) to save a picture after each step.

var main: Node
var sim: Sim
var failures := PackedStringArray()
var pictures := ""
var _shots := 0
var _quiet := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 2.0 if pictures else 12.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://play_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.0, "the first scene opens")
	if failures.size():
		printerr(failures[0])
		quit(1)
		return
	if not main.version_text().contains(ProjectSettings.get_setting("application/config/version")):
		failures.append("version label is wrong")
	print("Screen ", root.get_visible_rect().size, " window ", root.size)
	await first_visit()
	for evening in range(2, 8):
		if failures.size() > 6:
			break
		await later_visit(evening)
	await reload()
	for f in failures:
		printerr("FAILED: " + f)
	print("Play test passed" if failures.is_empty() else "Play test failed")
	quit(0 if failures.is_empty() else 1)


# --- What the player does ---------------------------------------------------------------------------------------


func first_visit() -> void:
	await picture("wake")
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(on_screen(main.home.things[int(plant.uid)].global_position))
	await tap_at(on_screen(main.home.things[int(plant.uid)].global_position))  # An eager second tap must do no harm.
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered")
	await until(func() -> bool: return button("Later") != null, "the crab asks for a name")
	await picture("name")
	var name_button: Button = null
	for b in buttons():
		if b.text in main.words.crab_names:
			name_button = b
	var picked := name_button.text
	await press(picked)
	check(sim.state.crab.name == picked, "the crab is called what was tapped")
	await until(func() -> bool: return main._approach <= 0.0, "the crab walks in to the beach", 90.0)
	await wait(2.0)
	await picture("landed")
	await camera_moves()
	await go_ashore()
	await gather()
	await go_home()
	await make_one()
	await plant_all()
	await visit_crab(true)
	print("After visit 1: ", summary())


## Turns, zooms, twists and slides the camera with one and two fingers, and checks it always comes back.
func camera_moves() -> void:
	var v: View = main.view
	var where: Vector2i = main.walker.tile
	await drag(Vector2(120, 380), Vector2(270, 380))
	check(v.turn < -0.8, "one finger dragged right turns the view (%.2f)" % v.turn)
	await wait(0.6)
	check(button("Centre") != null, "a Centre button appears once the view has moved")
	await press("Centre")
	check(v.turn == 0.0 and button("Centre") == null, "Centre puts the view back")
	await two_fingers(Vector2(150, 420), Vector2(240, 420), Vector2(110, 420), Vector2(280, 420))
	check(v.zoom < 0.65, "fingers apart comes closer (%.2f)" % v.zoom)
	check(absf(v.turn) < 0.02, "a straight pinch does not turn the view")
	await two_fingers(Vector2(135, 420), Vector2(255, 420), Vector2(195, 360), Vector2(195, 480))
	check(v.turn > 1.2, "twisting clockwise turns the scene clockwise (%.2f)" % v.turn)
	await press("Centre")
	await two_fingers(Vector2(150, 380), Vector2(240, 380), Vector2(150, 480), Vector2(240, 480))
	check(v.slide.length() > 1.5 and absf(v.zoom - 1.0) < 0.02 and absf(v.turn) < 0.02, "two fingers together slide the view and nothing else (%s)" % v.slide)
	await press("Centre")
	for i in 3:
		await two_fingers(Vector2(80, 420), Vector2(310, 420), Vector2(180, 420), Vector2(210, 420))
	check(main.mode == main.Mode.LOOKING, "pinching right in steps back to see the whole crab")
	for i in 3:
		await two_fingers(Vector2(180, 420), Vector2(210, 420), Vector2(80, 420), Vector2(310, 420))
	check(main.mode == main.Mode.HOME, "fingers apart comes back to the garden")
	check(main.walker.tile == where, "none of that made the player walk")
	if button("Centre"):
		await press("Centre")
	await wait(1.0)


func later_visit(evening: int) -> void:
	var before := news_marks()
	await press("...")
	await press("Skip a day")
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.hud.is_open(), "evening %d opens at home" % evening)
	await wait(2.5)
	await picture("evening_%d" % evening)
	await whale_passes()
	await tend_all()
	await go_ashore()
	if main.shore:
		await look_round()
		await gather()
		await go_home()
	await whale_passes()
	for i in 3:
		await make_one()
	await plant_all()
	await visit_crab(evening % 2 == 0)
	if news_marks() == before:
		_quiet += 1  # The rules allow a rare quiet evening, about 1 in 200, but not a run of them.
		check(_quiet < 2, "evening %d had nothing new, and neither did an earlier one" % evening)
	print("After visit %d: " % evening, summary())


func reload() -> void:
	main.save()
	var kept := SaveFile.encode(sim.state)
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://play_test_%d.json" % OS.get_process_id())
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the saved home opens")
	var before := SaveFile.decode(kept)
	for part: String in ["home", "crab", "choices", "secrets"]:
		check(str(before[part]) == str(SaveFile.decode(SaveFile.encode(sim.state))[part]), "%s is the same after closing and opening:\n%s\n%s" % [part, before[part], sim.state[part]])


func whale_passes() -> void:
	if main._whale_t >= 0.0:
		await until(func() -> bool: return main._whale_t > 18.0 or main._whale_t < 0.0, "the whale comes over", 60.0)
		await picture("whale")
		await until(func() -> bool: return main._whale_t < 0.0, "the whale goes by", 60.0)
		await wait(1.0)


func go_ashore() -> void:
	if sim.is_walking():
		return
	await until(func() -> bool: return main.hud._tag.visible, "there is a way ashore")
	await tap_at(main.hud._tag.get_global_rect().get_center())
	await until(func() -> bool: return main.mode == main.Mode.SHORE and main._page <= 0.0, "tapping the ladder goes ashore", 25.0)
	await wait(1.5)
	await picture("ashore_" + str(sim.state.crab.place))


func go_home() -> void:
	await press("Back to the crab")
	await until(func() -> bool: return main.mode == main.Mode.HOME and main._page <= 0.0, "coming back up", 40.0)
	await wait(1.5)


func gather() -> void:
	var spots: Array = sim.state.places[main.shore.place].spots
	for i in spots.size():
		if spots[i].taken:
			continue
		var at := func() -> Vector2: return on_screen(main.shore.pickup_nodes[i].global_position + Vector3(0, 0.15, 0))
		for attempt in 12:
			if in_view(at.call()):
				break
			var middle := Vector2(195, 480)
			var way: Vector2 = (middle - at.call()).limit_length(180)
			var side := Vector2(40, 0)
			await two_fingers(middle - way * 0.5 - side, middle - way * 0.5 + side, middle + way * 0.5 - side, middle + way * 0.5 + side)
			await wait(1.0)
		await tap_at(at.call())
		await until(func() -> bool: return spots[i].taken, "picking up %s at %s %s" % [spots[i].kind, main.shore.place, main.shore.pickup_tile(i)], 22.0)
		await wait(0.6)


## Talk to whoever is there, look at the animals, and dig at the shells.
func look_round() -> void:
	var place: String = main.shore.place
	if place == "river_mouth" and main.shore.people.has("bartle"):
		await tap_at(on_screen(main.shore.people.bartle.global_position + Vector3(0, 0.8, 0)))
		await until(func() -> bool: return main.hud.is_open(), "Bartle talks", 20.0)
		await picture("bartle")
		for i in 6:
			if button("Go on"):
				await press("Go on")
			elif button("Leave it dark"):
				await picture("choice")
				await press("Light it")
				check(sim.state.choices.get("c_lamp") == "lit", "the lamp choice is kept")
		await wait(1.0)
	if place == "long_sand" and "s_teapot" not in sim.state.secrets:
		var spot: Vector2i = main.shore.spot("secret")
		var at := func() -> Vector2: return on_screen(main.shore.transform * main.shore.at(spot))
		for i in 8:
			if in_view(at.call()):
				break
			var way: Vector2 = (Vector2(195, 480) - at.call()).limit_length(180)
			await two_fingers(Vector2(155, 480) - way * 0.5, Vector2(235, 480) - way * 0.5, Vector2(155, 480) + way * 0.5, Vector2(235, 480) + way * 0.5)
			await wait(1.0)
		await tap_at(at.call())
		await until(func() -> bool: return "s_teapot" in sim.state.secrets, "digging up the teapot", 25.0)
		await picture("teapot")
		while button("Go on"):
			await press("Go on")


func tend_all() -> void:
	for plant: Dictionary in sim.state.home.plants.duplicate():
		var now: float = main.clock.now()
		var gift := sim.has_gift(plant, now)
		if not gift and not sim.can_care(plant):
			continue
		await show_tile(Sim.tile_of(plant))
		var spot := on_screen(main.home.global_transform * main.home.tile_middle(Sim.tile_of(plant)) + Vector3(0, 0.1, 0))
		var aim := "aimed at %s, tile there %s, touches %s" % [spot.round(), main.home.tile_under(main.view.project_ray_origin(spot), main.view.project_ray_normal(spot)), main._touches]
		await tap_at(spot)
		await until(func() -> bool: return not sim.has_gift(plant, now) if gift else not sim.can_care(plant), "tending the %s at %s, %s" % [plant.id, Sim.tile_of(plant), aim], 15.0)
		await wait(0.8)


## Makes the first thing there is not one of yet, and accepts the spot that is offered.
func make_one() -> void:
	var wanted := ""
	for id: String in sim.content.objects:
		var have: bool = sim.stored_count(id) > 0 or sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == id)
		if not have and sim.can_make(id):
			wanted = id
			break
	if wanted == "":
		return
	await press("Make")
	await picture("make")
	await press_card(sim.content.objects[wanted].name)
	check(main.mode == main.Mode.PLACING, "choosing %s starts placing it" % wanted)
	await wait(0.6)
	await picture("place_" + wanted)
	var count: int = sim.state.home.items.size()
	for i in 3:
		if main.mode == main.Mode.PLACING and button("Put it here") and not button("Put it here").disabled:
			await press("Put it here")
	if main.mode == main.Mode.PLACING:
		await press("Cancel")
	check(sim.state.home.items.size() > count, "%s is placed" % wanted)
	await wait(0.6)


func plant_all() -> void:
	for id: String in sim.state.bag.seeds.keys():
		if int(sim.state.bag.seeds.get(id, 0)) <= 0 or sim.state.home.plants.size() > 20:
			continue
		await press("Bag")
		await picture("bag")
		await press_card(sim.content.name_of(id))
		await wait(0.5)
		var count: int = sim.state.home.plants.size()
		for i in 6:
			if main.mode == main.Mode.PLACING and button("Plant here") and not button("Plant here").disabled:
				await press("Plant here")
		if main.mode == main.Mode.PLACING:
			await press("Cancel")
		check(sim.state.home.plants.size() > count, "%s is planted" % id)
		await wait(0.4)


func visit_crab(suggest: bool) -> void:
	if button("Centre"):
		await press("Centre")
		await wait(1.5)
	await tap_at(on_screen(main.crab.eyes_position()).clamp(Vector2(20, 120), Vector2(370, 720)))  # One eye can be just past the edge.
	await until(func() -> bool: return main.mode == main.Mode.CRAB and main.hud.is_open(), "tapping its eyes brings you to the crab", 20.0)
	await wait(1.5)
	await picture("crab")
	if suggest:
		for b in buttons():
			if b.text.begins_with("Suggest"):
				await press(b.text)
				check(sim.state.crab.nudged_this_stop, "the suggestion is heard")
				break
	await press("Scratch its eye stalk")
	await press("Close")
	await until(func() -> bool: return main.mode == main.Mode.HOME or sim.is_walking(), "closing goes back to the garden")
	await wait(1.0)
	if main.mode == main.Mode.LOOKING:
		await press("Back to the garden")


func show_tile(tile: Vector2i) -> void:
	for i in 6:
		var at := on_screen(main.home.global_transform * main.home.tile_middle(tile))
		if in_view(at):
			return
		var way := (Vector2(195, 440) - at).limit_length(180)
		await two_fingers(Vector2(155, 440) - way * 0.5, Vector2(235, 440) - way * 0.5, Vector2(155, 440) + way * 0.5, Vector2(235, 440) + way * 0.5)
		await wait(1.0)


# --- Fingers ----------------------------------------------------------------------------------------------------


func in_view(at: Vector2) -> bool:
	return Rect2(20, 110, 350, 630).has_point(at)


func on_screen(world: Vector3) -> Vector2:
	return main.view.unproject_position(world)


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap_at(at: Vector2) -> void:
	check(Rect2(0, 0, 390, 844).has_point(at), "a tap at %s is on the screen (mode %s, view %s, slide %s, person %s)" % [at.round(), main.mode, main.view.shot, main.view.slide, main.walker.tile])
	touch(at, true)
	await process_frame
	touch(at, false)
	await process_frame


func slide_to(at: Vector2, from: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.relative = root.get_final_transform().basis_xform(at - from)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func drag(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	for i in 6:
		await process_frame
		slide_to(from.lerp(to, (i + 1) / 6.0), from.lerp(to, i / 6.0))
	touch(to, false)
	await process_frame


func two_fingers(from_a: Vector2, from_b: Vector2, to_a: Vector2, to_b: Vector2) -> void:
	touch(from_a, true, 0)
	await process_frame
	touch(from_b, true, 1)
	await process_frame
	slide_to(from_a, from_a, 0)
	for i in 12:
		await process_frame
		slide_to(from_a.lerp(to_a, (i + 1) / 12.0), from_a.lerp(to_a, i / 12.0), 0)
		slide_to(from_b.lerp(to_b, (i + 1) / 12.0), from_b.lerp(to_b, i / 12.0), 1)
	touch(to_b, false, 1)
	await process_frame
	touch(to_a, false, 0)
	await wait(0.4)


func buttons(from: Node = main.hud) -> Array[Button]:
	var out: Array[Button] = []
	for node in from.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not node.is_queued_for_deletion():
			out.append(node)
	return out


func button(text: String) -> Button:
	for b in buttons():
		if b.text == text:
			return b
	return null


func press(text: String) -> void:
	await wait(0.3)
	var b := button(text)
	if b == null:
		failures.append("there is no \"%s\" button (mode %d)" % [text, main.mode])
		return
	await tap_at(b.get_global_rect().get_center())
	await wait(0.3)


## A picture card in the bag or the make list, scrolled to if need be.
func press_card(name_text: String) -> void:
	for b in buttons():
		var labels := b.find_children("*", "Label", true, false)
		if labels.size() and labels[0].text == name_text and not b.disabled:
			var scroll := b.get_parent()
			while scroll and not scroll is ScrollContainer:
				scroll = scroll.get_parent()
			for i in 8:
				var box: Rect2 = scroll.get_global_rect()
				var gap := b.get_global_rect().get_center().y - box.get_center().y
				if box.grow(-30).has_point(b.get_global_rect().get_center()):
					break
				await drag(box.get_center(), box.get_center() - Vector2(0, clampf(gap, -160, 160)))
				await wait(0.5)
			await tap_at(b.get_global_rect().get_center())
			await wait(0.3)
			return
	failures.append("there is no card for \"%s\"" % name_text)


# --- Checking ---------------------------------------------------------------------------------------------------


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func until(done: Callable, what: String, limit := 20.0) -> void:
	var left := limit
	while left > 0.0:
		if done.call():
			return
		await process_frame
		left -= root.get_process_delta_time()
	failures.append(what + " (gave up after %d seconds, toast: %s, mode %s, view %s, panel %s, at %s doing \"%s\", walking %s, whale %.1f)" % [limit, main.hud.toast_text(), main.mode, main.view.shot, main.hud.is_open(), main.walker.tile, main.person.action, main.walker.is_moving() if main.walker.has_method("is_moving") else "?", main._whale_t])


func news_marks() -> Array:
	var s: Dictionary = sim.state
	return [s.crab.place, s.home.terraces.size(), s.creatures.values().map(func(c: Dictionary) -> String: return c.step), s.secrets.size(), s.choices.size(), s.wonders.size(),
		s.home.plants.map(func(p: Dictionary) -> int: return int(p.stage)), s.home.items.size()]


func summary() -> String:
	var s: Dictionary = sim.state
	return "%s, %d plants, %d things, terraces %d, creatures %s, bag %s" % [s.crab.place, s.home.plants.size(), s.home.items.size(), s.home.terraces.size(),
		s.creatures.keys().map(func(k: String) -> String: return k + " " + s.creatures[k].step), s.bag.materials]


func picture(what: String) -> void:
	if pictures == "":
		return
	await wait(0.4)
	await RenderingServer.frame_post_draw
	_shots += 1
	root.get_texture().get_image().save_png("%s/play_%02d_%s.png" % [pictures, _shots, what])
