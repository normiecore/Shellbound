extends "res://tests/faults.gd"
## The quokkas in the dunes: who is there, when, and that they can be talked to.
## scripts/test.py quokkas


func go_out(light: String, back := true) -> void:
	await open_home(Homes.full(main.content))
	main.light_override = light
	main.nipper._queue.clear()
	sim.state.crab.place = "long_sand"
	sim.state.crab.next_place = sim.content.neighbours("long_sand")[0]
	for id: String in ["marram", "nettle"]:
		sim.state.neighbours.erase(id)
	if back:
		Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
		Named.do(sim, "marram", "way", main.clock.now())
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.whereabouts.begin()
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore", 40.0)
	await wait(2.0)
	main.nipper._queue.clear()
	main.hud.hush()


func spots() -> NeighbourSpots:
	return main.whereabouts.spots.get("dunes")


func dunes() -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == "dunes")[0]


func case_nobody_before_there_is_shelter() -> void:
	await go_out("day", false)
	check(spots() == null or spots().ones.is_empty(), "nobody is in the bare dunes")


func case_they_are_there_at_each_time_of_day() -> void:
	await go_out("day")
	var land := dunes()
	for light: String in ["dawn", "day", "dusk", "night"]:
		for id: String in ["marram", "nettle"]:
			var at: Vector2i = load("res://world/neighbours/quokkas.gd").here(sim, "dunes", light)[id].at
			check(land.can_walk(at), "%s can stand at %s, %s" % [id, at - Shore.ORIGIN.dunes, light])
			for what: String in Shore.SPOTS.dunes:
				for t: Array in (Shore.SPOTS.dunes[what] if Shore.SPOTS.dunes[what][0] is Array else [Shore.SPOTS.dunes[what]]):
					check(at - Shore.ORIGIN.dunes != Vector2i(t[0], t[1]), "%s isn't on the %s, %s" % [id, what, light])
	check(spots().has("marram") and spots().has("nettle"), "both are out")
	var burr := spots().get_node_or_null("burr") as Animal
	check(burr != null and burr.position.distance_to(spots().ones.marram.node.position) < 1.2, "Burr is beside his mother")
	check(burr.scale.x < spots().ones.nettle.node.scale.x, "and small")
	spots().go("marram", Vector2i(5, 10) + Shore.ORIGIN.dunes)
	await wait(9.0)
	check(burr.position.distance_to(spots().ones.marram.node.position) < 1.6, "he comes when she goes on: %.2f" % burr.position.distance_to(spots().ones.marram.node.position))


func case_they_can_be_met() -> void:
	await go_out("day")
	main.walker.enter(Vector2i(7, 10) + Shore.ORIGIN.dunes, main.shore.at, main.shore.can_walk)
	await wait(2.0)
	for id: String in ["marram", "nettle"]:
		check(Named.manner(sim, id, main.clock.now()) == "news", id + " has something to say")
		check(main.neighbours.talk(id, spots().ones[id].node), id + " can be talked to")
		for i in 14:
			if Named.is_met(sim, id) and not main.hud.is_open():
				break
			await wait(0.8)
			await tap_at(Vector2(195, 780))
		check(Named.is_met(sim, id), id + " has been met")
		await until(func() -> bool: return not main.close.is_on(), "the view is back", 20.0)


## When what they tell has the little one from home in it, it is there to be seen.
func case_the_little_one_comes_along() -> void:
	await go_out("day")
	var now: float = main.clock.now()
	Named.tell(sim, "marram", now - 5 * 86400.0)
	Named.do(sim, "marram", "saw", now - 5 * 86400.0)
	Named.tell(sim, "marram", now - 3 * 86400.0)
	Named.tell(sim, "nettle", now - 4 * 86400.0)
	check(Named.ready(sim, "nettle", now).get("id", "") == "joke", "Nettle has her joke to do: %s" % Named.ready(sim, "nettle", now).get("id", ""))
	main.whereabouts.begin()
	await wait(1.5)
	check(spots().get_node_or_null("pocket") != null, "with somebody to do it to")
	main.walker.enter(Vector2i(10, 10) + Shore.ORIGIN.dunes, main.shore.at, main.shore.can_walk)
	await wait(1.0)
	var small: Array = ["pocket", "burr"].map(func(called: String) -> Animal: return spots().get_node(called))
	var clocks := func() -> Array: return small.map(func(a: Animal) -> float: return a.clock)
	check(main.whereabouts.talk("nettle"), "she can be talked to")
	await until(func() -> bool: return spots().ones.nettle.held, "she stands still for it")
	var before: Array = clocks.call()
	await wait(1.0)
	check(main.close.is_on() and small.all(func(a: Animal) -> bool: return a.clock > before[small.find(a)] + 0.5), "neither of the small ones stands frozen meanwhile")
	for i in 20:
		if Named.is_told(sim, "nettle", "joke") and not main.hud.is_open():
			break
		await wait(0.8)
		await tap_at(Vector2(195, 780))
	await until(func() -> bool: return not main.close.is_on(), "the view is back", 20.0)
	check(Named.is_told(sim, "nettle", "joke"), "it has been told")
	await wait(2.0)
	before = clocks.call()
	spots().go("nettle", Vector2i(7, 11) + Shore.ORIGIN.dunes)
	await wait(8.0)
	check(small[0].clock > before[0] + 5.0, "nor afterwards")
	var off: float = small[0].position.distance_to(spots().ones.nettle.node.position)
	check(off < 1.8, "and the little one stays with her when she goes on: %.2f" % off)
