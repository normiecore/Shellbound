extends "res://tests/faults.gd"
## Where the animals with a name are, and what their days are like: Norris at the Sounding Caves at each time of day.
## scripts/test.py whereabouts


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
	var at := norris().node.position
	await wait(2.0)
	check(norris().node.position.distance_to(at) < 0.01, "and stays")
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)
	await wait(1.5)
	check(not norris().held, "then he goes on with his night")
