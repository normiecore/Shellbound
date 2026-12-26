extends "res://tests/faults.gd"
## Faults found on 26 December in each home's own fruit: what is cooked from it, what counts as a tree, and what is in mind.


func fresh_home() -> void:
	var s := Homes.full(sim.content)
	await open_home(s)


## The recipe book said of a tart that only fruit from two islands makes: "Whatever was in the pot at the time".
func case_the_book_says_what_island_dishes_are_made_of() -> void:
	await fresh_home()
	for id: String in Kitchen.dishes():
		var islands := int(Kitchen.about(id).get("islands", 0))
		if islands == 0:
			continue
		sim.state.kitchen.recipes_utc[id] = main.clock.now()
		for says: String in [main.cooking.made_from(id), main.cooking.why_not(id)]:
			check("island" in says and not says.begins_with(main.words.recipes.any), "%s: %s" % [id, says])
	check(main.cooking.made_from("pot_luck") == main.words.recipes.any, "a pot of odds and ends is still that")


## Somebody asked for a tree, any tree, and a grown mango tree wasn't one. Nor was it the cup's first tree.
func case_every_tree_is_a_tree() -> void:
	await fresh_home()
	var trees: Array = sim.content.plants.keys().filter(func(id: String) -> bool: return "tree" in sim.content.plants[id].tags)
	for id: String in trees:
		sim.state.home.items = []
		sim.state.home.plants = []
		sim.state.events = []
		check(not Favours.is_met(sim, "f_tree"), "no tree yet")
		sim._event("grown", id, main.clock.now())
		var plant := sim._add_plant(id, Vector2i(2, 3), "long_sand", main.clock.now())
		plant.merge({"stage": 2, "stage_ready_utc": null, "gift_ready_utc": main.clock.now()}, true)
		check(Favours.is_met(sim, "f_tree"), "a grown %s is the tree that was asked for" % id)
		check(Deeds.met(sim, Cups.all().first_tree.after), "and the first tree: %s" % id)
	await fresh_home()


## The last one given away left "Plant the fig tree seed" in mind, with no seed to plant until the next visit.
func case_a_seed_that_is_not_there_is_not_asked_for() -> void:
	await fresh_home()
	sim.state.fruits = {"own": ["fig"], "visit": int(sim.state.visit.number), "gave": true}
	sim.state.bag.seeds.erase("fig")
	var asks := func() -> Array: return Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "fruit_fig")
	check(not Fruits.is_planted(sim, "fig") and asks.call().is_empty(), "nothing to plant, so nothing is said of it: %s" % [asks.call()])
	sim.state.visit.number = int(sim.state.visit.number) + 1
	Fruits.step(sim)
	check(asks.call().size() == 1 and not asks.call()[0].done, "the next seed is in mind")
	sim.state.bag.seeds.erase("fig")
	sim._add_plant("fig", sim_free(), "long_sand", main.clock.now())
	check(asks.call().size() == 1 and asks.call()[0].done, "and done once it is in the ground")
	await fresh_home()


## A touch on the home's own tree said "Fig tree from Long Sand", just after hearing that no beach has one.
func case_our_own_tree_is_not_from_a_beach() -> void:
	await fresh_home()
	sim.state.home.items = []
	sim.state.home.plants = []
	for id: String in ["fig", "taro"]:
		var plant := sim._add_plant(id, sim_free(), "long_sand", main.clock.now())
		main.home.refresh()
		var said := []
		for i in 5:
			main._touch_thing(plant)
			said.append(main.hud.toast_text())
		var where := said.filter(func(l: String) -> bool: return "planted on" in l)
		check(where.size() > 0 and where.all(func(l: String) -> bool: return ("Long Sand" in l) == (id == "taro")), "%s: %s" % [id, said])
	await fresh_home()


func sim_free() -> Vector2i:
	for x in 8:
		for y in 6:
			if sim.can_plant(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(0, 0)
