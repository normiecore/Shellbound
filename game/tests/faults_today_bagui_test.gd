extends "res://tests/faults.gd"
## The satchel's page when fingers do what nobody planned: heights, kinds, a second finger, and changes under a finger.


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


func full() -> void:
	await calm()
	var bag: Dictionary = sim.state.bag
	bag.gifts = {}
	bag.seeds = {}
	for id: String in sim.content.plants.keys().slice(0, 14):
		bag.seeds[id] = 2
	for id: String in sim.content.plants.keys().slice(0, 9):
		bag.gifts[id] = 1
	for id: String in ["lantern", "rug", "bench"]:
		bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	sim.state.kitchen.dishes = {"berry_jam": 1}
	main.satchel._counted = Recent.count(sim)
	sim.state.recent = []


func puller() -> Vector2:
	return cloth().position + cloth().puller().get_center()


## How many whole rows are in sight, as a number that is whole when none is cut.
func in_sight() -> float:
	return (cloth().height() - cloth()._head() - 8.0) / cloth().cell().y


func whole(what: String) -> void:
	await wait(1.0)
	check(cloth().pull._finger < 0.0, "%s: no finger holds the tray any more" % what)
	if cloth().spread:
		check(absf(in_sight() - roundf(in_sight())) < 0.02, "%s: no row is cut in half: %.2f" % [what, in_sight()])


func top() -> Vector2:
	return cloth().position + Vector2(195, 40)


func page(id: String) -> Vector2:
	return cloth().middle_of_page(cloth().pages.find_custom(func(p: Dictionary) -> bool: return p.id == id))


## As many things to place as this, all different.
func some_things(count: int) -> void:
	for id: String in sim.content.objects.keys().slice(0, count):
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})


## With a few things in it the satchel is pulled to two rows. Another page has more to show, and keeps to two whole rows.
func case_today_more_things_keep_the_rows() -> void:
	for more: int in [0, 6]:
		await calm()
		sim.state.bag.seeds = {"pigface": 1, "banana": 2}
		sim.state.bag.gifts = {"pigface": 1, "taro": 1}
		some_things(more)
		await satchel()
		cloth().begin(2)
		await whole("with %d things" % cloth().things.size())
		check(cloth().spread and roundi(in_sight()) == 2, "two rows are in sight, of %d things" % cloth().most)
		main.satchel._tell({"kind": "make"})
		some_things(40)
		main.satchel._tell({"kind": "back"})
		await whole("with %d things" % cloth().things.size())
		check(roundi(in_sight()) == 2, "it doesn't go up by itself: %.2f" % in_sight())
		main.satchel._roll_up()
		await wait(0.5)


## A second finger comes down while the first pulls the tray, and both go.
func case_today_a_second_finger_while_it_is_pulled() -> void:
	await full()
	await satchel()
	var from := top()
	touch(from, true)
	for i in 6:
		slide_to(from - Vector2(0, 20.0 * (i + 1)), from - Vector2(0, 20.0 * i))
		await process_frame
	touch(cloth().position + Vector2(300, 200), true, 1)
	await process_frame
	touch(cloth().position + Vector2(300, 200), false, 1)
	await process_frame
	touch(from - Vector2(0, 120), false)
	await whole("after a second finger")


## A thing has come loose under one finger, and another slides the rows.
func case_today_a_second_finger_while_a_thing_is_loose() -> void:
	await full()
	await satchel()
	await tap_at(puller())
	await wait(0.8)
	var at := cloth().middle_of(7)
	touch(at, true)
	await wait(0.6)
	check(cloth().lifted, "it is loose")
	var other := cloth().middle_of(11)
	touch(other, true, 1)
	for i in 6:
		slide_to(other - Vector2(0, 12.0 * (i + 1)), other - Vector2(0, 12.0 * i), 1)
		await process_frame
	check(not main.hands.busy() and cloth().open and cloth().down > 20.0, "it slides the rows, and takes nothing out: %d" % cloth().down)
	touch(other - Vector2(0, 72), false, 1)
	touch(at, false)
	await wait(1.0)
