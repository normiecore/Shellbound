extends "res://tests/pastime_kit.gd"
## The Middle, the burrows and the way between them (core/ways.gd): both are closed to players until somebody is there to
## meet, so everything is checked here with the door open.


func _initialize() -> void:
	Content.early = ["dunes", "middle", "burrows"]
	await super()


func play() -> void:
	light("day")
	if wants("shut"):
		as_players_have_it()
	if wants("data"):
		the_places()
	await stand_on("grass_shoulder")
	if wants("dig"):
		await the_digging()
	if wants("through"):
		await the_way_through()
	if wants("home"):
		await home_from_deep_inside()


func as_players_have_it() -> void:
	var was := Content.early
	Content.early = []
	var usual := Sim.new(Content.new())
	Content.early = was
	check(not usual.content.places.has("middle") and not usual.content.places.has("burrows"), "players don't have either yet")
	check(not Ways.can_be(usual, "hill") and not Ways.is_open(usual, "hill"), "and there is no way through")
	var beach := Shore.new()
	root.add_child(beach)
	beach.build(main.look, "grass_shoulder", false)
	check(beach.parts().size() == 1 and beach.inland == null, "the hill is only something to look at")
	beach.queue_free()


## Everything at both can be reached from the beach they belong to, and there is a word about whatever can be touched.
func the_places() -> void:
	for place: String in ["middle", "burrows"]:
		var landing: String = sim.content.landing_of(place)
		check(main.words.arrive.has(place) and main.words.nipper.has(place) and CrabBook.FAR.has(place) and Gauge.PLACES.has(place) and main.words.home.stuff_where.has(place), "%s is announced" % place)
		var shore := Shore.new()
		root.add_child(shore)
		shore.build(main.look, landing)
		await wait(1.5)
		var part: Shore = shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]
		if place == "burrows":
			Burrows.open_door(part, true)
		var feet := Walker.new(main.person)
		var at := main.walker.tile as Vector2i
		feet.enter(shore.spot("entry"), shore.at, shore.can_walk)
		var gone := []
		var taken := {}
		for what: String in Shore.SPOTS[place]:
			for t: Array in (Shore.SPOTS[place].pickups if what == "pickups" else [Shore.SPOTS[place][what]]):
				check(not taken.has(t), "%s: %s has a tile of its own" % [place, what])
				taken[t] = true
				var there := Vector2i(t[0], t[1]) + part._origin
				var beside := [there, there + Vector2i.LEFT, there + Vector2i.RIGHT, there + Vector2i.UP, there + Vector2i.DOWN] if what in ["patch_grass", "seat"] else [there]
				if not beside.any(func(b: Vector2i) -> bool: return shore.can_walk(b) and (b == feet.tile or not feet.find_path(feet.tile, {b: true}).is_empty())):
					gone.append([what, t])
		check(gone.is_empty(), "%s: all of it can be walked to, but for %s" % [place, gone])
		var lying: int = sim.content.places[place].get("later", []).size()
		for kind: String in sim.content.places[place].spots:
			lying += int(sim.content.places[place].spots[kind])
		check(lying <= Shore.SPOTS[place].pickups.size(), "%s: there is room for the %d things that lie there" % [place, lying])
		for s: Array in (Middle.SOLID if place == "middle" else Burrows.SOLID):
			check(s[2] == "" or main.words.steps.look_at.has(s[2]), "there is a word about a %s" % s[2])
			check(not taken.has([s[0], s[1]]) or place == "middle" and [s[0], s[1]] in [Shore.SPOTS.middle.seat, Shore.SPOTS.middle.patch_grass], "%s: nothing is put down inside the %s at %s" % [place, s[2], s])
		main.walker.enter(at, main.home.tile_middle, main.open_at_home)
		shore.queue_free()


func burrows() -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == "burrows")[0]


func the_digging() -> void:
	main.walker.enter(Vector2i(3, 2), main.shore.at, main.shore.can_walk)
	main.walker.go([Vector2i(3, -3)] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking() and sim.here() == "burrows", "walking in at the front door", 20.0)
	await wait(1.0)
	var part := burrows()
	check(not part.extras.turf.visible and part.extras.rooms.visible, "the roof is off inside")
	var ways: Pastime = pastime("ways")
	check(not ways._digs(), "nobody has asked yet")
	sim.state.neighbours.doris = Named.NEW.duplicate(true)
	sim.state.neighbours.doris.told.met = main.clock.now()
	sim.state.neighbours.doris.told.wants = main.clock.now()
	await picture("asked")
	for n in 3:
		check(ways._digs(), "there is something to dig, time %d" % n)
		main.walker.go([part.spot(Burrows.DIGS[n])] as Array[Vector2i], true, ways._dig)
		await until(func() -> bool: return Named.did(sim, "doris", "dug") == n + 1, "digging %d" % n, 30.0)
		await wait(0.3)
		check(part.extras.digs[n][1].visible and not part.extras.digs[n][0].visible, "and there is a hole there")
		await picture("dug_%d" % n)
	check(not ways._digs(), "three are enough")


func the_way_through() -> void:
	check(not Ways.is_open(sim, "hill"), "the way is shut before its time")
	var part := burrows()
	check(not main.shore.can_walk(part.spot("inner_door")) or part.spot("inner_door") == Vector2i.ZERO, "the inner door is shut")
	sim.state.neighbours.doris.told.hers = main.clock.now()
	await until(func() -> bool: return main.shore.can_walk(part.spot("inner_door")), "the inner door opens", 10.0)
	await wait(2.0)
	if sim.here() != "burrows":
		main.walker.enter(part.spot("doris"), main.shore.at, main.shore.can_walk)
		await wait(0.5)
	main.walker.go([part.spot("far_door")] as Array[Vector2i], true, func() -> void: main.ashore.go_through("hill"))
	await until(func() -> bool: return sim.here() == "middle" and main.mode == main.Mode.SHORE, "through the hill", 40.0)
	await wait(1.0)
	check(sim.state.crab.place == "long_sand" and main.shore.place == "long_sand", "the crab has walked round")
	check(sim.been_to("middle") and main.shore.can_walk(main.walker.tile), "and they stand in the Middle")
	check(main.ashore.shores.grass_shoulder.get_node_or_null("ground") == null or main.ashore.shores.grass_shoulder.get_node("ground").visible, "the slope they left is drawn again")
	await picture("middle")
	await through_file()
	main.ashore.go_through("hill")
	await until(func() -> bool: return sim.here() == "burrows" and main.mode == main.Mode.SHORE, "and back", 30.0)
	check(sim.state.crab.place == "grass_shoulder", "with the crab")
	await wait(1.0)


func home_from_deep_inside() -> void:
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home from the far end of the burrows", 60.0)
	check(sim.walked_in == "" and main.shore == null, "nothing is left of having been inside")
	check(burrows_covered(), "and the roof is on again")


func burrows_covered() -> bool:
	for part: Shore in main.ashore.shores.grass_shoulder.drawn():
		if part.place == "burrows":
			return part.extras.turf.visible and not part.extras.rooms.visible
	return false
