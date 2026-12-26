extends "res://tests/faults.gd"
## Where two things meet: one home after another, and something that comes in between while something else is open.
##   scripts/test.py faults_today_between


## The satchel is opened, and what lies on it is given.
func opened(what := "") -> Array:
	main.satchel.open(what)
	await wait(0.6)
	return main.hud.cloth.things


func shut() -> void:
	main.hud.cloth.open = false
	await wait(0.6)


## Everything in the satchel of a home that had just been opened had a daisy, as if it had come in since the last look.
func case_nothing_is_new_in_a_home_just_opened() -> void:
	await quiet_home()
	main.ideas_on = false
	await opened()
	await shut()
	await open_home(Homes.full(main.content))
	main.ideas_on = false
	var there := await opened()
	check(there.size() > 6, "it holds a good many things")
	var marked := there.filter(func(t: Dictionary) -> bool: return t.kind != "made" and t.get("new", false)).size()
	check(marked == 0 and main.satchel._chosen == "", "none of it is marked as new, and nothing is chosen: %d, %s" % [marked, main.satchel._chosen])
	await shut()


## What was last moved or set down in one home could be taken back in the next, where that number is another thing.
func case_nothing_is_taken_back_in_another_home() -> void:
	await quiet_home([["bench", 1, 1]])
	sim.state.bag.stored_items = [{"id": "lantern", "from_place": "long_sand", "skin": null}]
	var lantern := sim.place_stored("lantern", Vector2i(4, 4), 0, main.clock.now())
	main.home.refresh()
	main.arrange.set_down(lantern)
	var uid := int(lantern.uid)
	check(main.arrange._is_new(uid), "it can be put back")
	await quiet_home([["bench", 1, 1], ["rug", 4, 4]])
	check(int(thing("rug").uid) == uid, "the rug has that number here")
	check(not main.arrange._is_new(uid), "and it wasn't set down just now")


## The height kept for the satchel, and what came last, whatever stands there.
func case_nonsense_kept_about_the_satchel() -> void:
	var good := ["gift:ginger"]
	for pair: Array in [[-7, good], [1.0e13, good], ["3", good], [NAN, good], [2, "x"], [2, {"a": 1}], [2, range(400).map(func(i: int) -> String: return "gift:%d" % i)],
			[2, ["gift", "gift:", ":", "gift:nobody", "nothing:here", 5, null, ["gift:ginger"], "gift:ginger", "gift:ginger"]]]:
		var s := Homes.full(main.content)
		s.options = {"bag": pair[0]}
		s.recent = pair[1]
		Mend.home(s, main.content, GameClock.time())
		await open_home(s, true)
		main.ideas_on = false
		var what := "%s and %s" % [pair[0], str(pair[1]).left(40)]
		await opened()
		check(main.hud.cloth.open and main.hud.cloth.things.size() > 6, what + ": it opens")
		main.satchel.show_shelf(Shelves.RECENT)
		await wait(0.3)
		check(main.hud.cloth.height() < 700.0 and sim.state.recent is Array, what + ": at a height that fits")
		await shut()


## A friend fills the pot in the moment a finger is on one of the kinds.
func case_the_kinds_go_from_under_a_finger() -> void:
	await open_home(Homes.full(main.content))
	main.ideas_on = false
	main.cooking._fire = int(thing("fire_ring").uid)
	await opened("cooking")
	var cloth: Cloth = main.hud.cloth
	check(cloth.chips.all.size() > 1, "there are kinds along the top")
	touch(cloth.middle_of_chip(cloth.chips.all[-1].id), true)
	await wait(0.1)
	check(main.satchel._on_chip >= 0, "a finger is on one")
	var spot: Vector2 = main.satchel._from
	main.together._pot_shared = true
	main.cooking.pot.assign(["ginger", "taro", "coconut"])
	main.satchel._pull = -1  # As SharedPot does.
	main.satchel.fill()
	touch(spot, false)
	await wait(0.5)
	main.together._pot_shared = false
	main.cooking.pot.clear()
	await shut()
