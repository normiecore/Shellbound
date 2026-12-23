extends "res://tests/faults.gd"
## Off the crab and back on, whatever interrupts it, and everyone and everything met on foot.
##   scripts/test.py faults_ashore


## A few evenings in, with the crab at rest at this landing and in no hurry. `edit` changes the home before it opens.
func home_at(place: String, edit := Callable()) -> void:
	var s: Dictionary = Homes.early()
	var now := GameClock.time()
	s.crab.merge({"place": place, "state": "resting", "walk_started_utc": null, "arrived_utc": now - 2.0 * Homes.HOUR, "rest_until_utc": now - Homes.HOUR,
		"leaves_utc": now + 20.0 * Homes.HOUR, "next_place": main.content.neighbours(place)[0], "nudged_this_stop": false, "stay_asked_this_stop": false}, true)
	s.last_seen_utc = now - 60.0
	if edit.is_valid():
		edit.call(s)
	await open_home(s)
	main.hud.close()


func down() -> void:
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore")


func up() -> void:
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "coming back up")


## Whether the crab is back where it rests, with its claw down.
func crab_at_rest(when: String) -> void:
	check(main.ashore.near == 0.0 and main.crab.offer == 0.0, "%s, the crab rests where it should with its claw down (%.2f in, claw %.2f)" % [when, main.ashore.near, main.crab.offer])


# --- Off and on -------------------------------------------------------------------------------------------------------


## The crab went on easing in to the beach after the trip was called off. It then stood there with its claw in the air
## until the next trip, and did not move from the spot even while it walked to the next place.
func case_put_away_on_the_way_down() -> void:
	await home_at("long_sand")
	for seconds: float in [0.4, 1.8]:
		main.ashore.go_down()
		await wait(seconds)
		await put_away(3.0)
		await wait(4.0)
		crab_at_rest("put away after %.1f s on the way down" % seconds)


## One last step of a jump was taken after the player had been put back in the garden, and left them hanging in the air
## where the claw had been.
func case_put_away_in_the_middle_of_a_jump() -> void:
	await home_at("long_sand")
	for way: String in ["go_down", "go_up"]:
		if way == "go_up":
			await down()
		main.ashore.call(way)
		await until(func() -> bool: return main.person.global_position.distance_to(main.crab.on_claw(Ashore.STAND)) < 0.6, "jumping onto the claw")
		main._tick_in = 0.0
		await put_away(3.0)
		await wait(3.0)
		var off: Vector3 = main.person.position - main.home.tile_middle(main.walker.tile)
		check(main.person.get_parent() == main.home and off.length() < 0.1, "%s: the player stands in the garden (off by %s)" % [way, off])


## Two moves pulled the crab both ways at once, and it jumped several metres when the first one ended.
func case_up_again_at_once() -> void:
	await home_at("long_sand")
	for way: String in ["go_down", "go_up", "go_down", "go_up"]:
		var jump := [0.0, main.ashore.near]  # A list, because the function below only gets a copy of plain values.
		main.ashore.call(way)
		await until(func() -> bool:
			jump[0] = maxf(jump[0], absf(main.ashore.near - jump[1]))
			jump[1] = main.ashore.near
			return main.mode in [main.Mode.SHORE, main.Mode.HOME], way)
		check(jump[0] < 0.1 and main.ashore.near > 0.9, "%s: the crab comes in smoothly and stays (a jump of %.2f, %.2f in)" % [way, jump[0], main.ashore.near])
