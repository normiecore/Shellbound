extends "res://tests/home_base.gd"
## What fits in the satchel on one outing, and where it goes at home: the rules, then by touch on the beach and back up.
## godot --headless --path game --fixed-fps 160 -s res://tests/full_satchel_test.gd

const T0 := 1782000000.0


func play() -> void:
	counting()
	never_refused()
	nothing_is_lost()
	the_pile()
	the_basket()
	what_nipper_says()
	await a_full_satchel()
	await home_with_it()
	await a_storehouse_takes_it_in()


func fresh(own := {}) -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.visit.number = 5
	s.mark_seen("made")
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = own
	return s


## The beach with so many of a kind lying on it, one piece each.
func strew(s: Sim, kind: String, n: int) -> void:
	s.go_ashore(T0)
	s.state.places[s.here()].spots = range(n).map(func(_i: int) -> Dictionary: return {"kind": kind, "taken": false})


func has(s: Sim, what: String) -> int:
	return int(s.state.bag.materials.get(what, 0))


func counting() -> void:
	var s := fresh({"driftwood": 300})
	strew(s, "driftwood", 30)
	check(Carry.most(s) == 20 and not Carry.is_full(s) and Carry.looks(s) == 0, "what is at home already doesn't count")
	for i in 30:
		check((s.take("long_sand", i, T0) == "driftwood") == (i < 20), "piece %d" % i)
		if i == 9:
			check(Carry.looks(s) == 1, "half full")
	check(has(s, "driftwood") == 320 and Carry.is_full(s) and Carry.looks(s) == 2, "twenty went in")
	check(Guide.left_lying(s, "long_sand") == 10, "and the rest still lies there")
	s.come_home(T0 + 60.0)
	check(not Carry.is_full(s) and Carry.unload(s) == {"driftwood": 20} and Carry.carrying(s) == 0 and has(s, "driftwood") == 320, "at home it is all taken out, and all of it is still there")
	s.go_ashore(T0 + 120.0)
	check(s.take("long_sand", 25, T0) == "driftwood", "then the rest can be fetched")


func never_refused() -> void:
	var s := fresh()
	strew(s, "stone", 40)
	for i in 20:
		s.take("long_sand", i, T0)
	check(Carry.is_refused(s, "stone") and Carry.is_refused(s, "clay"), "nothing more to build with")
	for kind: String in ["seed:taro", "taro", "f_letter", "ship_wheel", ""]:
		check(not Carry.is_refused(s, kind), "%s still goes in" % kind)
	s.state.places.long_sand.spots.append({"kind": "seed:pigface", "taken": false})
	check(s.take("long_sand", 40, T0) == "seed:pigface", "a seed always does")
	var patches := Patches.of(s, "long_sand")
	for id: String in patches:
		var got := Patches.take(s, "long_sand", id, T0)
		check(got.is_empty() == (patches[id] in Materials.ALL), "%s, which gives %s" % [id, patches[id]])
		check(Patches.is_ready(s, "long_sand", id, T0) == (patches[id] in Materials.ALL), "and what was refused is there the next time")
	var brim := fresh()
	strew(brim, "fibre", 19)
	for i in 19:
		brim.take("long_sand", i, T0)
	check(Patches.take(brim, "long_sand", "patch_wood", T0).get("n", 0) == 4 and has(brim, "driftwood") == 4, "the last heap goes in whole")


func nothing_is_lost() -> void:
	var s := fresh()
	strew(s, "stone", 12)
	for i in 12:
		s.take("long_sand", i, T0)
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60.0)
	check(has(again, "stone") == 12 and Carry.carrying(again) == 0, "the game closed on the beach keeps it all, and is home with an empty satchel")


func the_pile() -> void:
	var s := fresh({"driftwood": 11})
	check(Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "a few pieces are no pile")
	s.state.bag.materials.stone = 1
	s.state.visit.number = 1
	check(Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "nor is there one on the first visit")
	s.state.visit.number = 2
	var before := s.things_placed()
	var pile := Carry.begin_pile(s, T0, Vector2i(1, 5))
	check(not pile.is_empty() and s.things_placed() == before, "then there is one, which is nothing the player has made")
	check(Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "and only one")
	check(not Presents.can_be_given(main.content, {"kind": "stored", "id": Carry.PILE}), "nobody gives it away")
	s.put_away(pile)
	check(Carry.where(s, Carry.PILE).is_empty() and Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "put away, it stays away")
	lay(s, Carry.STORE)
	Carry.end_pile(s)
	check(s.stored_count(Carry.PILE) == 0, "a storehouse ends that one as well")
	var two := fresh({"driftwood": 40})
	Carry.begin_pile(two, T0, Vector2i(1, 5))
	check(Carry.end_pile(two).is_empty() and Carry.stands(two, Carry.PILE), "it stays while there is no storehouse")
	lay(two, Carry.STORE)
	check(not Carry.end_pile(two).is_empty() and not Carry.stands(two, Carry.PILE) and has(two, "driftwood") == 40, "and goes when there is, with nothing lost")
	var full := fresh({"driftwood": 40})
	for level: String in full.state.home.terraces:
		for t: Vector2i in full.tiles_of(level):
			full.state.home.items.append({"id": "flat_stone", "from_place": "long_sand", "skin": null, "uid": full._uid(), "tile": [t.x, t.y], "turn": 0})
	check(Carry.begin_pile(full, T0, Vector2i(1, 5)).is_empty() and has(full, "driftwood") == 40, "with no room anywhere it simply stays in the satchel")


func lay(s: Sim, id: String) -> void:
	s.state.home.items.append({"id": id, "from_place": "long_sand", "skin": null, "uid": s._uid(), "tile": [1, 1], "turn": 0})


func the_basket() -> void:
	var s := fresh()
	lay(s, Sites.MARK + Carry.STORE)
	check(Carry.most(s) == 20, "one that is still being built has no basket yet")
	s.state.home.items = []
	lay(s, Carry.STORE)
	check(Carry.most(s) == 40, "a storehouse doubles it")
	s.put_away(Carry.where(s, Carry.STORE))
	check(Carry.most(s) == 40, "also while it is put away")


func what_nipper_says() -> void:
	var s := fresh()
	strew(s, "driftwood", 30)
	for i in 20:
		s.take("long_sand", i, T0)
	var ids := Guide.ideas(s, T0).map(func(i: Dictionary) -> String: return i.id)
	check("full" in ids and "climb" not in ids and "extra" not in ids and "gather" not in ids, "a full satchel is a reason to go home, and nothing sends them to pick up more: %s" % [ids])


# --- By touch -----------------------------------------------------------------------------------------------------


func open(own: Dictionary) -> void:
	sim.state.visit.number = 5
	for step: String in ["made", "planted", "watered", "picked", "nudged", "shore"]:
		sim.mark_seen(step)
	sim.state.home.items = []
	sim.state.bag.materials = own
	main.home.refresh()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "they are on the beach", 30.0)
	await wait(2.0)


func lying() -> int:
	return Guide.left_lying(sim, sim.here())


func touch_piece(i: int) -> void:
	var node: Node3D = main.shore.pickup_nodes[i]
	main.walker.enter(main.shore.life.pickup_tile(i) + Vector2i(0, 2), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.2)
	main.hud.hush()
	await tap_at(on_screen(node.global_position + Vector3(0, 0.15, 0)))


func a_piece() -> int:
	var spots: Array = sim.state.places[sim.here()].spots
	for i in spots.size():
		if not spots[i].taken and spots[i].kind in Materials.ALL:
			return i
	return -1


func a_full_satchel() -> void:
	await open({"driftwood": 9, "stone": 4})
	await picture("empty")
	sim.carried = {"stone": 9, "driftwood": 9}
	sim.state.bag.materials.stone = 13
	sim.state.bag.materials.driftwood = 18
	for i in 2:
		var had := Carry.carrying(sim)
		await touch_piece(a_piece())
		await until(func() -> bool: return Carry.carrying(sim) > had, "piece %d goes in" % i, 8.0)
		if i == 0:
			await wait(1.0)
			await picture("nearly")
	check(Carry.is_full(sim), "that was the last that fits")
	check(main.words.steps.satchel_full in main.hud._got.text, "it says so at once")
	await wait(1.2)
	await picture("full")
	var left := lying()
	var i := a_piece()
	await touch_piece(i)
	await wait(2.5)
	check(lying() == left and main.shore.pickup_nodes[i].visible, "the next stays where it lies")
	check(main.words.steps.satchel_full in main.hud._got.text and not main.walker.is_walking(), "and a word says why")
	await picture("refused")
	await wait(12.0)
	check(main.shore.pickup_nodes.all(func(n: Node3D) -> bool: return not n.get_node("star").visible or n.get_meta("kind") not in Materials.ALL), "nothing shines that can't be had")
	check(sim.state.sayings.has("told full"), "Nipper has explained it")


func home_with_it() -> void:
	var own := Carry.owned(sim)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "they are home", 30.0)
	check(not Carry.where(sim, Carry.PILE).is_empty(), "a pile has been begun")
	await wait(2.0)
	for i in 9 if pictures else 0:
		await wait(0.12)
		await picture("unloading")
	await wait(4.5)
	check(Carry.carrying(sim) == 0 and Carry.owned(sim) == own, "the satchel is empty, and nothing is lost")
	await picture("pile")
	main.hud.hush()
	await tap_thing(Carry.PILE, Vector3(0, 0.25, 0))
	await until(func() -> bool: return main.furniture.sets.yard.page != null, "a touch on it shows what there is", 10.0)
	await wait(1.0)
	await picture("pile_page")
	main.furniture.sets.yard._close()
	await wait(1.0)


func a_storehouse_takes_it_in() -> void:
	var own := Carry.owned(sim)
	put(Carry.STORE, Vector2i(1, 2) if Carry.where(sim, Carry.PILE).tile[1] > 3 else Vector2i(3, 4))
	await until(func() -> bool: return Carry.where(sim, Carry.PILE).is_empty(), "the pile goes into the storehouse", 6.0)
	await picture("moving_in")
	await wait(2.0)
	check(Carry.owned(sim) == own and main.home.things.size() > 0, "with nothing lost")
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "down again", 30.0)
	check(Carry.most(sim) == 40, "with the basket")
	sim.carried = {"stone": 9, "driftwood": 12, "fibre": 6}
	main.fill_satchel()
	await wait(2.0)
	await picture("basket")
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home again", 30.0)
	await wait(2.0)
	for i in 9 if pictures else 0:
		await wait(0.12)
		await picture("into_store")
	await wait(4.0)
	check(Carry.carrying(sim) == 0 and Carry.where(sim, Carry.PILE).is_empty(), "straight onto the shelves, and no pile")
