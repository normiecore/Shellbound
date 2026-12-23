extends "res://tests/faults.gd"
## The first ten minutes, left half way, taken in another order, or hurried.


func seedling() -> Vector2:
	return on_screen(main.home.things[int(sim.state.home.plants[0].uid)].global_position + Vector3(0, 0.3, 0))


func thing_called(id: String) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]


func spot_of(thing: Dictionary) -> Vector2:
	return on_screen(main.home.things[int(thing.uid)].global_position + Vector3(0, 0.3, 0))


func wake() -> void:
	await tap_at(Vector2(200, 250))
	await until(func() -> bool: return main._woken, "the first touch wakes you")
	await wait(1.0)


func water() -> void:
	await wake()
	await tap_at(seedling())
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered")


## The phone ends the game and it is started afresh, unlike close_and_open, which leaves the old one's timers running.
func end_and_open(hours := 0.0) -> void:
	main.save()
	var kept: Dictionary = main.save_file.read()
	kept.test_skip_seconds = float(kept.get("test_skip_seconds", 0.0)) + hours * 3600.0
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	main.save_file.write(kept)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode in [main.Mode.HOME, main.Mode.WAKING], "the game opens again")
	await wait(1.0)


## Closed after the first watering and before the crab had a name, it was never asked for again.
func case_left_before_the_naming() -> void:
	await open_home()
	await water()
	await end_and_open()
	await until(func() -> bool: return button("You choose") != null, "the crab still asks for a name")
	await press("You choose")
	check(sim.state.crab.name != "" and not main.hud.is_open(), "and gets one")


## Holding the seedling, or anything else, while on the way to water it called off the walk. The seedling could then never
## be watered and the first scene never ended.
func case_held_on_the_way_to_water() -> void:
	await open_home()
	await wake()
	await tap_at(seedling())
	var at := seedling()
	touch(at, true)
	await wait(0.5)
	touch(at, false)
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered all the same")
	await until(func() -> bool: return button("You choose") != null, "and the crab asks for a name")
	await press("You choose")
