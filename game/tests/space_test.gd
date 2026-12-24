extends SceneTree
## Making room in a full garden. Draws nothing. Run with:
## godot --headless --path game -s res://tests/space_test.gd

const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for test: String in ["plant", "older", "aside", "full", "stays", "pot", "undo"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


## A garden with nothing in it.
func bare() -> Sim:
	var sim := Sim.new(content, 3)
	sim.start_new(START)
	sim.state.home.items.clear()
	sim.state.home.plants.clear()
	sim.state.bag.stored_items.clear()
	return sim


func put(sim: Sim, id: String, at: Vector2i) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	return sim.place_stored(id, at, 0, START)


func grow(sim: Sim, id: String, at: Vector2i) -> Dictionary:
	sim.state.bag.seeds[id] = 1
	return sim.plant_seed(id, at, START)


func all_of(sim: Sim) -> Array:
	var out: Array = (sim.state.home.items + sim.state.home.plants + sim.state.bag.stored_items + sim.state.bag.potted).map(func(t: Dictionary) -> String: return t.id)
	out.sort()
	return out


## Nothing stands on anything else.
func is_sound(sim: Sim) -> bool:
	var seen := {}
	for item: Dictionary in sim.state.home.items:
		for cell: Vector2i in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
			if seen.has(cell) or sim.terrace_of(cell) == "":
				return false
			seen[cell] = item.id
	var beds := {}
	for plant: Dictionary in sim.state.home.plants:
		var at := Sim.tile_of(plant)
		if beds.has(at) or sim.terrace_of(at) == "" or seen.has(at) and not content.is_planter(seen[at]):
			return false
		beds[at] = true
	return true


func test_plant() -> void:
	var sim := bare()
	var taro := grow(sim, "taro", Vector2i(2, 2))
	var wait: float = taro.stage_ready_utc - START
	MakeSpace.lift_out(sim, taro, START + 60.0)
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "it is in the satchel")
	var later := Sim.new(content, 3)
	later.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 90 * 86400.0)
	check(MakeSpace.potted(later, "taro") == 1 and int(MakeSpace.next_potted(later, "taro").stage) == 0, "and is there three months later, no older")
	var now := START + 90 * 86400.0
	var again := MakeSpace.set_down(later, "taro", Vector2i(4, 4), now)
	check(absf(again.stage_ready_utc - now - (wait - 60.0)) < 1.0, "it takes up growing where it left off")
	check(later.state.bag.potted.is_empty() and again.uid is int, "out of the satchel, with a number of its own")
	check(MakeSpace.set_down(later, "taro", Vector2i(1, 1), now).is_empty(), "there was only the one")
	again.merge({"stage": 3, "stage_ready_utc": null, "gift_ready_utc": now}, true)
	MakeSpace.lift_out(later, again, now + 50.0)
	again = MakeSpace.set_down(later, "taro", Vector2i(0, 0), now + 100.0)
	check(later.has_gift(again, now + 100.0), "what was ready to pick is ready still")


func test_older() -> void:
	var sim := bare()
	sim.state.bag.erase("potted")
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 10.0)
	check(sim.state.bag.potted == [], "an older home has room for plants in its satchel")


func test_aside() -> void:
	var sim := bare()
	put(sim, "bench", Vector2i(1, 1))
	grow(sim, "taro", Vector2i(2, 2))
	grow(sim, "pigface", Vector2i(5, 5))
	var before := all_of(sim)
	check(not sim.can_place("site_hut", Vector2i(1, 1), 0) and MakeSpace.would_fit(sim, "site_hut", Vector2i(1, 1), 0), "a hut would fit if they made way")
	check(not MakeSpace.would_fit(sim, "site_hut", Vector2i(4, 4), 0), "but not over the edge")
	check(MakeSpace.in_the_way(sim, "site_hut", Vector2i(1, 1), 0).size() == 2, "two things are in the way")
	var done := MakeSpace.clear(sim, "site_hut", Vector2i(1, 1), 0, START)
	check(done.moved.size() == 2 and done.stowed.is_empty() and sim.can_place("site_hut", Vector2i(1, 1), 0), "they moved, and there is room")
	check(all_of(sim) == before and is_sound(sim), "nothing is lost, and nothing stands on anything")


func test_full() -> void:
	var sim := bare()
	var kinds := ["pigface", "sea_spinach", "taro", "ginger"]
	for x in 6:
		for y in 6:
			grow(sim, kinds[(x + y) % 4], Vector2i(x, y))
	sim.state.home.terraces = ["terrace_1"]  # With no more room anywhere.
	var before := all_of(sim)
	var done := MakeSpace.clear(sim, "site_hut", Vector2i(0, 0), 0, START)
	check(done.stowed.size() == 9 and sim.state.bag.potted.size() == 9, "nine plants wait in the satchel")
	check(all_of(sim) == before and is_sound(sim), "and all of them are still there")
	sim.state.bag.stored_items.append({"id": "site_hut", "from_place": "long_sand", "skin": null})
	check(not sim.place_stored("site_hut", Vector2i(0, 0), 0, START).is_empty(), "the hut can be begun")


func test_stays() -> void:
	var sim := bare()
	put(sim, "site_hut", Vector2i(0, 0))
	check(not MakeSpace.would_fit(sim, "site_cottage", Vector2i(1, 1), 0), "what is being built stays put")
	sim = bare()
	sim.state.home.items.append({"id": Bond.SHELL, "uid": 900, "tile": [1, 1], "turn": 0})
	check(not MakeSpace.would_fit(sim, "site_hut", Vector2i(0, 0), 0), "so does a present")
	var room := bare()
	room.state.home.terraces = ["room_hut"]
	var corner: Vector2i = Content.rect_of("room_hut").position
	check(MakeSpace.would_fit(room, "bed", corner, 0) and not MakeSpace.would_fit(room, "hut", corner, 0) and not MakeSpace.would_fit(room, "site_cottage", corner, 0), "nothing makes way for a house in a house")
	check(not MakeSpace.would_fit(sim, "path", Vector2i(2, 2), 0) and not MakeSpace.would_fit(sim, "pot", Vector2i(2, 2), 0), "nothing makes way for a path or a pot")
	check(MakeSpace.clear(sim, "site_hut", Vector2i(0, 0), 0, START) == {"moved": [], "stowed": [], "was": []}, "and nothing is moved for something that can't go there")


func test_pot() -> void:
	var sim := bare()
	put(sim, "pot", Vector2i(1, 1))
	var plant := grow(sim, "taro", Vector2i(1, 1))
	check(not plant.is_empty(), "a plant in a pot")
	var done := MakeSpace.clear(sim, "site_hut", Vector2i(0, 0), 0, START)
	check(done.moved.size() == 1 and Sim.tile_of(plant) == Sim.tile_of(sim.state.home.items[0]) and is_sound(sim), "the plant goes with its pot")
	for x in 6:
		for y in 6:
			grow(sim, "pigface", Vector2i(x, y))
	sim.state.home.terraces = ["terrace_1"]
	var at := Sim.tile_of(plant)
	var before := all_of(sim)
	done = MakeSpace.clear(sim, "site_hut", Vector2i(clampi(at.x, 0, 3), clampi(at.y, 0, 3)), 0, START)
	check(sim.stored_count("pot") == 1 and MakeSpace.potted(sim, "taro") == 1, "with no room, both are in the satchel")
	check(all_of(sim) == before and is_sound(sim), "and nothing is lost")


## Where everything stands, whatever its number.
func plan(sim: Sim) -> Array:
	var out: Array = (sim.state.home.items + sim.state.home.plants).map(func(t: Dictionary) -> String: return "%s %s %d %s" % [t.id, t.tile, int(t.get("turn", 0)), t.get("stage", "")])
	out.sort()
	return out


func test_undo() -> void:
	for id: String in ["site_hut", "site_cottage"]:
		for full: bool in [false, true]:
			var sim := bare()
			put(sim, "bench", Vector2i(1, 1))
			put(sim, "pot", Vector2i(3, 2))
			put(sim, "log_stool", Vector2i(0, 0))
			for x in 6:
				for y in 6:
					if full or (x + y) % 3 == 0:
						grow(sim, ["taro", "pigface", "ginger"][(x * 5 + y) % 3], Vector2i(x, y))
			sim.state.home.plants[0].stage = 2
			var before := plan(sim)
			var done := MakeSpace.clear(sim, id, Vector2i(0, 0), 0, START)
			sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
			var large := sim.place_stored(id, Vector2i(0, 0), 0, START)
			check(not large.is_empty() and plan(sim) != before, "%s stands, and things made way" % id)
			MakeSpace.undo(sim, large, done.was, START + 5.0)
			check(plan(sim) == before, "all is as it was before the %s, in a garden that was %s" % [id, "full" if full else "half full"])
			check(sim.state.bag.potted.is_empty() and Sites.standing(sim).is_empty() and is_sound(sim), "and nothing is left in the satchel")
	var sim := bare()
	var taro := grow(sim, "taro", Vector2i(1, 1))
	var done := MakeSpace.clear(sim, "site_hut", Vector2i(0, 0), 0, START)
	var large := put(sim, "site_hut", Vector2i(0, 0))
	MakeSpace.lift_out(sim, taro, START)
	MakeSpace.undo(sim, large, done.was, START)
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "what was put away since then stays put away")
