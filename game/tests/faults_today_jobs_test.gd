extends "res://tests/faults.gd"
## Doing something with a thing from the satchel, and picking things for a job: it happens to the thing that was meant, or it
## says why not, and nothing is lost or doubled on the way.


## A quiet home some weeks in, holding only these: things as [id, across, along].
func calm(items := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.full(sim.content).steps_seen
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


func cloth() -> Cloth:
	return main.hud.cloth


func satchel() -> void:
	await until(func() -> bool: return main.hud.satchel_shown(), "the satchel shows", 20.0)
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth().open and cloth().out > 0.95, "it opens", 5.0)


func choose(kind: String, id: String) -> void:
	var at := cloth().things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(at >= 0, "%s %s lies in it" % [kind, id])
	if at < 0:
		return
	cloth().slide = clampf((at - 1) * Cloth.each(), 0.0, cloth().widest())
	await tap_at(cloth().middle_of(at))
	await wait(0.2)


func small(what: String) -> void:
	check(cloth().more.has(what), "there is a button to %s: %s" % [what, cloth().more])
	if cloth().more.has(what):
		await tap_at(cloth().position + cloth().more_box(what).get_center())


## While one pot is on the fire, "Cook it" closed the satchel and did nothing.
func case_another_pot_has_to_wait() -> void:
	await calm([["fire_ring", 1, 1]])
	sim.state.bag.gifts = {"taro": 3}
	main.cooking.touch_fire(thing("fire_ring"))
	await until(func() -> bool: return sim.is_on(thing("fire_ring")), "it is lit", 20.0)
	main.cooking.touch_fire(thing("fire_ring"))
	await until(func() -> bool: return cloth().open and cloth().out > 0.95, "the tray", 20.0)
	main.cooking.pot.assign(["taro"])
	main.cooking.start()
	main.cooking._left = 60.0
	await wait(0.5)
	main.hud.hush()
	await satchel()
	await choose("gift", "taro")
	main.hud.hush()
	if cloth().more.has("cook"):
		await small("cook")
		await wait(0.5)
	check(cloth().open and main.hud._said.text == main.words.recipes.busy, "it says why not: " + main.hud._said.text)
	main.cooking._left = 0.1
	await wait(1.0)
	check(int(sim.state.bag.gifts.get("taro", 0)) == 2, "only one was cooked")
