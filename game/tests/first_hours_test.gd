extends "res://tests/faults.gd"
## What pretend newcomers got lost in during their first half hour, by touch where it matters.
##   scripts/test.py first_hours


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func ids() -> Array:
	return Guide.ideas(sim, main.clock.now()).map(func(i: Dictionary) -> String: return i.id)


## A quokka that has been met and wants a bowl.
func thirsty(s: Dictionary) -> void:
	s.visit.number = 3
	s.steps_seen.append("got")
	s.bag.materials = {"driftwood": 9, "stone": 0, "fibre": 9}


func met_quokka() -> Dictionary:
	var c := Kin.arrive(sim, main.clock.now())
	Kin.meet(sim, c, main.clock.now())
	return c


## Somebody made a Water bowl for it, and it looked at the ground where a bowl might be.
func case_a_thirsty_quokka_drinks_from_a_water_bowl() -> void:
	await home_at("long_sand", thirsty)
	var c := met_quokka()
	await until(func() -> bool: return not main.kin.out.ones.is_empty(), "it is in the garden", 30.0)
	sim.state.bag.stored_items.append({"id": "water_bowl", "from_place": "long_sand", "skin": null})
	var bowl := {}
	for at: Vector2i in [Vector2i(3, 3), Vector2i(2, 3), Vector2i(3, 2), Vector2i(4, 3), Vector2i(2, 4)]:
		if bowl.is_empty():
			bowl = sim.place_stored("water_bowl", at, 0, main.clock.now())
	check(not bowl.is_empty(), "there is room for the bowl")
	main.home.refresh()
	await until(func() -> bool: return main.kin.out.ones[0].act == "drink", "it goes and drinks", 60.0)
	await until(func() -> bool: return "One of its own" in main.hud.toast_text(), "and one says why it could still do with another", 30.0)
	await picture("sips")
	check(Kin.wish(sim, c) == "bowl", "a bowl of its own is still to be made")


## The wish they chose at home is the one they find on the beach, down to what is missing, and it stays.
func case_what_was_chosen_stays_on_the_beach() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		thirsty(s)
		s.places.long_sand.spots = [{"kind": "stone", "taken": false}, {"kind": "driftwood", "taken": false}, {"kind": "stone", "taken": false}, {"kind": "stone", "taken": false}])
	met_quokka()
	main.arrivals.know_all()
	main.nipper._rethink()
	main.nipper.choose(main.nipper.key_of(["kin_stuff"]))
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	await until(func() -> bool: return main.nipper.idea.id == "kin_find", "the wheel is still what this is about: %s" % main.nipper.idea.id, 10.0)
	check(main.nipper.idea.kind == "stone", "and it is stones that are missing")
	await wait(Nipper.STAYS + 15.0)
	check(main.nipper.idea.id == "kin_find", "a while later as well: %s" % main.nipper.idea.id)
	await picture("chosen")


## Behind the beach the count begins again, so the line says that it is about another place.
func case_the_dunes_are_counted_apart() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 3)
	sim.go_ashore(main.clock.now())
	sim.walk_in(main.clock.now())
	var i: int = ids().find("gather_in")
	check("gather" not in ids(), "not by the same words: %s" % [ids()])
	if check_has(i):
		check("Dunes" in main.nipper._row(Guide.ideas(sim, main.clock.now())[i]).text, "it names the place")


func check_has(at: int) -> bool:
	check(at >= 0, "there is something to pick up: %s" % [ids()])
	return at >= 0


## Nobody is asked for stones for a frog they have never heard of.
func case_nobody_asks_for_a_stranger() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("got"))
		s.steps_seen.append("got")
		s.creatures.erase("tree_frog")
		s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id != "water_bowl")
		s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
		s.places.river_mouth = {"refills_utc": s.last_seen_utc + 9000.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]})
	sim.go_ashore(main.clock.now())
	sim.state.places.river_mouth.spots = [{"kind": "stone", "taken": false}]
	check("wanted" not in ids(), "nothing is asked for a stranger: %s" % [ids()])
	sim.mark_seen("got:animal_tree_frog:tree_frog")
	check("wanted" in ids(), "once Nipper has told about it, it is: %s" % [ids()])


## From the seat its eye is often out of the picture, and flowers let go there went back in the satchel without a word.
func case_a_present_from_the_seat() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 2
		s.crab.gifts = 0
		s.bag.gifts = {"pigface": 2})
	main.nipper._rethink()
	main.nipper.choose(main.nipper.key_of(["give"]))
	main.hud.cloth.open = false
	await wait(1.0)
	main.travel.go()
	await until(func() -> bool: return main.travel.seated and not main.travel.busy, "on the seat", 30.0)
	await wait(1.5)
	check(main.nipper.idea.id == "give", "the present is still at the top: %s" % main.nipper.idea.id)
	if await pick_from_cloth("gift", "pigface"):
		await wait(0.3)
		await picture("from_the_seat")
		touch(Vector2(195, 330), false)
		await wait(1.0)
	check(int(sim.state.crab.gifts) == 1, "it takes the flowers")


## Whoever wants to fish can on their first evening. It used to hang there only on the second visit.
func case_the_cup_is_out_after_the_first_beach() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 1
		s.steps_seen.erase("shore")
		s.erase("quiet"))
	var cup: Pastime = main.pastimes.named("cup")
	check(not cup._root.visible and not Guide.cup_is_out(sim), "not before there has been a beach")
	sim.mark_seen("about_the_sea")
	check("cup" not in ids(), "and nobody is sent to it: %s" % [ids()])
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and up again", 60.0)
	check(cup._root.visible, "there it hangs")
	check("cup" in ids(), "somebody who asked the sea is told where: %s" % [ids()])
	await wait(4.0)
	cup.start()
	await wait(1.0)
	check(main.pastimes.now == cup, "and it can be used")
	cup.kept().seen = ["octopus"]
	check("cup" not in ids(), "after the first catch it is no longer brought up")


## A look at the page is not the same as being told, so it doesn't make a stranger ask for things.
func case_a_look_at_the_page_introduces_nobody() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("got"))
		s.steps_seen.append("got")
		s.creatures.erase("tree_frog")
		s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id != "water_bowl"))
	check(Tasks.open(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "animal_tree_frog"), "the frog is on the page")
	main.hopes.open_page()
	await wait(0.5)
	main.hud.close()
	check(not sim.seen("got:animal_tree_frog:tree_frog"), "but nobody has told them about it")


## The view used to swing round to his idea under somebody who was looking about, again and again.
func case_he_does_not_turn_the_view_under_a_finger() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 2)
	var nipper: Nipper = main.nipper
	await until(func() -> bool: return nipper._calm >= 0.9 and nipper._queue.is_empty(), "it is quiet", 60.0)
	for touched: bool in [true, false]:
		nipper._looked_in = 0
		nipper._told = 1
		nipper._still = 999.0
		nipper._said_once.clear()
		main.travel.untouched = 1.0 if touched else Nipper.STILL + 1.0
		nipper._look_in()
		check(nipper._looked_in == 1, "he has looked in")
		check(nipper._said_once.has("shown " + nipper._key(nipper.idea)) != touched, "and shows it only to somebody who sits still")


## Slow hands have time to touch it twice, and what lies there is a word also on the way up.
func case_going_up_waits_for_slow_hands() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 4)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	main.nipper.idea = {"id": "gather", "at": "pickup", "have": 0, "need": 1}
	main.ashore._touch_crab(Vector2(195, 300))
	await wait(14.0)
	main.nipper.idea = {"id": "gather", "at": "pickup", "have": 0, "need": 1}
	main.ashore._touch_crab(Vector2(195, 300))
	check(main.mode == main.Mode.MOVING, "a second touch after a quarter of a minute goes up")
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home again", 60.0)
	var said: String = main.nipper._row({"id": "wanted", "at": "pickup", "words": {"who": "green tree frog"}, "kind": "stone", "have": 0, "need": 1}).text
	check("{" not in said, "no bare brackets: %s" % said)
