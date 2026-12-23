extends "res://tests/faults.gd"
## Nothing that was begun goes on in a home, a place or a moment it does not belong to.
##   scripts/test.py faults_awaits


## A small garden with nothing in it but these things, as [id, tile], where every hint has been seen and the crab stays all day.
func garden(things: Array) -> Dictionary:
	var made := Sim.new(sim.content, 7)
	var now := GameClock.time()
	made.start_new(now - 3.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.full(sim.content).steps_seen
	s.visit = {"started_utc": now, "number": 9, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.home.items = []
	s.home.plants = []
	for t: Array in things:
		s.bag.stored_items.append({"id": t[0], "from_place": "long_sand", "skin": null})
		if made.place_stored(t[0], t[1], 0, now - 86400.0).is_empty():
			check(false, "no room for " + t[0])
	s.crab.merge({"arrived_utc": now - 14400.0, "leaves_utc": now + 72000.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.last_seen_utc = now
	return s


func thing(id: String) -> Dictionary:
	for i: Dictionary in sim.state.home.items + sim.state.home.plants:
		if i.id == id:
			return i
	return {}


func at(id: String) -> Vector2:
	return on_screen(main.home.things[int(thing(id).uid)].global_position + Vector3(0, 0.3, 0))


## Coming back after hours away used to forget that someone was indoors without letting them out, so nobody was there to be seen.
func case_away_while_indoors() -> void:
	for ends: String in ["a day away", "starting again"]:
		await open_home(garden([["hut", Vector2i(0, 1)]]))
		main.stories.go_in(thing("hut"))
		await until(func() -> bool: return main.stories.inside >= 0, "going into the hut")
		await wait(1.0)
		if ends == "a day away":
			await put_away(24.0)
		else:
			main.start_again()
		await wait(1.0)
		check(main.person.visible, "after %s the person is there to be seen" % ends)


## A trip cut short used to go on moving the crab, which then stood far off at the shore with the player at home on its back.
func case_away_on_the_way_ashore() -> void:
	for gone: float in [1.0, 2.2, 3.6]:
		await open_home(garden([]))
		main.ashore.go_down()
		await wait(gone)
		await put_away(24.0)
		await wait(4.0)
		check(main.mode == main.Mode.HOME and main.ashore.near == 0.0 and main.ashore._down == 0.0 and main.crab.offer == 0.0,
				"put away %s s into the trip, the crab is where it rests: near %s, claw %s %s" % [gone, main.ashore.near, main.ashore._down, main.crab.offer])


## Going back down the moment you were up, or up the moment you were down, had the last trip pulling the crab the other way.
func case_down_again_at_once() -> void:
	await open_home(garden([]))
	for i in 2:
		main.ashore.go_down()
		var last := 0.0
		while main.mode == main.Mode.MOVING:
			await process_frame
			check(main.ashore.near > last - 0.05 or i == 0, "on the way in the crab never goes back: %s after %s" % [main.ashore.near, last])
			last = main.ashore.near
			if failures.size() > 3:
				return
		main.ashore.go_up()
		await until(func() -> bool: return main.ashore.riding, "stepping onto the claw", 30.0)
		check(main.ashore.near > 0.99, "it is close in to be climbed: %s" % main.ashore.near)
		await until(func() -> bool: return main.mode == main.Mode.HOME, "coming up", 30.0)


## The crab went on making up its mind after the player had gone, and could walk off with a home that had only just begun.
func case_leaving_while_it_makes_up_its_mind() -> void:
	for into: float in [1.0, 3.2, 4.3]:
		await open_home(garden([]))
		main.travel.go()
		await until(func() -> bool: return main.travel.seated, "sitting between its eyes")
		sim.state.steps_seen.erase("nudged")  # The first time it is shown somewhere, it always goes.
		main.travel._show(main.travel.ring()[0])
		await wait(into)
		main.start_again()
		await wait(4.0)
		check(main.person.action == "lie" and main.mode == main.Mode.WAKING, "%s s in, a new home begins with someone asleep: \"%s\"" % [into, main.person.action])
		check(not sim.is_walking(), "%s s in, and with the crab at rest" % into)


## The view went on closing in on a small crab at the beach after the player had been brought home, and stayed there.
func case_away_while_looking_closely() -> void:
	await open_home(garden([]))
	await go_ashore()
	main.crabs._meet()
	await wait(0.4)
	await put_away(24.0)
	await wait(3.0)
	check(main.view.zoom == 1.0 and main.view.slide == Vector3.ZERO, "the view is back in the middle: zoom %s, slide %s" % [main.view.zoom, main.view.slide])
