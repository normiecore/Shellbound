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
