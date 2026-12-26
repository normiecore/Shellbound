extends "res://tests/faults.gd"
## Faults in the rules themselves, found by living many thousands of random lives with them, and what a player saw of them.
##   scripts/test.py faults_rules


## The crab that lives on the ice said it would wait after "Not now", but never came out again, on that iceberg or any other.
func case_the_crab_on_the_ice_waits_to_be_asked_again() -> void:
	var now := GameClock.time()
	var s := Homes.full(sim.content)
	s.crabs.mine = s.crabs.mine.filter(func(c: Dictionary) -> bool: return c.kind != "frost")
	s.crabs.book.erase("frost")
	s.crabs.saw = {"iceberg_warm": 1}
	s.berg = {"place": s.crab.place, "since_utc": now - 3600.0, "until_utc": now + 86400.0, "next_utc": null, "taken": [], "told": true, "finds": ["fibre", "seed:taro", "driftwood"]}
	s.last_seen_utc = now - 60.0
	await open_home(s)
	await go_ashore()
	await wait(2.0)
	await bring(func() -> Vector2: return on_screen(main.crabs.shell.global_position))
	await tap_at(on_screen(main.crabs.shell.global_position + Vector3(0, 0.15, 0)))
	await until(func() -> bool: return button("Not now") != null, "somebody comes out of the shell", 30.0)
	check(sim.crabs.data.book.has("frost"), "the crab on the ice comes out")
	await press("Not now")
	await until(func() -> bool: return not main.crabs.busy(), "it goes back in")
	await go_home()
	await wait(3.0)
	await go_ashore()
	await wait(2.0)
	check(main.crabs._here.get("kind", "") == "frost", "it is still there when they come back, not %s" % main.crabs._here.get("kind", ""))
	check(main.crabs.shell != null, "and its shell can be seen")


## Nipper only says hello to somebody who was away for the best part of a day.
func _was_away_a_day(s: Dictionary, now: float) -> void:
	s.visit.started_utc = now - 31.0 * 3600.0
	s.last_seen_utc = now - 29.0 * 3600.0


## Nipper said "Make a arbour", "Make a stone steps" and "Last time you made a arbour".
func case_nipper_says_an_arbour() -> void:
	var now := GameClock.time()
	var s := Homes.full(sim.content)
	s.home.plants = []
	s.home.items = [{"id": "arbour", "from_place": "long_sand", "skin": null, "uid": 1, "tile": [3, 2], "turn": 0, "placed_utc": now - 30.5 * 3600.0, "placed_at": "long_sand", "memory": null}]
	s.visit.creature_stepped = false
	_was_away_a_day(s, now)
	await open_home(s)
	await until(func() -> bool: return main.hud.toast_text().contains("Last time"), "Nipper says what they did last time", 30.0)
	check(main.hud.toast_text().contains("you made an arbour"), "he says it properly: %s" % main.hud.toast_text())
	sim.state.home.items = []
	for id: String in ["arbour", "steps", "bench"]:
		sim.state.bag.stored_items = sim.content.objects.keys().filter(func(o: String) -> bool: return o != id).map(func(o: String) -> Dictionary: return {"id": o, "from_place": "long_sand", "skin": null})
		for idea: Dictionary in Guide.ideas(sim, now):
			if idea.id == "make_new":
				var said: String = main.nipper._fill(main.words.guide.make_new.goal, idea)
				check(said == {"arbour": "Make an arbour", "steps": "Make some stone steps", "bench": "Make a driftwood bench"}[id], "the line at the top: %s" % said)
	main.swap_home(0.0)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens again")


## "Last time you made a crab nook", when it was given to them. The same was said of a big shell picked up on a beach.
func case_what_was_found_was_not_made() -> void:
	var now := GameClock.time()
	var s := Homes.full(sim.content)
	s.home.plants = []
	s.visit.creature_stepped = false
	s.home.items = []
	for i in 2:
		s.home.items.append({"id": ["bench", "crab_nook"][i], "from_place": "long_sand", "skin": null, "uid": 1 + i, "tile": [3, 2 + 2 * i], "turn": 0, "placed_utc": now - (30.6 - 0.1 * i) * 3600.0,
			"placed_at": "long_sand", "memory": null})
	_was_away_a_day(s, now)
	await open_home(s)
	await until(func() -> bool: return main.hud.toast_text().contains("Last time"), "Nipper says what they did last time", 30.0)
	check(main.hud.toast_text().contains("you made a driftwood bench"), "he names something they made: %s" % main.hud.toast_text())


## "Take a flower from your satchel", to somebody who had picked nothing but greens.
func case_what_was_picked_is_called_what_it_is() -> void:
	var s := Homes.full(sim.content)
	s.bag.gifts = {"sea_spinach": 1}
	s.crab.gifts = 0
	await open_home(s)
	for idea: Dictionary in Guide.ideas(sim, main.clock.now()):
		if idea.id == "give":
			for how: String in ["say", "stuck"]:
				var said: String = main.nipper._fill(main.words.guide.give[how], idea)
				check(said.contains("greens") and not said.contains("flower"), "Nipper says what to give: %s" % said)
	sim.state.crab.gifts = 1
	for c: Dictionary in Guide.chat(sim, main.clock.now()):
		if c.id == "gift":
			check(main.words.nipper.chat.gift.format(c.words).contains("the greens"), "and later: %s" % main.words.nipper.chat.gift.format(c.words))


## A seed from a later build, in the satchel of somebody who went back to this one, broke the rules when it was planted.
func case_a_seed_from_a_later_build_can_be_planted() -> void:
	var s := Homes.full(sim.content)
	s.home.items = []
	s.home.plants = []
	s.bag.seeds = {"blue_poppy": 1}
	await open_home(s)
	await pick_from_cloth("seed", "blue_poppy")
	await set_down(Vector2(200, 440))
	var plant: Dictionary = {} if sim.state.home.plants.is_empty() else sim.state.home.plants[0]
	check(plant.get("id", "") == "blue_poppy" and plant.stage_ready_utc != null and plant.stage_ready_utc > main.clock.now(), "it is planted, and waits as others do: %s" % plant)
	await until(func() -> bool: return not main.chores.busy(), "it is in the ground")
	await wait(1.0)
