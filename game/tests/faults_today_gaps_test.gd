extends "res://tests/gaps_test.gd"
## Faults around putting back what was picked, the recipes, and the pages that came with them.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["two_quick_touches_on_put_back"]))


class Cloud extends Node:
	func ask(_what: String, _with := {}) -> bool:
		return true


func with_dishes(state: Dictionary, made: Array) -> Dictionary:
	state.kitchen = {"dishes": {}, "recipes_utc": {}, "fed_until_utc": null, "hot_until_utc": null}
	for id: String in made:
		state.kitchen.recipes_utc[id] = GameClock.time() - 100.0
	return state


func case_two_quick_touches_on_put_back() -> void:
	var s := ripe([Vector2i(3, 2)])
	await open_home(s)
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(await spot(int(plant.uid)))
	await until(func() -> bool: return not sim.has_gift(plant, main.clock.now()), "a touch picks it", 15.0)
	var at := await wait_for_token("back")
	# What was moved a while ago, as Arrange.moved leaves it.
	main.arrange._undo = [{"uid": int(plant.uid), "tile": Vector2i(1, 3), "turn": 0, "id": plant.id}]
	main.arrange._undo_of = -1
	for i in 2:
		touch(at, true)
		await process_frame
		touch(at, false)
		await process_frame
	await wait(0.5)
	check(sim.has_gift(plant, main.clock.now()), "it is put back")
	check(Sim.tile_of(plant) == Vector2i(3, 2), "and the second touch does nothing to where it stands: %s" % [plant.tile])
