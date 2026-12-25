extends "res://tests/house_test.gd"
## A floor above: what it costs and hands back, where its stairs go, what fits up there, and that no save is hurt. Draws nothing.


func _initialize() -> void:
	for test: String in ["floor_above", "stairs", "stairs_moved", "stairs_stay", "balcony", "furnished", "not_up_there", "kept_floor", "lost_floor", "looked_back_on", "at_random_above"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func above(tiles: Array) -> Array:
	return tiles.map(House.up)


func test_floor_above() -> void:
	var sim := rich(90, 90, 90)
	check(Groundwork.change(sim, TIMBER, House.up(ROOM[0]), START) == "under", "nothing hangs in the air")
	draw(sim, TIMBER, ROOM)
	check(purse(sim) == [78, 90, 90], "a room")
	draw(sim, "wall_stone+shell", above([ROOM[0], ROOM[1]]))
	check(House.floors(sim).size() == 2 and purse(sim) == [76, 84, 88], "and two squares on top of it, with a floor each: %s" % [purse(sim)])
	check(House.plan(sim).rooms.size() == 2 and House.plan(sim).roofs.size() == 1, "two rooms, one house")
	check(sim.terrace_of(House.up(ROOM[0])) == "above_terrace_1" and sim.terrace_of(House.up(ROOM[2])) == "" and sim.tiles_of("above_terrace_1").size() == 2, "up there is a level of its own")
	check(Groundwork.change(sim, House.REMOVE, ROOM[0], START) == "above", "what carries a floor stays")
	draw(sim, "roof_turf", [ROOM[0], ROOM[1]])
	draw(sim, "wall_lime+tile", above([ROOM[0]]))
	check(House.at(sim, House.up(ROOM[0])).wall == "lime" and House.at(sim, House.up(ROOM[0])).roof == "shell", "it is drawn over like any other")
	draw(sim, House.REMOVE, above(ROOM))
	draw(sim, House.REMOVE, ROOM)
	check(purse(sim) == [90, 90, 90] and sim.state.home.items.is_empty(), "and all of it comes back: %s" % [purse(sim)])


func test_stairs() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, above([ROOM[0]]))
	check(House.plan(sim).stairs.is_empty(), "a turret of one square has no room for stairs")
	draw(sim, TIMBER, above(ROOM))
	var foot: Array = House.plan(sim).stairs.keys().filter(func(t: Vector2i) -> bool: return not House.is_up(t))
	check(foot == [Vector2i(1, 1)], "a larger one has them at the back: %s" % [foot])
	check(House.other_end(sim, foot[0]) == House.up(foot[0]) and House.other_end(sim, House.up(foot[0])) == foot[0], "up and down")
	check(not sim.can_place("table", foot[0], 0) and not sim.can_place("table", House.up(foot[0]), 0) and sim.can_place("table", House.up(ROOM[1]), 0), "nothing is put in their way")
	put(sim, "table", ROOM[1])
	check(House.is_stair(sim, foot[0]), "and they stay where they are")
	var full := rich(90, 90, 90)
	for t: Vector2i in ROOM:
		put(full, "lantern", t)
	draw(full, TIMBER, ROOM)
	draw(full, TIMBER, above([ROOM[0]]))
	check(Groundwork.change(full, TIMBER, House.up(ROOM[1]), START) == "stairs" and House.floors(full).size() == 1, "no floor that nobody could get to")


	var corner := rich(90, 90, 90)
	draw(corner, TIMBER, ROOM)
	draw(corner, TIMBER, above([ROOM[3], ROOM[2], ROOM[1], ROOM[0]]))
	check(House.is_stair(corner, ROOM[0]), "from whichever end it was drawn")


func test_stairs_moved() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, above(ROOM))
	check(House.set_stair(sim, ROOM[3]) and House.is_stair(sim, House.up(ROOM[3])) and not House.is_stair(sim, ROOM[0]), "where they are wanted")
	put(sim, "table", ROOM[1])
	check(not House.set_stair(sim, ROOM[1]) and House.is_stair(sim, ROOM[3]), "but not through a table")
	check(not House.set_stair(sim, Vector2i(5, 5)), "nor out on the lawn")
	draw(sim, House.REMOVE, above([ROOM[3]]))
	check(House.is_stair(sim, ROOM[0]) or House.is_stair(sim, ROOM[2]), "if that square goes they find another")


## The square with the stairs could go when they had nowhere else to come up. At the next start they took the place of
## something that stood there.
func test_stairs_stay() -> void:
	var sim := rich(90, 90, 90)
	var row := [ROOM[0], ROOM[1]] + ([ROOM[3]] if (ROOM[3] - ROOM[1]).length() == 1 else [ROOM[2]])
	draw(sim, TIMBER, row)
	draw(sim, TIMBER, above(row))
	check(House.set_stair(sim, ROOM[0]) or House.is_stair(sim, ROOM[0]), "the stairs are at one end")
	put(sim, "lantern", House.up(row[1]))
	put(sim, "lantern", row[2])
	var had := purse(sim)
	check(Groundwork.change(sim, House.REMOVE, House.up(ROOM[0]), START) == "stairs", "they have nowhere else to go")
	check(House.is_stair(sim, ROOM[0]) and House.floors(sim).size() == 3 and purse(sim) == had, "so nothing has changed")
	sim.put_away(sim.item_at(House.up(row[1])))
	draw(sim, House.REMOVE, above(row))
	check(House.floors(sim).is_empty(), "the whole floor can still go")


func test_balcony() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, above([ROOM[0], ROOM[1]]))
	var had := purse(sim)
	draw(sim, House.BALCONY, above([ROOM[2], ROOM[3]]))
	check(purse(sim) == [had[0] - 4, had[1], had[2]] and House.at(sim, House.up(ROOM[2])).wall == "", "two wood a square")
	check(House.plan(sim).sides.values().any(func(l: Array) -> bool: return House.is_up(l[0]) and l[2] == "door"), "a door leads out to it")
	check(Groundwork.change(sim, "roof_turf", House.up(ROOM[2]), START) == "same" and Groundwork.change(sim, House.BALCONY, ROOM[2], START) == "same", "it has no roof, and the garden has no balcony")
	draw(sim, TIMBER, above([ROOM[2]]))
	draw(sim, House.BALCONY, above([ROOM[2], ROOM[0]]))
	draw(sim, House.REMOVE, above(ROOM))
	draw(sim, House.REMOVE, ROOM)
	check(purse(sim) == [90, 90, 90], "all of it comes back: %s" % [purse(sim)])


func test_furnished() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, above(ROOM))
	put(sim, "table", House.up(ROOM[3]))
	check(sim.item_at(House.up(ROOM[3])).id == "table" and sim.is_bare(ROOM[3]), "a table upstairs is not downstairs")
	check(Groundwork.change(sim, House.REMOVE, House.up(ROOM[3]), START) == "full", "and its floor stays under it")
	check(not sim.can_place("bench", House.up(ROOM[1]), 0), "nothing hangs over the edge")
	check(not sim.can_place("hut", House.up(ROOM[1]), 0), "nor is there a house in a house")
	draw(sim, House.BALCONY, above([ROOM[2]]))
	put(sim, "flag", House.up(ROOM[2]))
	check(House.scale_under(sim, sim.item_at(House.up(ROOM[2]))) == 1.0, "on a balcony a flag has the sky over it")
	check(House.scale_under(sim, put_low(sim)) < 0.9, "and under a roof it is a smaller one")
	draw(sim, House.REMOVE, ROOM.slice(1, 2))
	check(sim.can_place("log_edging", House.up(ROOM[3]), 1), "edging can lie up there")
	sim.state.bag.stored_items.append({"id": "log_edging", "from_place": "long_sand", "skin": null})
	check(not sim.place_stored("log_edging", House.up(ROOM[3]), 1, START).is_empty(), "and does")
	sim.put_away(sim.item_at(House.up(ROOM[3])))
	check(Groundwork.change(sim, House.REMOVE, House.up(ROOM[3]), START) == "full", "and keeps its floor as well")


## A flag in the room below.
func put_low(sim: Sim) -> Dictionary:
	sim.state.bag.stored_items.append({"id": "flag", "from_place": "long_sand", "skin": null})
	return sim.place_stored("flag", ROOM[1], 0, START)


func test_not_up_there() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, above(ROOM))
	var tile := House.up(ROOM[1])
	for ground: String in ["sand", "water", "boards", "moss"]:
		check(Groundwork.change(sim, ground, tile, START) != "", "no %s up there" % ground)
	check(not sim.can_plant(tile) and not sim.can_plant(ROOM[0]), "nothing grows in a floor, or through the stairs")


func reopened(sim: Sim) -> Sim:
	var again := Sim.new(sim.content, 1)
	again.state = JSON.parse_string(JSON.stringify(sim.state))
	Mend.home(again.state, sim.content, START)
	House.forget()
	return again


func test_kept_floor() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, "wall_reed+shell", above(ROOM))
	House.set_stair(sim, ROOM[2])
	put(sim, "table", House.up(ROOM[3]))
	var again := reopened(sim)
	check(House.floors(again).size() == 4 and House.is_stair(again, ROOM[2]), "a home that is opened again has its floor and its stairs")
	check(again.item_at(House.up(ROOM[3])).get("id") == "table", "and the table on it")
	sim.state.home.items.reverse()
	again = reopened(sim)
	check(House.floors(again).size() == 4 and again.item_at(House.up(ROOM[3])).get("id") == "table", "in whatever order it was written")


## A floor without a room under it can't be, and what stood on it is handed back.
func test_lost_floor() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, above(ROOM))
	put(sim, "table", House.up(ROOM[3]))
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return not (i.id == "house" and Sim.tile_of(i) == ROOM[3]))
	var again := reopened(sim)
	check(House.floors(again).size() == 3, "the square goes: %d" % House.floors(again).size())
	check(again.stored_count("table") + again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "table").size() == 1 and again.item_at(House.up(ROOM[3])).is_empty(), "the table doesn't")


func test_looked_back_on() -> void:
	var sim := rich(90, 90, 90)
	draw(sim, TIMBER, ROOM)
	draw(sim, "wall_stone+shell", above(ROOM))
	Then.keep(sim, START + 9000.0)
	var was := Then.home_at(sim, START + 9000.0)
	House.forget()
	check(House.map(was).size() == 8 and House.at(was, House.up(ROOM[0])).roof == "shell", "a home of an earlier day has its house")
	check(Then.difference(sim, sim.state.home_snapshots[-1]) == 0, "and nothing has moved")
	House.forget()


func test_at_random_above() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sim := rich(60, 60, 60)
	var brushes := [House.REMOVE, House.REMOVE, House.BALCONY, "moss", "sand", "water"]
	for w: String in House.WALLS:
		brushes.append("wall_%s+%s" % [w, House.ROOFS[rng.randi() % 5]])
		brushes.append("wall_%s+%s" % [w, House.ROOFS[rng.randi() % 5]])
	for r: String in House.ROOFS:
		brushes.append("roof_" + r)
	for i in 400:
		var from := Vector2i(rng.randi_range(0, 4), rng.randi_range(0, 4))
		var tiles := []
		for k in rng.randi_range(1, 6):
			tiles.append(House.up(from) if i % 2 else from)
			from += Rims.SIDES[rng.randi() % 4]
		draw(sim, brushes[rng.randi() % brushes.size()], tiles)
		if i % 5 == 0:
			var id: String = ["lantern", "table"][rng.randi() % 2]
			var free: Array = sim.levels().map(func(l: String) -> Array: return sim.tiles_of(l)).reduce(func(a: Array, b: Array) -> Array: return a + b, []).filter(func(t: Vector2i) -> bool: return sim.can_place(id, t, 0))
			if not free.is_empty() and sim.things_placed() < 6:
				put(sim, id, free[rng.randi() % free.size()])
		for t: Vector2i in House.floors(sim):
			check(House.map(sim).has(House.down(t)), "stroke %d: a floor on nothing" % i)
		for group: Array in House._joined(sim, House.floors(sim).keys()):
			check(group.size() < 2 or group.any(func(t: Vector2i) -> bool: return House.is_stair(sim, t)), "stroke %d: a floor without stairs" % i)
		check(purse(sim).min() >= 0, "never less than nothing")
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["lantern", "table"]:
			sim.state.home.items.erase(item)
	House.forget()
	var every := []
	every.assign(sim.tiles_of("terrace_1"))
	draw(sim, House.REMOVE, every.map(House.up))
	draw(sim, House.REMOVE, every)
	for i in 3:
		draw(sim, Groundwork.REMOVE, every)
	check(purse(sim) == [60, 60, 60] and sim.state.home.items.is_empty(), "after 400 strokes everything comes back: %s %d" % [purse(sim), sim.state.home.items.size()])
