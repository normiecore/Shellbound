extends "res://tests/faults.gd"
## Faults where those in the garden met each other, where a full garden kept visitors out, and where Build named a price or
## put its buttons.

const HERE := {"id": "quokka", "kind": 0, "spot": "ground", "count": 1}


func small_crab(state: Dictionary) -> void:
	var made := Sim.new(sim.content, 7)
	made.resume(state, GameClock.time())
	made.crabs.data.mine.append({"uid": 1, "kind": made.crabs.kinds.keys()[0], "glaze": 0, "name": "", "met_utc": GameClock.time() - 500000.0, "met_at": "long_sand",
		"age": "grown", "shell": "", "shared": 90, "last_day": "", "extra_day": "", "out": true, "ready_utc": null, "for_uid": -1})
	made.crabs._stamp(made.crabs.data.mine[0])
	made.crabs.data.next_uid = 2
	made.crabs.data.nook_given = true


## Has just these come to the garden, as if they had been drawn for this visit.
func come(list: Array) -> void:
	var key := "home %d %s" % [int(sim.state.visit.number), main.light_now()]
	main.wildlife._drawn = {key: list}
	main.wildlife._shown.erase(main.wildlife.at_home)
	main.wildlife._landing = key


## A visiting quokka and a small crab stood in the same spot.
func case_a_visitor_makes_way_for_a_small_crab() -> void:
	await quiet_home([])
	var state: Dictionary = sim.state.duplicate(true)
	small_crab(state)
	await open_home(state)
	check(main.crabs.at_home.pals.size() == 1, "a small crab is out")
	come([HERE])
	await until(func() -> bool: return not main.wildlife.at_home.ones.is_empty(), "a quokka visits", 20.0)
	var one: Critters.One = main.wildlife.at_home.ones[0]
	var p: SmallCrabs.Pal = main.crabs.at_home.pals[0]
	p.path.clear()
	p.tile = one.tile
	await until(func() -> bool: return one.tile != p.tile and one.path.is_empty() and one.node.position.distance_to(p.node.position) > 0.3, "the quokka steps aside", 20.0)


## Where the player comes from is walled in by furniture, so nobody on foot found a place although the garden had room.
func case_a_crowded_corner_keeps_nobody_out() -> void:
	await quiet_home([])
	var c := Critters.new()
	main.home.add_child(c)
	var pocket := [Vector2i(2, 5), Vector2i(2, 6)]
	c.build(main.look, func(t: Vector2i) -> Vector3: return Vector3(t.x, 0, t.y), func(t: Vector2i) -> bool: return pocket.has(t) or t.x > 3 and t.x < 9 and t.y >= 0 and t.y < 6)
	var all := []
	for x in 9:
		for y in 6:
			all.append(Vector2i(x, y))
	c.elsewhere = c.roomier(Vector2i(2, 5), all)
	check(c.elsewhere.x > 3 and c.elsewhere != Vector2i.MAX, "it looks where there is room: %s" % c.elsewhere)
	check(c.roomier(Vector2i(5, 3), all) == Vector2i.MAX, "and not when there is room already")
	c.show_these([HERE], 1, {}, Vector2i(2, 5), "day", func(_id: String) -> bool: return false)
	for i in 20:
		c._bring()
	check(c.has_placed("quokka") and c.ones[0].tile.x > 3, "and somebody comes there")
	c.queue_free()


## Somebody new who was due and found no place was counted as having come, so the wait for them began again.
func case_only_who_came_counts_as_company() -> void:
	await quiet_home([])
	var w := Wildlife.of(sim)
	w.met_utc.erase("quokka")
	w.dry = 2
	var open: Callable = main.wildlife.at_home._open
	main.wildlife.at_home._open = func(_t: Vector2i) -> bool: return false
	come([HERE])
	await until(func() -> bool: return main.wildlife._landing == "", "everybody has looked for a place", 20.0)
	check(main.wildlife.at_home.ones.is_empty() and int(w.dry) == 3, "nobody came, and that is counted: %d" % w.dry)
	main.wildlife.at_home._open = open
	come([HERE])
	await until(func() -> bool: return main.wildlife._landing == "", "and again", 20.0)
	check(not main.wildlife.at_home.ones.is_empty() and int(w.dry) == 0, "one came: %d" % w.dry)


## A wall was offered for less than it took, because the roof that comes with it was left out.
func case_a_wall_costs_what_it_says() -> void:
	await quiet_home([])
	for r: String in House.ROOFS:
		main.build.roof = r
		for w: String in House.COST:
			var says: Dictionary = main.build._wants("wall_" + w)
			check(says == House.cost_of("wall_%s+%s" % [w, r]), "%s under %s: %s" % [w, r, says])
	main.build.roof = "shingle"
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	var says: Dictionary = main.build._wants("wall_timber")
	check(Groundwork.change(sim, "wall_timber+shingle", Vector2i(2, 2), main.clock.now()) == "", "one square is drawn")
	main.home.refresh()
	for m: String in says:
		check(40 - int(sim.state.bag.materials[m]) == int(says[m]), "%s: said %s, took %d" % [m, says[m], 40 - int(sim.state.bag.materials[m])])


## The buttons beside a thing came up under the finger, and the touch went to what was behind them.
func case_a_button_that_is_coming_up_takes_the_touch() -> void:
	await quiet_home([["log_stool", 2, 3]])
	main.hands._warm = int(thing("log_stool").uid)
	main.hands.stay_warm()
	var a: Object = main.arrange
	await until(func() -> bool: return a._out >= 1.0 and not a.tokens.is_empty() and a.tokens[0].at != Vector2.INF, "the buttons are there", 10.0)
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = a.tokens[0].at
	a._out = 0.3
	a.tokens[0].age = 0.05
	check(a.token_at(e.position) < 0, "it can't be used yet")
	check(a.takes(e) and a._held.is_empty(), "and nothing behind it is touched")
	e.position += Vector2(0, 250)
	check(not a.takes(e), "a touch elsewhere is not its business")
