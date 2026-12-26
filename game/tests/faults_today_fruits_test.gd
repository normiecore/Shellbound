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


func sim_free() -> Vector2i:
	for x in 8:
		for y in 6:
			if sim.can_plant(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(0, 0)
