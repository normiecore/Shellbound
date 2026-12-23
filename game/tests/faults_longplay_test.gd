extends "res://tests/faults.gd"
## Hours without closing the game, the opening taken another way, and ideas that can't be done.


## The early home, with Nipper met and nothing of the first evenings left to say.
func settled_home() -> Dictionary:
	var state := Homes.early()
	state.crab.name = "Biscuit"
	state.steps_seen.append_array(["nipper", "packed", "sky", "dressed", "turned", "unpacked", "lifted", "met_crab", "hopes", "crab_book", "looked_for", "postcard"])
	state.last_seen_utc = GameClock.time()
	return state


func stop_at(state: Dictionary, place: String) -> void:
	var now := GameClock.time()
	state.crab.merge({"place": place, "state": "resting", "arrived_utc": now - 3600.0, "leaves_utc": now + 9e5, "rest_until_utc": now, "walk_started_utc": null,
		"next_place": sim.content.neighbours(place)[0]}, true)


func tap_page(id: String) -> void:
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.out > 0.7, "the cloth is out")
	await tap_at(cloth.middle_of_page(cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == id)))


## Somebody dug at the ring of shells and opened the crab book meanwhile. What they dug up was told across the book, and
## most of the page could no longer be touched.
func case_a_find_is_not_told_across_a_page() -> void:
	var state := settled_home()
	stop_at(state, "long_sand")
	state.secrets.erase("s_teapot")
	state.bag.keepsakes.erase("s_teapot")
	await open_home(state)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore")
	await wait(1.0)
	main.walker.go([main.shore.spot("secret")] as Array[Vector2i], true, main.ashore._find.bind(main.shore))
	await until(func() -> bool: return main.person.action == "dig", "they dig")
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await tap_page("book")
	check(main.hud._page_is_open(), "the crab book opens")
	await wait(3.0)
	check(main.hud._sheet == null, "nothing is said across it: %s" % [on_panel() if main.hud._sheet else ""])
	main.crabs.close_book()
	await until(func() -> bool: return main.hud._sheet != null and "s_teapot" in sim.state.secrets, "and it is told once the book is closed")


## Somebody reached for the lamp hook and lifted the lantern as they did. The words that came up took the finger away, and
## the lantern stayed in the air with nobody holding it.
func case_the_hook_waits_for_a_full_hand() -> void:
	var state := settled_home()
	stop_at(state, "river_mouth")
	state.places.river_mouth = {"refills_utc": GameClock.time() + 9e4, "spots": [], "visits": 2}
	await open_home(state)
	await wait(1.0)
	var item: Dictionary = {}
	var at := Vector2.ZERO
	for one: Dictionary in sim.state.home.items:
		at = on_screen(main.home.things[int(one.uid)].global_position + Vector3(0, 0.2, 0))
		if in_view(at) and int(main.hands.thing_at(at).get("uid", -1)) == int(one.uid):
			item = one
			break
	check(not item.is_empty(), "something can be lifted")
	main.walker.enter(main.ashore.hook_tile(), main.home.tile_middle, main.open_at_home)
	main.ashore.touch_hook(on_screen(main.ashore.shores.river_mouth.transform * Shore.HOOK))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "it lifts", 3.0)
	check("s_hook" not in sim.state.secrets, "before the hook is found")
	await wait(2.0)
	check(main.hud._sheet == null, "nobody talks while it is in the hand: %s" % [on_panel() if main.hud._sheet else ""])
	touch(at, false)
	await wait(0.5)
	check(not main.hands.busy(), "letting go puts it down")
	await until(func() -> bool: return "s_hook" in sim.state.secrets and main.hud._sheet != null, "then the hook is found")


## "Mark out the cottage. It's in your satchel." While something else large stood half built it was not, and nothing could be
## done about the line at the top.
func case_a_hope_can_be_begun() -> void:
	var state := settled_home()
	state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	state.home.terraces = ["terrace_1", "terrace_2"]
	await open_home(state)
	var large: Array = sim.content.objects.keys().filter(func(id: String) -> bool: return sim.content.objects[id].get("big", false) and Patterns.knows(sim, id) and not Hopes._has(sim, id))
	check(large.size() > 1, "there are two large things to choose from: %s" % [large])
	Hopes.pick(sim, "build:" + large[0])
	for other: String in ["", large[1]]:
		if other != "":
			sim.state.bag.stored_items.append({"id": "site_" + other, "from_place": "long_sand", "skin": null})
			var put := {}
			for x in 8:
				for y in range(-6, 6):
					if put.is_empty():
						put = sim.place_stored("site_" + other, Vector2i(x, y), 0, main.clock.now())
			check(not put.is_empty(), "the other one is staked out")
			main.home.refresh()
		var idea: Dictionary = Hopes.now(sim)
		if other != "":
			check(idea.id == "hope_build" and main.home.things.has(idea.uid), "what is begun comes first: %s" % [idea])
		if idea.get("at", "") == "satchel":
			main.satchel.open("", idea.show)
			check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == idea.show), "%s is in the satchel" % idea.show)
			main.hud.cloth.open = false
		await wait(0.5)


## "You could make a small pond. It's in your satchel." With a lot that could be made it was not: only six things to make lie
## there, picked by another rule than his, and the one he spoke of could be under Make or nowhere in sight.
func case_what_nipper_says_to_make_lies_in_the_satchel() -> void:
	var state := settled_home()
	state.bag.materials = {"driftwood": 60, "stone": 60, "fibre": 60}
	await open_home(state)
	var idea := {}
	for i in 12:  # Whatever he says is made, and then he says the next.
		var ideas: Array = Guide.ideas(sim, main.clock.now()).filter(func(one: Dictionary) -> bool: return one.id in ["make_new", "make_for"])
		if ideas.is_empty():
			break
		idea = ideas[0]
		main.satchel.open("", idea.show)
		check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == idea.show), "%s is in the satchel" % idea.show)
		main.hud.close()
		sim.state.bag.materials = {"driftwood": 60, "stone": 60, "fibre": 60}
		sim.make(idea.show)
		await wait(0.2)
	check(not idea.is_empty(), "he had something to suggest")
	sim.state.bag.stored_items = []
	Hopes.pick(sim, "build:hut")
	main.satchel.open("", Hopes.now(sim).show)
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == "hut"), "and so is the hut they have in mind")
	main.hud.close()


## "That little shell just moved." "The tide's left something over there." At the caves nothing lay anywhere while somebody
## who was passing stood on the one easy way up from the water.
func case_somebody_passing_leaves_room_at_the_caves() -> void:
	var now := GameClock.time()
	var state := Homes.full(sim.content)
	state.last_seen_utc = now
	stop_at(state, "sounding_caves")
	state.folk.merge({"visit": int(state.visit.number), "about": {"sounding_caves": ["baker"]}, "aboard": []}, true)
	state.tides.merge({"now": "bottle", "done": false}, true)
	await open_home(state)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore")
	await wait(1.0)
	check(main.shore.stands.has("baker"), "the baker is passing")
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "tide") and main.tides.tile().x >= 0, "what the tide left is there")
	check(not CrabPlay.shell_spots(main.shore, 1).is_empty(), "and there is room for a small shell")
	main.walker.go([main.tides.tile()] as Array[Vector2i], true)
	await until(func() -> bool: return not main.walker.is_walking() and (main.walker.tile - main.tides.tile()).length_squared() <= 2, "and it can be walked to", 12.0)


## "The tide's left something over there." A crate, a sandcastle or a picnic needs room all round it, and with two shells lying
## at Washing Cove or the caves there often was none, so there was nothing over there.
func case_a_crate_finds_a_place_beside_two_shells() -> void:
	for place: String in ["washing_cove", "sounding_caves"]:
		for who: Array in [[], ["baker"]]:
			var state := Homes.full(sim.content)
			state.last_seen_utc = GameClock.time()
			stop_at(state, place)
			state.folk.merge({"visit": int(state.visit.number), "about": {place: who}, "aboard": []}, true)
			await open_home(state)
			var beach: Shore = main.ashore.shores[place]
			var without := 0
			for n in 30:
				var lying: Array = CrabPlay.shell_spots(beach, n) + [Vector2i(-99, 0), Vector2i(-99, 0)]
				main.crabs._shell_tile = lying[0]
				main.crabs._spare_tile = lying[1]
				var tile: Vector2i = main.tides._spot(beach, "crate")
				without += int(tile.x < 0)
				if tile.x >= 0:
					beach._blocked[tile] = true
					var was := beach._cut_off.duplicate()
					beach._find_cut_off()
					check(beach._cut_off.size() <= was.size(), "with a crate at %s all of %s can be walked to" % [tile, place])
					beach._blocked.erase(tile)
					beach._cut_off = was
			check(without == 0, "a crate has a place at %s with %s passing (%d of 30 have none)" % [place, who, without])


## The fern at the pool is on a part of the beach of its own, and what is behind it is found there all the same.
func case_what_is_behind_the_fern_is_found() -> void:
	var state := settled_home()
	stop_at(state, "river_mouth")
	state.secrets.erase("s_steps")
	await open_home(state)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore")
	var pool: Shore = main.shore.parts()[-1]
	main.walker.go([pool.spot("secret")] as Array[Vector2i], true, main.ashore._find.bind(pool))
	await until(func() -> bool: return "s_steps" in sim.state.secrets and main.hud._sheet != null, "it is found", 30.0)
