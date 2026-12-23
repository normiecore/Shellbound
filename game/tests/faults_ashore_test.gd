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


## Walks up to somebody and touches them.
func talk_to(who: String) -> void:
	await wait(1.0)
	var at := func() -> Vector2: return on_screen(main.shore.people[who].global_position + Vector3(0, 0.8, 0))
	await bring(at)
	await tap_at(at.call())
	await until(func() -> bool: return main.hud.is_open(), "%s talks" % who)
	await wait(0.4)


## Reads to the end, and gives this answer if there is one to give.
func answer(option: String) -> void:
	for i in 12:
		if button(option):
			await press(option)
			return
		await tap_at(Vector2(195, 300))
		await wait(0.3)
	check(false, "\"%s\" is offered" % option)


## Walks up to one of the things a place has a story about, and touches it.
func touch_part(id: String) -> void:
	await wait(1.0)
	var at := func() -> Vector2:
		for p: Array in main.stories.points(main.shore):
			if p[0] == id:
				return on_screen(p[1])
		return Vector2.INF
	await bring(at)
	await tap_at(at.call())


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


# --- Everyone met there -----------------------------------------------------------------------------------------------


## On one visit in three, Bartle and Nell were gone in the moment they were given an answer that lets them go about.
func case_nobody_vanishes_when_answered() -> void:
	for a: Array in [["river_mouth", "bartle", "c_lamp", "Leave it dark", 32], ["washing_cove", "nell", "c_boat", "Leave the nest", 31]]:
		await home_at(a[0], func(s: Dictionary) -> void:
			s.visit.number = a[4]
			s.choices = {}
			s.people[a[1]] = {"talks": 1})
		await down()
		await talk_to(a[1])
		await answer(a[3])
		check(sim.state.choices.has(a[2]) and main.shore.people.has(a[1]), "%s is still there after \"%s\"" % [a[1], a[3]])
		await up()
		check(main.home.bartle == null, "and is not in two places")
		sim.state.visit.number += 2
		await put_away(3.0)
		await wait(1.5)
		check(not main.ashore.land().people.has(a[1]), "%s goes about on a later visit" % a[1])


# --- The caves --------------------------------------------------------------------------------------------------------


## How far the player is from the middle of the great stone, along the ground.
func from_the_stone() -> float:
	var gap: Vector3 = main.shore.extras.boulder.position - main.person.position
	return Vector2(gap.x, gap.z).length()


## A touch on the great stone walked the player right into it, both before it was pushed and after.
func case_the_stone_is_solid() -> void:
	await home_at("sounding_caves", func(s: Dictionary) -> void: s.choices = {})
	await down()
	await touch_part("boulder")
	await until(func() -> bool: return main.hud.is_open(), "the stone is asked about")
	check(from_the_stone() > 1.2, "the player stands in front of the stone (%.2f m)" % from_the_stone())
	await wait(0.4)
	await press("Push it aside")
	await wait(9.0)
	await touch_part("boulder")
	await until(func() -> bool: return main.hud.toast_text() == main.words.tales.boulder_push, "touching it where it is now")
	check(from_the_stone() > 1.9, "and beside it afterwards (%.2f m)" % from_the_stone())
	check(main.shore.can_walk(Vector2i(4, 7)) and main.shore.can_walk(Vector2i(4, 8)), "and the way in is open")
