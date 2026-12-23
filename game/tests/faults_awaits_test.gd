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
