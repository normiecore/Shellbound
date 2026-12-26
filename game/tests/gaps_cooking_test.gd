extends "res://tests/faults.gd"
## Small promises about food: every cup of tea has a word of its own, nothing is taken off a shelf by a mouth that is full,
## what is laid can be taken back, and what is said about making a dish again is true.


func said() -> String:
	return main.hud.toast_text()


func case_every_cup_of_tea_has_a_word() -> void:
	for id: String in main.content.plants:
		if Kitchen.is_edible(main.content, id):
			check(main.furniture.sets.kitchen.line("tea_" + id) != "", "tea made with %s says something" % id)


func case_one_mouthful_at_a_time() -> void:
	await quiet_home([["pantry", 2, 2]])
	sim.state.kitchen.dishes = {"roast_taro": 3}
	var pantry := thing("pantry")
	Holds.put(sim, pantry, "dish", "roast_taro", main.clock.now())
	main.cooking.eat("roast_taro")
	await until(func() -> bool: return main.cooking.is_eating(), "they eat")
	main.hud.hush()
	main.cooking.eat("roast_taro")
	check("One mouthful" in said(), "another has to wait, and it says so")
	main.furniture.sets.kitchen.take(pantry, 0)
	check(Holds.count(pantry) == 1 and Kitchen.bowls(sim, "roast_taro") == 1, "and stays on its shelf")
	await until(func() -> bool: return not main.cooking.is_eating(), "eaten")


func case_what_is_laid_comes_back() -> void:
	await quiet_home([["dining_table", 2, 2], ["kitchen_counter", 2, 4]])
	for id: String in ["dining_table", "kitchen_counter"]:
		var set_of: Node = main.furniture.sets.dining if id == "dining_table" else main.furniture.sets.kitchen
		sim.state.kitchen.dishes = {"roast_taro": 9}
		var on := thing(id)
		for i: int in Holds.ROOM[id]:
			set_of.put(on, "dish", "roast_taro")
		check(Holds.count(on) == Holds.ROOM[id], "%s is full" % id)
		set_of.choose(on)
		await wait(0.5)
		var back: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "back")
		check(main.hud.cloth.open and back.size() == 1, "%s offers to give it all back" % id)
		check(main.hud.cloth.things[0].kind == "back", "where it is seen at once")
		if not back.is_empty():
			set_of.act(back[0])
		check(Holds.count(on) == 0 and Kitchen.bowls(sim, "roast_taro") == 9, "%s has given it all back" % id)
		main.hud.close()
		await wait(0.5)


func words_on_page() -> Array:
	return main.crabs.book.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text.trim_suffix("."))


func case_what_a_recipe_says() -> void:
	await quiet_home()
	for dish: String in Kitchen.dishes():
		sim.state.kitchen.recipes_utc[dish] = main.clock.now()
	main.cooking.open_page()
	await wait(0.5)
	for dish: String in ["pot_luck", "island_crumble", "two_island_tart", "far_shores_punch"]:
		main.crabs.book.show_one(dish)
		await wait(0.1)
		var all := words_on_page()
		for line: String in all:
			check(all.count(line) == 1, "%s says it once: %s" % [dish, line])
		check(dish == "pot_luck" or main.words.recipes.any not in all, "%s says what goes in it" % dish)
	main.crabs.close_book()


func case_where_the_fire_is() -> void:
	await quiet_home()
	sim.state.bag.gifts = {"taro": 5}
	check(main.cooking.why_not("roast_taro") == main.words.recipes.fire, "with no fire anywhere, one is needed")
	sim.state.bag.stored_items = [{"id": "fire_ring", "from_place": "long_sand", "skin": null}]
	check("satchel" in main.cooking.why_not("roast_taro"), "one in the satchel is only to be put out: " + main.cooking.why_not("roast_taro"))
	sim.state.rooms["1"] = {"items": [{"id": "stove", "uid": 900, "tile": [0, 0], "turn": 0, "from_place": "long_sand", "skin": null}], "plants": [], "terraces": ["room_hut"], "next_uid": 901, "style": 0}
	check("another room" in main.cooking.why_not("roast_taro"), "one in a house is told of: " + main.cooking.why_not("roast_taro"))
	sim.state.rooms.erase("1")


func case_a_dish_away_from_home() -> void:
	await home_at("long_sand")
	sim.state.kitchen.dishes = {"roast_taro": 2}
	await down()
	main.satchel._tell({"kind": "dish", "id": "roast_taro"})
	check("pull" not in said() and "a few hours" in said(), "on a beach it says what it does, and not to pull it up: " + said())


func case_a_recipe_that_is_short() -> void:
	await quiet_home([["fire_ring", 3, 2]])
	sim.state.bag.gifts = {}
	sim.state.kitchen.recipes_utc = {"roast_taro": main.clock.now()}
	main.sim.switch(thing("fire_ring"))
	main.cooking._fire = int(thing("fire_ring").uid)
	main.satchel.open("cooking")
	await wait(0.5)
	var at: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "recipe")
	check(at >= 0, "the recipe is on the cloth")
	if at >= 0:
		main.satchel._choose(main.hud.cloth.things[at], at)
		check("pick" in said(), "it says how to get what is missing: " + said())
	main.hud.close()


func case_red_flowers_are_called_ginger() -> void:
	await quiet_home([["fire_ring", 3, 2]])
	sim.state.bag.gifts = {"ginger": 2}
	var out := []
	Guide._things_to_try(sim, out)
	for idea: Dictionary in out:
		if idea.id == "cook_new":
			check("ginger" in str(idea), "Nipper calls it what the pot does: " + str(idea))
	check(out.any(func(i: Dictionary) -> bool: return i.id == "cook_new"), "there is something new to try")
