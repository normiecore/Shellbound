extends "res://tests/faults.gd"
## Small things that pretend newcomers misread: a present that the face didn't take, a door that answered for the hill,
## a goodbye where the welcome had been, and getting up into another time of day.
##   scripts/test.py clear_touches

const Middle := preload("res://world/dress/middle.gd")
const Hill := preload("res://world/dress/burrows.gd")


func stand(tile: Vector2i, towards: Vector3) -> void:
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	await wait(1.5)
	main.turn_towards(towards)
	await wait(3.0)
	main.hud.hush()
	main.arrivals.know_all()


## Whoever would rather sit is asked only once, and can sit there again with the flowers still in the satchel.
func case_who_would_rather_sit() -> void:
	await with_flowers()
	await touch_eye()
	await press(main.words.steps.present.sit)
	await until(func() -> bool: return main.travel.seated, "they sit down by its eyes", 15.0)
	check(int(sim.state.bag.gifts.pigface) == 2, "and keep the flowers")
	check(not main.travel.offer_present(), "it doesn't ask again in this visit")


# --- A present ----------------------------------------------------------------------------------------------------


func with_flowers() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 2
		s.crab.gifts = 0
		s.bag.gifts = {"pigface": 2})
	main.travel._not_now = 0
	main.ideas_on = true
	main.nipper._rethink()
	main.nipper.choose(main.nipper.key_of(["give"]))
	main.hud.cloth.open = false
	main.hud.close()
	await wait(1.0)
	check(main.nipper.idea.id == "give", "a present is what is asked for: %s" % main.nipper.idea.id)


func give_button() -> String:
	return main.words.steps.present.give.format({"gift": sim.content.plants.pigface.gift})


## Touches an eye, wherever one can be seen.
func touch_eye() -> void:
	main.turn_towards(main.crab.eyes_position())
	await wait(2.0)
	for i in 2:
		var at := on_screen(main.crab.eye(i))
		if in_view(at) and main.hands.thing_at(at).is_empty() and main.hud.label_at(at) == "" and not main.nipper.touched_by(at):
			await tap_at(at)
			await wait(0.5)
			return
	check(false, "an eye can be seen")


func case_its_face_takes_the_present() -> void:
	await with_flowers()
	await touch_eye()
	check(button(give_button()) != null and not main.travel.seated, "a touch on its face offers the present")
	await picture("present")
	await press(give_button())
	await until(func() -> bool: return int(sim.state.crab.gifts) == 1, "and it takes the flowers", 10.0)
	check(int(sim.state.bag.gifts.pigface) == 1, "one of them")


func case_its_face_still_leads_to_the_seat() -> void:
	await with_flowers()
	await touch_eye()
	await press(main.words.steps.present.sit)
	await until(func() -> bool: return main.travel.seated, "the seat is still to be had", 30.0)
	await with_flowers()
	main.sim.state.crab.gifts = 1
	main.nipper._rethink()
	await touch_eye()
	await until(func() -> bool: return main.travel.seated, "and once it isn't asked for, a touch goes straight there", 30.0)


# --- Doors --------------------------------------------------------------------------------------------------------


func case_the_red_door_answers_all_over() -> void:
	await quiet_home([], [], "long_sand")
	main.ideas_on = false
	await down()
	await stand(Vector2i(8, -30), Vector3.ZERO)
	var part: Shore = main.ashore.part()
	var door: Vector3 = part.to_global(Middle.DOOR)
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(-3, 3)]:
		for off: Vector2 in [Vector2.ZERO, Vector2(18, 0), Vector2(-18, 0), Vector2(0, 14)]:
			await stand(part.spot("burrow") + d, door)
			await tap_at(on_screen(door) + off)
			await until(func() -> bool: return not main.walker.is_walking(), "they stop", 20.0)
			await wait(0.4)
			check(main.hud.toast_text() == main.words.ways.hill, "from %s, %s off its middle: \"%s\"" % [d, off, main.hud.toast_text()])


func case_the_opening_of_the_round_door_goes_in() -> void:
	for off: Vector3 in [Vector3.ZERO, Vector3(0, 0.6, 0), Vector3(0.7, 0, 0)]:
		await quiet_home([], [], "grass_shoulder")
		main.ideas_on = false
		await down()
		var middle: Vector3 = main.shore.to_global(Hill.WAY_IN + Vector3(0, Hill.UP, 0) + off)
		await stand(main.shore.spot("burrow_door") + Vector2i(-1, 1), middle)
		await tap_at(on_screen(middle))
		await until(func() -> bool: return sim.walked_in == "burrows", "a touch %s from its middle goes in: \"%s\"" % [off, main.hud.toast_text()], 20.0)


# --- A small crab -------------------------------------------------------------------------------------------------


## The middle of the button that says this, for a crab whose kind is new or not.
func _offered(met: Dictionary) -> Dictionary:
	main.crabs.meeting._offer(null, met, main.crabs._run)
	await wait(0.6)
	var out := {}
	for says: String in ["Wave goodbye", "Bring it home", "Not now"]:
		if button(says):
			out[says] = button(says).get_global_rect()
	main.hud.close()
	await wait(0.6)
	return out


func case_bring_it_home_keeps_its_place() -> void:
	await quiet_home([], [], "long_sand")
	var first: Dictionary = await _offered({"kind": "garden", "glaze": 0, "new": true, "new_glaze": true})
	var later: Dictionary = await _offered({"kind": "garden", "glaze": 1, "new": false, "new_glaze": true})
	check(first.size() == 2 and later.size() == 3, "goodbye is only for a kind that is known")
	for says: String in first:
		check(first[says].get_center().distance_to(later[says].get_center()) < 2.0, "%s is where it was: %s, %s" % [says, first[says], later[says]])
		check(not (later["Wave goodbye"] as Rect2).has_point(first[says].get_center()), "and goodbye isn't there")


func case_one_that_was_waved_off_comes_back() -> void:
	await quiet_home([], [], "long_sand")
	var rules: Crabs = sim.crabs
	var now: float = main.clock.now()
	var kind: String = rules.kinds.keys().filter(func(id: String) -> bool: return rules.kinds[id].rarity == "common" and "long_sand" in rules.kinds[id].where)[0]
	rules.data.book[kind] = {"met_utc": now, "met_at": "long_sand", "stamps": [], "glazes": [0]}
	rules.data.waiting.long_sand = {"kind": kind, "glaze": 2, "from_utc": now, "met": false, "shell": ""}
	rules.meet("long_sand", now)
	check(rules.wave_off("long_sand", now), "the first goodbye isn't for good")
	check(rules._new_glaze(kind) == 2, "the next of its kind is the same one")
	for i in 400:
		now += 30.0 * 3600.0
		if rules.waiting_at("long_sand", now).kind == kind:
			break
	var here: Dictionary = rules.data.waiting.long_sand
	check(here.kind == kind and int(here.glaze) == 2, "it is back: %s" % [here])
	rules.meet("long_sand", now)
	check(not rules.wave_off("long_sand", now) and not rules.data.book[kind].has("waved"), "a second goodbye is meant")


# --- The hammock --------------------------------------------------------------------------------------------------


func case_now_leaves_the_light_as_it_is() -> void:
	await quiet_home([["hammock", 0, 0]])
	for light: String in ["night", "dawn", ""]:
		main.light_override = light
		var was: String = main.light_now()
		main._lie_down(sim.state.home.items[0])
		await until(func() -> bool: return button("Now") != null, "lying down", 20.0)
		await press("Now")
		await until(func() -> bool: return main.mode == main.Mode.HOME and main._page <= 0.05 and main.person.action == "", "up again")
		check(main.light_now() == was, "still %s: %s" % [was, main.light_now()])
