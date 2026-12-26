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
