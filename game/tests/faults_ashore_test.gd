extends "res://tests/faults.gd"
## Off the crab and back on, whatever interrupts it, and everyone and everything met on foot.
##   scripts/test.py faults_ashore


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


## Put away on a beach for weeks, the crab made every walk it would have made with somebody there.
func case_weeks_away_on_a_beach_are_like_weeks_away_at_home() -> void:
	await home_at("long_sand")
	await down()
	var told := []
	var hear := func(kind: String, id: String) -> void:
		if kind in ["left", "arrived"]:
			told.append(id)
	sim.happened.connect(hear)
	await put_away(21.0 * 24.0)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the game comes back")
	sim.happened.disconnect(hear)
	check(main.mode == main.Mode.HOME and not sim.ashore, "the player is home again")
	check(told.is_empty(), "no walk is told as if somebody had been there: %s" % [told])


# --- What looks as if it could be used ---------------------------------------------------------------------------------


## Rock pools looked like the place to catch things, and a palm or the giant crab answered for them.
func case_a_rock_pool_answers_and_says_where_catching_is() -> void:
	await home_at("long_sand")
	await down()
	sim.mark_seen("nipper")
	var land: Shore = main.ashore.land()
	var pools: Array = main.ashore._pools(land)
	check(pools.size() == 5, "Long Sand has its five rock pools (%d)" % pools.size())
	for pool: Vector3 in pools.slice(0, 2):
		await until(func() -> bool: return main.hud.toast_text() == "", "it is quiet", 30.0)
		var at := func() -> Vector2: return on_screen(land.global_transform * pool)
		var by := Shore.tile_under(pool.x, pool.z - 3.0)
		while not land.can_walk(by):  # Up to it first: from across the beach the giant crab's claw is in front.
			by += Vector2i(1 if pool.x < 0.0 else -1, 0)
		main.walker.go([by] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking(), "walking up to the pool", 20.0)
		await wait(2.0)  # Until the view has come to rest behind you.
		await bring(at)
		await tap_at(at.call())
		await until(func() -> bool: return main.hud.toast_text() in main.words.steps.pools + main.words.steps.about_the_sea, "the pool at %s has a word" % pool, 15.0)
		check(main.person.global_position.distance_to(land.global_transform * pool) < 3.0, "you stand beside the pool at %s" % pool)
	for i in 3:
		if sim.seen("about_the_sea"):
			break
		await until(func() -> bool: return main.hud.toast_text() == "", "it is quiet again", 30.0)
		main.ashore.about_the_sea()
	check(sim.seen("about_the_sea"), "somebody has said where catching is")
	check(not main.ashore.about_the_sea(), "and says it once")


## "Good for sitting", and nobody could.
func case_a_log_is_for_sitting() -> void:
	await home_at("long_sand")
	await down()
	main.walker.go([Vector2i(6, 10)] as Array[Vector2i], true, main.ashore._look_at.bind(Vector2i(6, 10)))
	await until(func() -> bool: return main.person.action == "sit", "sitting on the log", 20.0)
	main.walker.go([Vector2i(8, 12)] as Array[Vector2i], false)
	await until(func() -> bool: return main.person.action == "" and not main.walker.is_walking(), "and getting up again", 20.0)


## A touch on Nell's face went past her to the sand, and began a drawing.
func case_somebody_answers_from_head_to_foot() -> void:
	await home_at("washing_cove")
	await down()
	if not main.shore.people.has("nell"):
		return
	var nell: Node3D = main.shore.people.nell
	await bring(func() -> Vector2: return on_screen(nell.global_position + Vector3(0, 0.8, 0)))
	for high: float in [0.4, 0.9, 1.4]:
		check(main.ashore._gap_to_person(nell, on_screen(nell.global_position + Vector3(0, high, 0))) < main.REACH, "a touch %.1f up is on her" % high)


## Whoever had looked out to sea before going up found the trees behind the beach gone from the garden's view.
func case_the_trees_are_there_from_home() -> void:
	for beach: String in ["long_sand", "river_mouth"]:
		await home_at(beach)
		await down()
		await wait(1.0)
		var land: Shore = main.ashore.land()
		var trees := []
		for part: Shore in land.parts():
			trees.append_array([part._trees, part._more_trees].filter(func(t: Variant) -> bool: return t != null))
		await until(func() -> bool:
			main.view.turn = 0.0  # Straight out to sea, whatever else there is to see.
			return trees.any(func(t: MeshInstance3D) -> bool: return not t.visible), "%s: they aren't drawn while nobody looks that way" % beach, 10.0)
		await up()
		check(land.is_far and trees.all(func(t: MeshInstance3D) -> bool: return t.visible), "%s: they are there again from home" % beach)
