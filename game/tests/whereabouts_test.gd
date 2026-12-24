extends "res://tests/faults.gd"
## Where the animals with a name are, and what their days are like: Norris at the Sounding Caves at each time of day.
## His words here are made up, so that the real ones can change.
## scripts/test.py whereabouts


func _init() -> void:
	Named._data.neighbours.norris = {"name": "Norris", "they": "he", "animal": "little_penguin", "at": "sounding_caves",
		"chapters": [{"id": "met", "says": ["Hello."]}, {"id": "presents", "says": ["These."]}, {"id": "ice", "says": ["Oh."]}, {"id": "told", "says": ["Well."]}], "lines": ["Late again."]}


func go_out(place: String, light: String) -> void:
	await open_home(Homes.full(main.content))
	main.light_override = light
	main.nipper._queue.clear()
	sim.state.crab.place = place
	sim.state.crab.next_place = sim.content.neighbours(place)[0]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.whereabouts.begin()
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore on %s" % place, 40.0)
	await wait(2.0)
	main.nipper._queue.clear()
	main.hud.hush()


func norris() -> NeighbourSpots.One:
	return main.whereabouts.spots.sounding_caves.ones.get("norris")


func case_he_gets_about_by_day() -> void:
	sim.state.creatures.erase("penguin")
	await go_out("sounding_caves", "day")
	sim.state.creatures.erase("penguin")
	main.whereabouts.begin()
	await wait(2.0)
	check(norris() != null, "he is at the caves")
	if norris() == null:
		return
	Named.tell(sim, "norris", main.clock.now())  # Somebody with news waits to be asked.
	main.walker.enter(Vector2i(8, 8), main.shore.at, main.shore.can_walk)
	var been := {}
	for i in 90:
		await wait(2.0)
		been[norris().tile] = true
		check(norris().node.visible, "by day he can be seen")
	for tile: Vector2i in [Vector2i(4, 13), Vector2i(11, 10), Vector2i(2, 11)]:
		check(been.has(tile), "he has been to %s" % tile)


func case_he_comes_back_from_the_sea() -> void:
	for light: String in ["dusk", "dawn"]:
		await go_out("sounding_caves", light)
		sim.state.creatures.erase("penguin")
		main.whereabouts.begin()
		var gone := 0.0
		var seen := 0.0
		for i in 60:
			await wait(1.5)
			if norris() == null:
				continue
			gone += float(not norris().node.visible)
			seen += float(norris().node.visible)
		check(seen > gone, "at %s he is there more than he is away: %d to %d" % [light, seen, gone])
		check(gone > 0.0, "and he does commute")


func case_a_touch_talks_to_him() -> void:
	await go_out("sounding_caves", "night")
	sim.state.creatures.erase("penguin")
	main.whereabouts.begin()
	await wait(3.0)
	main.whereabouts.talk("norris")
	await wait(1.0)
	check(main.neighbours.talking_to == "norris" and norris().held, "he stops for a talk")
	check(main.close.has_view(), "and is seen up close")
	var at := norris().node.position
	await wait(2.0)
	check(norris().node.position.distance_to(at) < 0.01, "and stays")
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)
	await wait(1.5)
	check(not norris().held, "then he goes on with his night")


func case_he_sees_wren_home() -> void:
	await open_home(Homes.full(main.content))
	Named.tell(sim, "norris", main.clock.now())
	Favours.tell(sim, "r_maud", main.clock.now())
	main.light_override = "dusk"
	sim.state.crab.place = "washing_cove"
	sim.state.crab.next_place = sim.content.neighbours("washing_cove")[0]
	Folk.of(sim).about.washing_cove = ["boat_child"]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.whereabouts.begin()
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore in the cove", 40.0)
	await wait(1.5)
	var s: NeighbourSpots = main.whereabouts.spots.washing_cove
	check(s.has("norris"), "he is beside Wren")
	if not s.has("norris"):
		return
	await wait(15.0)
	check(s.ones.norris.tile != Vector2i(9, 11) or s.ones.norris.is_busy(), "he goes along")
	await wait(15.0)
	check(main.shore.people.boat_child.position.distance_to(main.shore.at(Vector2i(12, 8))) < 0.3, "Wren gets to the door")
	await wait(45.0)
	check(s.ones.norris.tile == Vector2i(9, 11), "then he goes back to the water: %s" % s.ones.norris.tile)


func case_he_shows_how_he_is() -> void:
	await go_out("sounding_caves", "day")
	var now: float = main.clock.now()
	var story := {"": "", "presents": "carries", "ice": "quiet", "told": ""}
	Named.tell(sim, "norris", now - 9 * 86400.0)
	var ago := 8
	for chapter: String in story:
		if chapter != "":
			Named.tell(sim, "norris", now - ago * 86400.0)
			ago -= 2
		check(chapter == "" or Named.is_told(sim, "norris", chapter), "%s is told" % chapter)
		main.whereabouts.begin()
		await wait(3.0)
		check(load("res://world/neighbours/norris.gd").state(sim) == story[chapter], "after '%s' he is '%s'" % [chapter, story[chapter]])
		check((norris().mood == "sad") == (story[chapter] == "quiet"), "and it shows")
