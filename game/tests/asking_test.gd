extends "res://tests/faults.gd"
## Wanting a stone and asking the crab for somewhere else: every answer is true, and none of them leaves anybody stuck.
##   scripts/test.py asking


func _shown(p: String) -> void:
	main.travel._show(p)
	await until(func() -> bool: return not main.travel.busy, "it answers about " + p, 30.0)


func says(part: String) -> void:
	check(part in main.hud.toast_text(), "\"%s\" is in \"%s\"" % [part, main.hud.toast_text()])


func _at_the_shoulder(rested := true) -> void:
	var now := GameClock.time()
	var made := Sim.new(sim.content, 7)
	made.start_new(now - 3.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.full(sim.content).steps_seen
	s.visit = {"started_utc": now, "number": 9, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.home.items = []
	s.home.plants = []
	s.last_seen_utc = now
	s.crab.merge({"arrived_utc": now - 14400.0, "leaves_utc": now + 72000.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.crab.merge({"place": "grass_shoulder", "next_place": "river_mouth", "nudges": {}, "whims": {"river_mouth": 0.0, "sounding_caves": 0.0},
		"last_visit_utc": {"river_mouth": now - 9.0 * 86400.0, "sounding_caves": now, "grass_shoulder": now}, "favourite_area": "none"}, true)
	s.places = {"grass_shoulder": {"refills_utc": now + 7200.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]},
		"river_mouth": {"refills_utc": now + 7200.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]},
		"sounding_caves": {"refills_utc": now + 7200.0, "visits": 1, "spots": []}}
	s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	if not rested:
		s.crab.rest_until_utc = now + 900.0
	await open_home(s)
	main.travel.go()
	await until(func() -> bool: return main.travel.seated, "sitting between its eyes", 30.0)
	await wait(3.4)


func case_a_no_leaves_the_other_way_open() -> void:
	await _at_the_shoulder()
	sim.state.crab.whims.river_mouth = 9.0
	await _shown("sounding_caves")
	says("rather see River Mouth")
	sim.state.crab.leaves_utc = main.clock.now() + 72000.0  # As it would be one time in four.
	await _shown("sounding_caves")
	says("still wants to see River Mouth")
	await picture("asking_no")
	await _shown("river_mouth")
	await until(func() -> bool: return sim.is_walking(), "and it goes there when asked to", 10.0)


func case_a_yes_while_it_rests() -> void:
	await _at_the_shoulder(false)
	await _shown("river_mouth")
	says("once it has had a rest")
	check(sim.state.crab.leaves_utc - main.clock.now() < 1000.0, "and that is not tomorrow")
	await _shown("river_mouth")
	says("off to River Mouth")
	await picture("asking_rest")


func case_where_the_stones_are() -> void:
	await _at_the_shoulder()
	main.travel.leave()
	await wait(1.0)
	check("on the beach right here" in main.where_from("stone"), main.where_from("stone"))
	sim.state.places.grass_shoulder.spots[0].taken = true
	check("at River Mouth" in main.where_from("stone"), main.where_from("stone"))
	sim.state.places.green_pool = {"refills_utc": main.clock.now(), "visits": 1, "spots": []}
	main.hud.hush()
	main.nipper.idea = Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id == "water_dragon")[0]
	check("There are stones at River Mouth" in main.nipper._where_from(), "Nipper says so for the lizard: " + main.nipper._where_from())
	main.satchel.open()
	await wait(1.0)
	var pile := Vector2.ZERO
	for y in range(400, 844, 6):
		for x in range(0, 390, 6):
			if pile == Vector2.ZERO and main.hud.cloth.pile_at(Vector2(x, y)) == 1:
				pile = Vector2(x + 6, y + 6)
	check(pile != Vector2.ZERO, "the stones in the satchel can be touched")
	await tap_at(pile)
	await wait(0.5)
	says("There are stones at River Mouth")
	await picture("asking_stone")
