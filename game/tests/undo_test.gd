extends "res://tests/groundwork_test.gd"
## Going back over what was drawn: everything is as it was, to the last stone, and what has changed since is left alone.
## Draws nothing.


func _initialize() -> void:
	for test: String in ["every_ground", "houses", "own_boards", "pieces_made", "one_by_one", "at_random", "spent", "used", "nothing_drawn", "another_home", "a_seed"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func home_of(sim: Sim) -> String:
	var stored: Array = sim.state.bag.stored_items.map(func(t: Dictionary) -> String: return JSON.stringify(t))
	stored.sort()
	var purse := {}
	for id: String in sim.state.bag.materials:
		if int(sim.state.bag.materials[id]) != 0:
			purse[id] = int(sim.state.bag.materials[id])
	return JSON.stringify([sim.state.home.items, sim.state.home.plants, purse, stored])


func stroke(sim: Sim, undo: BuildUndo, what: String, tiles: Array) -> void:
	var before := BuildUndo.look(sim)
	draw(sim, what, tiles)
	undo.keep(sim, before)


func there_and_back(sim: Sim, what: String, tiles: Array) -> void:
	var undo := BuildUndo.new()
	var was := home_of(sim)
	stroke(sim, undo, what, tiles)
	check(home_of(sim) != was, "%s changes something" % what)
	check(not undo.back(sim).is_empty() and home_of(sim) == was, "and %s is taken back" % what)
	check(not undo.can(sim), "once")


func test_every_ground() -> void:
	var sim := rich()
	put(sim, "bench", Vector2i(1, 1))
	draw(sim, "boards", [Vector2i(6, 1)])
	for what: String in Groundwork.SURFACES:
		there_and_back(sim, what, [Vector2i(6, 2), Vector2i(7, 2), Vector2i(3, 3)])
	draw(sim, "sand", [Vector2i(6, 2), Vector2i(7, 2), Vector2i(3, 3)])
	there_and_back(sim, "moss", [Vector2i(6, 2), Vector2i(3, 3)])
	there_and_back(sim, Groundwork.REMOVE, [Vector2i(6, 2), Vector2i(7, 2), Vector2i(3, 3)])


func test_houses() -> void:
	var sim := rich(60, 60, 60)
	var hall := [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(2, 3)]
	there_and_back(sim, "wall_timber+shingle", hall)
	draw(sim, "wall_timber+shingle", hall)
	there_and_back(sim, "wall_stone+shingle", hall)
	there_and_back(sim, "roof_thatch", hall)
	there_and_back(sim, "wall_reed+shingle", hall.map(House.up))
	draw(sim, "wall_reed+shingle", hall.map(House.up))
	there_and_back(sim, House.REMOVE, hall.map(House.up))
	var undo := BuildUndo.new()
	var was := home_of(sim)
	var before := BuildUndo.look(sim)
	var lines: Dictionary = House.plan(sim).sides
	var changed := false
	for line: Vector3i in lines.keys():
		changed = changed or House.set_side(sim, lines[line][0], lines[line][1], "window")
	undo.keep(sim, before)
	check(changed and home_of(sim) != was and not undo.back(sim).is_empty() and home_of(sim) == was, "windows are taken back")


func test_own_boards() -> void:
	var sim := rich()
	for id: String in [Land.BOARDS, Land.BOARDS, Land.SEED]:
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	there_and_back(sim, "boards", [Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1)])
	there_and_back(sim, "grass", [Vector2i(6, 1), Vector2i(7, 1)])


func test_pieces_made() -> void:
	var sim := rich()
	there_and_back(sim, "path", [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)])
	draw(sim, "path", [Vector2i(2, 2), Vector2i(3, 2)])
	there_and_back(sim, "path", [Vector2i(4, 2)])
	there_and_back(sim, Groundwork.REMOVE, [Vector2i(2, 2), Vector2i(3, 2)])


func test_one_by_one() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var were := []
	for step: Array in [["boards", Vector2i(6, 1)], ["sand", Vector2i(7, 1)], ["moss", Vector2i(7, 1)], ["wall_reed+shingle", Vector2i(3, 3)], [Groundwork.REMOVE, Vector2i(7, 1)]]:
		were.append(home_of(sim))
		stroke(sim, undo, step[0], [step[1]])
	while not were.is_empty():
		check(not undo.back(sim).is_empty() and home_of(sim) == were.pop_back(), "step %d" % were.size())


## Anything, in any order, all the way back.
func test_at_random() -> void:
	seed(7)
	var brushes: Array = Groundwork.SURFACES + ["path", Groundwork.REMOVE, Groundwork.REMOVE, House.REMOVE, "wall_timber+tile", "wall_stone+turf", "wall_open", "roof_thatch"]
	for go in 12:
		var sim := rich(30, 30, 30)
		put(sim, "bench", Vector2i(1, 1))
		put(sim, "lantern", Vector2i(4, 4))
		var undo := BuildUndo.new()
		var were := []
		for i in 25:
			var from := Vector2i(randi_range(0, 8), randi_range(0, 5))
			var tiles := []
			for j in randi_range(1, 5):
				tiles.append(House.up(from) if randf() < 0.2 else from)
				from += Land.WAYS.pick_random()
			var was := home_of(sim)
			var before := BuildUndo.look(sim)
			draw(sim, brushes.pick_random(), tiles)
			undo.keep(sim, before)
			if undo._steps.size() > were.size():
				were.append(was)
			else:
				check(home_of(sim) == was, "what changes nothing is no step")
		while not were.is_empty():
			var left := were.size()
			if undo.back(sim).is_empty() or home_of(sim) != were.pop_back():
				check(false, "home %d, step %d is taken back" % [go, left])
				break


func test_spent() -> void:
	var sim := rich()
	draw(sim, "stone", [Vector2i(6, 1)])
	var undo := BuildUndo.new()
	stroke(sim, undo, Groundwork.REMOVE, [Vector2i(6, 1)])
	sim.state.bag.materials.stone = 0
	var was := home_of(sim)
	check(undo.back(sim).is_empty() and home_of(sim) == was and not undo.can(sim), "a stone that has been used can't be laid again")


func test_used() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	stroke(sim, undo, "boards", [Vector2i(6, 1)])
	put(sim, "lantern", Vector2i(6, 1))
	var was := home_of(sim)
	check(undo.back(sim).is_empty() and home_of(sim) == was, "nothing is left hanging in the air")
	sim = rich()
	undo = BuildUndo.new()
	stroke(sim, undo, "sand", [Vector2i(2, 2)])
	stroke(sim, undo, "sand", [Vector2i(3, 2)])
	put(sim, "bench", Vector2i(2, 4))
	sim.state.bag.materials.driftwood += 5
	check(not undo.back(sim).is_empty() and not undo.back(sim).is_empty(), "what happens elsewhere is no matter")
	check(purse(sim) == [25, 20, 20] and not sim.item_at(Vector2i(2, 4)).is_empty(), "and stays")


func test_nothing_drawn() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	check(not undo.can(sim) and undo.back(sim).is_empty(), "nothing to take back")
	stroke(sim, undo, "grass", [Vector2i(2, 2)])
	check(not undo.can(sim), "and lawn on lawn is nothing")


func test_another_home() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	stroke(sim, undo, "sand", [Vector2i(2, 2)])
	sim.state = sim.state.duplicate(true)
	check(not undo.can(sim), "a home that was opened since has steps of its own")


func test_a_seed() -> void:
	var sim := rich()
	sim.state.bag.seeds = {"taro": 1}
	var plant := sim.plant_seed("taro", Vector2i(3, 3), START)
	check(sim.unplant(plant) and sim.state.home.plants.is_empty() and int(sim.state.bag.seeds.taro) == 1, "a seed is a seed again")
	plant = sim.plant_seed("taro", Vector2i(3, 3), START)
	plant.stage = 1
	check(not sim.unplant(plant) and sim.state.home.plants.size() == 1, "but not once it has come up")
