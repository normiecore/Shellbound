extends "res://tests/faults.gd"
## Animals and small crabs: what they ask for can be done, what is said about them is so, and whoever moved in can be seen.


## One that has met the player, has a bowl, a nest and a name, and would like something today.
func small_one(want: String) -> Dictionary:
	var now: float = main.clock.now()
	var c := Kin.arrive(sim, now)
	Kin.meet(sim, c, now)
	c.merge({"name": "Dot", "made": {"bowl": 1.0, "nest": 1.0}, "want": want, "day": Crabs.day_of(now)}, true)
	return c


func case_a_stale_bowl_can_be_filled() -> void:
	await quiet_home([["clay_bowl", 3, 3]])
	var bowl := thing("clay_bowl")
	bowl.look = {"rings": Pottery.low(Pottery.lump()), "glaze": "", "bands": [], "full": true}
	var c := small_one("water")
	await until(func() -> bool: return is_instance_valid(main.kin.out) and not main.kin.out.ones.is_empty(), "it is about")
	main.kin.at_bowl(int(bowl.uid))
	check(c.pleased and Kin.wish(sim, c) == "", "a bowl that came full out of the satchel is filled afresh")
	check(bowl.look.full, "and is full")


func case_unripe_food_is_not_asked_for() -> void:
	await quiet_home([["clay_bowl", 3, 3]])
	var c := small_one("food")
	sim.state.bag.gifts = {}
	var id: String = Kin.likes(c)[0]
	var plant := {"uid": sim._uid(), "id": id, "tile": [1, 1], "planted_utc": 0.0, "from_place": "long_sand", "stage": sim.content.rules.growth_stages, "stage_ready_utc": null, "cared_this_stage": true, "gift_ready_utc": main.clock.now() + 9000.0}
	sim.state.home.plants.append(plant)
	main.home.refresh()
	check(Kin.wish(sim, c) == "stroke", "nothing to eat yet, so it would like a stroke")
	plant.gift_ready_utc = main.clock.now() - 900.0
	check(Kin.wish(sim, c) == "food", "once something is ripe it may ask")


func case_whoever_moved_in_can_be_seen() -> void:
	for pair: Array in [["flying_fox", "photo_line"], ["flying_fox", "bunting"], ["water_dragon", "sand_garden"], ["gull", "flag"]]:
		await quiet_home([[pair[1], 3, 3]])
		sim.state.creatures = {pair[0]: {"step": "settled", "since_utc": main.clock.now() - 9.0, "home_uid": null}}
		main.home.refresh()
		main.home.show_animals()
		await wait(1.0)
		var node: Node3D = main.home.animals[pair[0]]
		var there: Vector3 = main.home.things[int(thing(pair[1]).uid)].global_position
		check(node.visible and node.global_position.distance_to(there) < 3.0, "%s with %s" % pair)
		if pair[0] == "gull":
			check(node.global_position.y - there.y > 2.5, "on top of the pole, not in the air beside it")


func case_the_page_says_what_somebody_misses() -> void:
	await quiet_home([["flat_stone", 3, 3]])
	var c := Kin._new(sim, "water_dragon", "settled", main.clock.now(), {"creature": "water_dragon", "name": "Slate", "met": true})
	check(Kin.misses(sim, c) == "", "with a stone there is nothing to say")
	sim.state.home.items.clear()
	main.home.refresh()
	main.wildlife.open_page()
	await wait(0.3)
	check(KinBook.tab == KinBook.MINE, "the book opens at whoever lives here")
	main.crabs.book.show_one(int(c.uid))
	await wait(0.3)
	check(words().contains("nowhere for Slate in the garden just now. This would do: a flat stone"), "its page says what would bring it back")
	main.hud.close()
	for id: String in Kin.SEATS:
		check(sim.content.creatures.has(id) and Kin.data.page.seats.has(Kin.SEATS[id]), "there are words for %s" % id)


func case_a_resting_crab_is_asked_out_first() -> void:
	await quiet_home([["crab_nook", 1, 1]])
	var id: String = sim.crabs.kinds.keys()[0]
	var c := {"uid": 1, "kind": id, "glaze": 0, "name": "Bob", "met_utc": 1.0, "met_at": "long_sand", "age": "little", "shell": "", "shared": 999, "last_day": "", "extra_day": "", "ready_utc": null, "for_uid": -1, "keeps": [], "out": false}
	sim.crabs.data.mine = [c]
	main.crabs.open_book("mine")
	await wait(0.3)
	main.crabs.book.show_crab(1)
	await wait(0.3)
	check(words().contains("Ask it out into the garden, and leave"), "it says what to do first")
	c.out = true
	main.crabs.book.show_crab(1)
	await wait(0.3)
	check(words().contains("left on the ground at home, would do"), "one that is out needs only the shell")
	for kind: Dictionary in sim.crabs.kinds.values():
		if kind.has("sure_way") and kind.where.size() > 1:
			check(main.crabs.book.hint(kind).contains("Then look around ") == kind.where.any(func(p: String) -> bool: return sim.content.places.has(p)), "the hint for %s says where" % kind.name)
	main.hud.close()


func case_a_shell_indoors_says_where_it_works() -> void:
	await quiet_home([["hut", 3, 3]])
	for t: Dictionary in sim.state.home.items:
		main.rooms.enter(t)
	await until(func() -> bool: return main.rooms.on() and main._page <= 0.05, "through the door")
	await wait(0.5)
	var shell := {}
	for t: Vector2i in sim.tiles_of(sim.state.home.terraces[0]):
		if sim.can_place("shell_smooth", t, 0):
			shell = {"id": "shell_smooth", "from_place": "long_sand", "skin": null, "uid": sim._uid(), "tile": [t.x, t.y], "turn": 0, "placed_utc": 1.0, "placed_at": "long_sand", "memory": null}
			break
	sim.state.home.items.append(shell)
	main.home.refresh()
	await wait(0.3)
	main.crabs.touch_thing(shell)
	await wait(0.2)
	check(main.hud.toast_text().contains("out in the garden"), "it isn't promised that a crab moves in: %s" % main.hud.toast_text())
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main._page <= 0.05, "out again")


func words() -> String:
	return " ".join(main.crabs.book.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text))
