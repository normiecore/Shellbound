extends "res://tests/faults.gd"
## In the satchel, where things are made, and on every other tray there is always something to touch that says what comes next.


## A quiet home some weeks in, holding only these: things as [id, across, along].
func calm(items := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.full(sim.content).steps_seen
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


func cloth() -> Cloth:
	return main.hud.cloth


func satchel() -> void:
	await until(func() -> bool: return main.hud.satchel_shown(), "the satchel shows", 20.0)
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth().open and cloth().out > 0.95, "it opens", 5.0)


func choose(kind: String, id: String) -> void:
	var at := cloth().things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(at >= 0, "%s %s lies in it" % [kind, id])
	if at < 0:
		return
	cloth().slide = clampf((at - 1) * Cloth.each(), 0.0, cloth().widest())
	await tap_at(cloth().middle_of(at))
	await wait(0.2)


func says() -> String:
	return cloth().act.get("says", "")


func things(id: String) -> int:
	return sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == id).size()


## Nothing said that a thing has to be pulled up.
func case_the_satchel_can_be_used_by_touch_alone() -> void:
	await calm()
	sim.state.bag.seeds = {"pigface": 2}
	sim.state.bag.stored_items = [{"id": "lantern", "from_place": "long_sand", "skin": null}]
	sim.state.kitchen.dishes = {"berry_jam": 1}
	sim.state.bag.gifts = {"pigface": 1}
	await satchel()
	check(says() == "", "nothing is chosen yet")
	await choose("seed", "pigface")
	check(says() == "Plant", "a seed can be planted: " + says())
	await tap_act()
	await until(func() -> bool: return sim.state.home.plants.size() == 1, "it is in the ground", 5.0)
	check(not cloth().open and not main.hands.busy(), "and the hand is free")
	await wait(2.0)
	await satchel()
	await choose("stored", "lantern")
	check(says() == "Put it out", "a thing can be put out: " + says())
	await wait(1.0)
	await choose("stored", "lantern")  # Touching it again is as good as the button.
	await until(func() -> bool: return things("lantern") == 1, "it stands in the garden", 5.0)
	var at := Sim.tile_of(sim.state.home.items[0])
	check(at != main.walker.tile, "not on the player")
	await wait(2.0)
	await satchel()
	await choose("gift", "pigface")
	check(says() == "Give to Biscuit", "a flower can be given: " + says())
	await tap_act()
	await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) == 0, "it is given", 6.0)
	await wait(5.0)
	await satchel()
	await choose("dish", "berry_jam")
	check(not sim.state.kitchen.dishes.is_empty(), "touching food only says what it is")
	check(says() == "Eat", "and it can be eaten: " + says())
	await tap_act()
	await until(func() -> bool: return sim.state.kitchen.dishes.is_empty(), "then it is", 30.0)
	await until(func() -> bool: return main.cooking._bites <= 0.0, "all of it", 20.0)


func case_what_cannot_be_made_says_what_it_needs() -> void:
	await calm()
	sim.state.bag.materials = {"driftwood": 3, "stone": 0, "fibre": 0}
	main.satchel.open("making", "hammock")
	await wait(1.0)
	check(says() == "Needs 4 grass" or says().begins_with("Needs "), "the button says what is missing: " + says())
	await tap_act()
	check(cloth().open and main.hud.toast_text() != "", "and a touch on it where that is: " + main.hud.toast_text())
	await choose("made", "bench")
	check(says() == "Make", "there is enough for a bench: " + says())
	await tap_act()
	await until(func() -> bool: return things("bench") == 1, "it is made", 5.0)


## What has just been made is what the satchel is opened for.
func case_what_came_last_is_chosen_already() -> void:
	await calm()
	sim.state.bag.seeds = {"taro": 1}
	await satchel()
	await tap_at(Vector2(195, 250))
	await wait(1.0)
	sim.state.kitchen.dishes = {"berry_jam": 2}
	await satchel()
	check(says() == "Eat", "the jam is chosen: " + says())
	await tap_at(Vector2(195, 250))
	await wait(1.0)
	await satchel()
	check(says() == "", "but only once: " + says())
	await tap_at(Vector2(195, 250))


## A find has to go somewhere, and it says so.
func case_a_find_goes_on_a_table() -> void:
	await calm()
	sim.state.bag.keepsakes = ["k_key"]
	await satchel()
	await choose("keepsake", "k_key")
	await tap_act()
	check(cloth().open and "table" in main.hud.toast_text(), "it wants a table: " + main.hud.toast_text())
	await tap_at(Vector2(195, 250))
	await calm([["table", 3, 3]])
	sim.state.bag.keepsakes = ["k_key"]
	await satchel()
	await choose("keepsake", "k_key")
	await tap_act()
	await until(func() -> bool: return main.shelf.is_on(), "the table is looked at", 15.0)
	await until(func() -> bool: return not main.shelf.is_on() or cloth().out > 0.95, "with the find under it", 5.0)
	await tap_at(Vector2(195, 60))
	await wait(2.0)


## A touch beside the pot used to cook whatever was in it.
func case_nothing_cooks_by_mistake() -> void:
	await calm([["fire_ring", 2, 2]])
	sim.state.bag.gifts = {"taro": 2}
	sim.state.home.items[0].on = true
	main.cooking._fire = int(sim.state.home.items[0].uid)
	main.satchel.open("cooking")
	await wait(1.0)
	await choose("food", "taro")
	check(says() == "Cook it" or says() == "Cook roast taro", "it can be cooked: " + says())
	await tap_at(Vector2(30, 160))
	await wait(0.5)
	check(not cloth().open and not main.cooking.busy() and int(sim.state.bag.gifts.taro) == 2, "a touch beside it puts everything back")


func more_button(what: String) -> void:
	check(cloth().more.has(what), "there is a small button for it: %s" % what)
	await tap_at(cloth().position + cloth().more_box(what).get_center())
	await wait(0.3)


## Asked for: craft or cook a few of the same thing in one go.
func case_several_are_made_or_cooked_at_once() -> void:
	await calm([["fire_ring", 3, 3]])
	sim.state.bag.materials = {"driftwood": 30, "stone": 30, "fibre": 30}
	sim.mark_seen("made")
	main.satchel.open("making", "bench")
	await wait(0.8)
	var cost: int = int(sim.content.objects.bench.cost.driftwood)
	await more_button("many")
	await more_button("many")
	check(says() == "Make 3", "the button says how many: " + says())
	await tap_act()
	await wait(1.5)
	check(things("bench") == 1 and sim.stored_count("bench") == 2, "one stands there and two wait in the satchel")
	check(int(sim.state.bag.materials.driftwood) == 30 - 3 * cost, "and all three are paid for")
	sim.state.bag.gifts = {"taro": 4}
	main.satchel.open("cooking")
	await wait(0.8)
	main.cooking.pot.assign(["taro"])
	main.satchel.fill()
	await more_button("many")
	await more_button("many")
	await tap_act()
	await wait(0.5)
	check(int(sim.state.bag.gifts.get("taro", 0)) == 1, "three were cooked in one go: %s" % [sim.state.bag.gifts])
	check(sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0) >= 3, "and there are bowls for each")


## Asked for: see furniture at home before spending materials.
func case_a_thing_is_seen_at_home_before_it_is_paid_for() -> void:
	await calm()
	sim.mark_seen("made")
	sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	main.satchel.open("making", "bench")
	await wait(0.8)
	await more_button("see")
	await wait(0.8)
	check(main.trying.id == "bench" and things("bench") == 0 and main.trying._out >= 0.99, "it stands there to be looked at")
	await tap_at(main.trying._make_box().get_center())
	check(main.trying.id == "bench" and "still needs" in main.hud.toast_text(), "short of wood, it says so: " + main.hud.toast_text())
	var spot: Vector2i = main.trying._job.fits.filter(func(t: Vector2i) -> bool: return t != main.trying.tile and Vector2(t - main.trying.tile).length() < 2.5 and Rect2(20, 120, 350, 400).has_point(on_screen(main.home.to_global(main.home.tile_middle(t)))))[0]
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(spot))))
	check(main.home.thing_middle("bench", main.trying.tile, main.trying.turn, false).distance_to(main.home.tile_middle(spot)) < 1.2, "it goes where the garden is touched")
	await tap_at(main.trying._turn_box().get_center())
	check(main.trying.turn == 1, "and turns")
	sim.state.bag.materials = {"driftwood": 30, "stone": 30, "fibre": 30}
	var where: Vector2i = main.trying.tile
	await tap_at(main.trying._make_box().get_center())
	await wait(1.0)
	check(main.trying.id == "" and things("bench") == 1 and Sim.tile_of(thing("bench")) == where and int(thing("bench").turn) == 1, "then it is made on that very spot")
	check(int(sim.state.bag.materials.driftwood) < 30 and not main.hud.building, "and paid for")
	main.satchel.open("making", "bench")
	await wait(0.8)
	await more_button("see")
	await wait(0.8)
	var had := JSON.stringify(sim.state.bag.materials)
	await tap_at(main.trying._closer())
	await wait(0.5)
	check(main.trying.id == "" and things("bench") == 1 and JSON.stringify(sim.state.bag.materials) == had, "closed, it costs nothing")


## Asked for: the most used things at the front.
func case_what_is_used_most_lies_at_the_front() -> void:
	await calm()
	sim.state.bag.seeds = {}
	for id: String in sim.content.plants.keys().slice(0, 9):
		sim.state.bag.seeds[id] = 2
	sim.state.kitchen.dishes = {"berry_jam": 1}
	var last: String = sim.state.bag.seeds.keys()[-2]
	await satchel()
	check(cloth().things[0].id != last, "at first it lies wherever it does")
	main.satchel._roll_up()
	await wait(0.6)
	for i in 2:
		Handy.used(sim, "seed", last)
	await satchel()
	check(cloth().things[0].kind == "seed" and cloth().things[0].id == last, "used twice, it lies first: %s" % [cloth().things.map(func(t: Dictionary) -> String: return t.id)])
	for i in 45:
		Handy.used(sim, "dish", "berry_jam")
	check(sim.state.handy.size() == 1, "and what is no longer used is forgotten: %s" % [sim.state.handy])
