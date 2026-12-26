extends "res://tests/faults.gd"
## Small promises about growing things that nobody had reported broken: what is said ashore about a seed, where a seed goes
## when a pot asked for it, what a bed says of itself, and whether what is said about weed, bees and the creek is so.


func calm_down() -> void:
	main.hud.hush()
	main.hud.cloth.open = false
	main.ideas_on = false
	main.nipper.body.visible = false
	await wait(0.6)


## Touches a kind of thing in the open satchel.
func choose(kind: String) -> void:
	var i: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)
	check(i >= 0, "the satchel has a " + kind)
	if i >= 0:
		main.satchel._choose(main.hud.cloth.things[i], i)
		await wait(0.4)


## On Long Sand beside the field, with this many rows ploughed and nothing in them.
func by_the_field(rows: int) -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.fields = {"plough": true, "at": {"long_sand": {"rows": rows, "beds": {}}}}
		s.bag.seeds = {"pigface": 4}
		s.steps_seen = Homes.full(main.content).steps_seen)
	await down()
	await wait(2.0)
	main.walker.enter(Vector2i(19, 7), main.shore.at, main.shore.can_walk)
	await wait(1.0)
	await calm_down()


func case_a_seed_ashore() -> void:
	await by_the_field(0)
	main.satchel.open()
	await wait(0.6)
	await choose("seed")
	check(main.hud.toast_text() == main.words.hints.plant_later, "with no bed here, a seed is for later: " + main.hud.toast_text())
	await by_the_field(1)
	main.satchel.open()
	await wait(0.6)
	await choose("seed")
	check(main.hud.toast_text() == main.words.hints.bed_here, "beside an empty bed, it is said that a seed can go in: " + main.hud.toast_text())


## The button used to put it on the nearest free ground, wherever the pot stood.
func case_a_pot_gets_what_it_asked_for() -> void:
	await quiet_home([["pot", 4, 1], ["trough", 0, 4]])
	sim.state.bag.seeds = {"pigface": 3}
	main.walker.enter(Vector2i(1, 1), main.home.tile_middle, main.open_at_home)
	for id: String in ["pot", "trough"]:
		await calm_down()
		await tap_at(on_screen(main.home.things[int(thing(id).uid)].global_position + Vector3(0, 0.3, 0)))
		await until(func() -> bool: return main.hud.cloth.open, "an empty %s opens the satchel" % id)
		await choose("seed")
		main.satchel._do()
		await wait(2.0)
		var plant: Dictionary = sim.state.home.plants[-1] if not sim.state.home.plants.is_empty() else {}
		check(not plant.is_empty() and Sim.tile_of(plant) in sim.cells(id, Sim.tile_of(thing(id)), 0), "Plant puts the seed in the %s: %s" % [id, plant.get("tile")])
	await calm_down()
	main.satchel.open()
	await wait(0.6)
	await choose("seed")
	main.satchel._do()
	await wait(2.0)
	check(sim.item_at(Sim.tile_of(sim.state.home.plants[-1])).is_empty(), "from the satchel alone it goes on open ground, as before")
