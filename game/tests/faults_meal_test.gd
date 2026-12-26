extends "res://tests/gaps_test.gd"
## What eating brings: the bowl over the satchel, what it says, somebody for the crumbs, and the find after a stew.


func _init() -> void:
	if OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["the_bowl_says_what_the_meal_does", "crumbs_bring_somebody", "a_picked_find_thanks_the_stew"]))


func with_dish(state: Dictionary, dish: String) -> Dictionary:
	state.kitchen = {"dishes": {dish: 2}, "recipes_utc": {dish: GameClock.time() - 100.0}, "fed_until_utc": null, "hot_until_utc": null}
	return state


func who_is_here() -> int:
	var home: Critters = main.wildlife.at_home
	return (home.ones + home._coming + home._due).size() if home else 0


func eat(dish: String) -> void:
	main.cooking.eat(dish)
	await until(func() -> bool: return Kitchen.is_fed(sim, main.clock.now()) and not main.cooking.is_eating(), "%s is eaten" % dish, 30.0)


func case_the_bowl_says_what_the_meal_does() -> void:
	await open_home(with_dish(garden([["bench", 5, 3]], []), "ginger_tea"))
	sim.mark_seen("ate")
	check(not main.hud.meal.visible, "no bowl before a meal")
	await eat("ginger_tea")
	check("warm" in main.hud.toast_text(), "the first of a kind says what it does: %s" % main.hud.toast_text())
	await until(func() -> bool: return main.hud.meal.modulate.a >= 1.0, "the bowl is there", 10.0)
	main.hud.hush()
	await tap_at(main.hud.meal.position + main.hud.meal.size * 0.5)
	await wait(0.3)
	check(main.hud.toast_text().begins_with("Ginger tea. It keeps you warm"), "a touch says it again: %s" % main.hud.toast_text())
	check(not main.hud.cloth.open, "and doesn't open the satchel")
	Kitchen.eaten(sim, main.clock.now(), "cliff_salad")
	await tap_at(main.hud.meal.position + main.hud.meal.size * 0.5)
	await wait(0.3)
	check("grows much faster" in main.hud.toast_text() and "still warmth" in main.hud.toast_text(), "both are told: %s" % main.hud.toast_text())
	sim.state.kitchen.fed_until_utc = main.clock.now() - 1.0
	await until(func() -> bool: return not main.hud.meal.visible, "and it goes by itself", 10.0)


func case_crumbs_bring_somebody() -> void:
	await open_home(with_dish(garden([["bench", 5, 3]], []), "berry_cakes"))
	sim.mark_seen("water")
	sim.mark_seen("ate")
	await wait(3.0)
	var before := who_is_here()
	await eat("berry_cakes")
	await wait(2.0)
	check(who_is_here() == before + 1, "one more has come: %d, then %d" % [before, who_is_here()])
	await eat("berry_cakes")
	await wait(2.0)
	check(who_is_here() <= before + 1, "a second cake brings nobody else")


func case_a_picked_find_thanks_the_stew() -> void:
	await open_home(with_dish(garden([], []), "shore_stew"))
	Kitchen.eaten(sim, main.clock.now(), "shore_stew")
	main.ashore.go_down()
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.SHORE, "ashore", 40.0)
	await wait(2.0)
	var spots: Array = sim.state.places[main.shore.place].spots
	var index := spots.find_custom(func(s: Dictionary) -> bool: return s.get("stew") == true)
	check(index >= 0, "a find for the stew lies there")
	if index >= 0:
		main.ashore._take(main.shore, index)
		await wait(1.0)
		check("stew" in main.hud._got.text, "it says why: %s" % main.hud._got.text)
