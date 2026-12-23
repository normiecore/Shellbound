extends "res://tests/faults.gd"
## Faults once found in lifting, carrying, setting down and putting away what the player owns.


## A quiet home some weeks in, holding only these: things as [id, across, along], plants as [id, across, along, stage].
func calm(items := [], plants := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.full(sim.content).steps_seen
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": p[3],
			"stage_ready_utc": now + 9000.0, "cared_this_stage": true, "gift_ready_utc": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


func thing(id: String) -> Dictionary:
	for t: Dictionary in sim.state.home.items + sim.state.home.plants:
		if t.id == id:
			return t
	return {}


## A point on the screen where a touch meets this very thing.
func spot(uid: int) -> Vector2:
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % sim.by_uid(uid).id)
	return at.call()


## Holds a thing until it is in the hand, and returns where the finger is.
func lift(id: String) -> Vector2:
	var at: Vector2 = await spot(int(thing(id).uid))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "holding the %s lifts it" % id, 3.0)
	return at


func put_in_satchel(from: Vector2) -> void:
	var bag: Vector2 = main.hud.satchel.get_global_rect().get_center()
	await carry(from, bag)
	touch(bag, false)
	await wait(0.5)


# --- Cases ------------------------------------------------------------------------------------------------------------


## The plant was drawn anew as it grew and the hand kept hold of the old picture, so it froze in the air and every frame
## was a script fault until it was let go. A plant in a carried pot vanished.
func case_a_plant_that_grows_in_the_hand_stays_in_it() -> void:
	for held: String in ["taro", "pot"]:
		await calm([["pot", 2, 3]], [["taro", 2 if held == "pot" else 4, 3, 1]])
		var at: Vector2 = await lift(held)
		var plant := thing("taro")
		plant.stage_ready_utc = main.clock.now()
		await until(func() -> bool: return int(plant.stage) == 2, "it grows", 3.0)
		await carry(at, at + Vector2(50, -60))
		var node: Node3D = main.home.things[int(plant.uid)]
		check(node.position.y > 10.2, "it is up in the hand, and not at %s" % node.position)
		touch(at + Vector2(50, -60), false)
		await wait(1.0)
		check(main.home.things[int(plant.uid)].position.is_equal_approx(main.home.rest_of(plant).origin), "it stands where it was set down")


## The shell a small crab was about to move into could still be lifted. Put in the satchel, it was gone when the crab got
## there, the scene never ended, and every touch at home after that did nothing.
func case_the_shell_a_crab_is_moving_into_is_not_lifted() -> void:
	await calm([["shell_smooth", 3, 3]])
	var uid := int(thing("shell_smooth").uid)
	sim.crabs.data.mine = [{"uid": 1, "kind": "bell", "glaze": 0, "name": "", "met_utc": 1.0, "met_at": "long_sand", "age": "little", "shell": "", "shared": 90,
		"last_day": "", "extra_day": "", "out": true, "ready_utc": main.clock.now(), "for_uid": uid}]
	sim.crabs.data.next_uid = 2
	await until(func() -> bool: return main.crabs.busy(), "somebody starts to move house", 20.0)
	var at: Vector2 = on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	touch(at, true)
	await wait(0.6)
	slide_to(main.hud.satchel.get_global_rect().get_center(), at)
	await wait(0.2)
	touch(main.hud.satchel.get_global_rect().get_center(), false)
	await until(func() -> bool: return not main.crabs.busy(), "the move comes to an end", 15.0)
	check(sim.crabs.mine()[0].age == "grown" and thing("shell_smooth").is_empty() and sim.stored_count("shell_smooth") == 0, "the crab has its new shell")


## A touch in the instant after letting go stopped the fall. The thing hung in the air, and one just made stayed a pale
## shape that nobody put together.
func case_a_thing_touched_as_it_falls_still_lands() -> void:
	await calm()
	await pick_from_cloth("made", "lantern")
	await carry(main.hands.finger, Vector2(170, 480))
	touch(Vector2(170, 480), false)
	var item := thing("lantern")
	await process_frame
	var at: Vector2 = on_screen(main.home.things[int(item.uid)].global_position + Vector3(0, 0.3, 0))
	check(int(main.hands.thing_at(at).get("uid", -1)) == int(item.uid), "the touch meets it on its way down")
	await tap_at(at)
	await until(func() -> bool: return main.chores.has(int(item.uid)), "it is put together", 3.0)
	await until(func() -> bool: return not main.chores.busy(), "it is finished")
	check(main.home.things[int(item.uid)].position.is_equal_approx(main.home.rest_of(item).origin), "it stands on the ground")
