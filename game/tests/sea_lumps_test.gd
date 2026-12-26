extends "res://tests/pastime_kit.gd"
## The lump from the sea, from the water's edge to the satchel, by touch. See play/sea_lumps.gd.
##   scripts/test.py sea_lumps


func play() -> void:
	main.nipper._visit = 4
	sim.state.crab.leaves_utc = main.clock.now() + 9e6
	sim.crabs.data.waiting = {}
	sim.state.tides.merge({"now": "", "done": true}, true)
	sim.mark_seen("used:" + SeaFinds.BENCH)
	light("day")
	if wants("edges"):
		await _every_edge()
	if wants("first"):
		await _the_first()
	if wants("later"):
		await _not_before_somebodys_eyes()
	if wants("back"):
		await _somebodys()


func lumps() -> SeaLumps:
	return main.sea_lumps


## A new one, as if time had gone by. `id` picks which.
func brings(id := "") -> void:
	Unfold.met_alone(sim, SeaFinds.PART, main.clock.now())
	SeaFinds.of(sim).merge({"lump": null, "last_utc": null}, true)
	SeaFinds.step(sim, main.clock.now())
	if id != "":
		SeaFinds.lump(sim).id = id


func up_home() -> void:
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	await wait(1.0)


func task(id := Tasks.LUMP) -> Dictionary:
	for t: Dictionary in Tasks.all(sim, main.words):
		if t.id == id:
			return t
	return {}


func has_idea(id: String) -> bool:
	main.nipper._rethink()
	return main.nipper._all.any(func(i: Dictionary) -> bool: return i.id == id)


## Every place it may lie: in shallow water, with a way there and back, and nothing else to pick up or stand on right beside it.
func _every_edge() -> void:
	brings()
	for place: String in main.content.landings():
		await up_home()
		await stand_on(place)
		await wait(1.0)
		var beach: Shore = main.shore
		check(SeaLumps.EDGES.has(place) and lumps().tile().x >= 0, "it lies somewhere at %s" % place)
		var stands := []
		for s: Dictionary in pastime("fishing").SPOTS.get(place, []):
			stands.append(Vector2i(s.from[0], s.from[1]))
		for edge: Array in SeaLumps.EDGES[place]:
			var name := "%s %s" % [place, edge]
			var t := Vector2i(edge[0], edge[1])
			var at := SeaLumps._lies(beach, edge)
			check(beach.can_walk(t) and t != beach.spot("entry") and not main.walker.find_path(beach.spot("entry"), {t: true}).is_empty(), "%s can be walked to" % name)
			check(at.y < 0.0 and at.y > -0.24, "%s is shallow: %.2f" % [name, at.y])
			check(beach.can_walk(t) and Vector2(at.x - beach.at(t).x, at.z - beach.at(t).z).length() > 0.44, "%s is clear of feet" % name)
			check(not Shore.SPOTS[place].pickups.any(func(p: Array) -> bool: return Vector2i(p[0], p[1]) == t) and t not in stands, "%s is nobody else's" % name)
			check(main.ashore.crab_along(beach.global_transform * (at + Vector3(0, 0.1, 0)), Vector3.UP) > 6.0, "%s is not under a claw" % name)
	SeaFinds.of(sim).lump = null
	await up_home()


## Touches the lump, from wherever they are.
func pick_up() -> void:
	main.nipper._place(main.shore.spot("entry"))
	main.turn_towards(lumps()._node.global_position)
	await wait(2.0)
	var on := func() -> Vector2: return on_screen(lumps()._node.global_position + Vector3(0, SeaLumps.HIGH, 0))
	check(in_view(on.call()), "it can be seen from where they are")
	await tap_at(on.call())
	await until(func() -> bool: return SeaFinds.in_bag(sim), "one touch picks it up", 25.0)


func _the_first() -> void:
	main.ideas_on = true
	main.nipper.body.visible = true
	await up_home()
	check(task().is_empty() and lumps().tile().x < 0, "nothing before its turn")
	brings()
	check(has_idea("lump_home"), "Nipper has seen it from home")
	check(task().steps.size() == 1 and task().place == sim.state.crab.place, "fetching it is in mind, and nothing that comes after")
	await stand_on("washing_cove")
	await wait(1.0)
	check(lumps().tile().x >= 0, "it is there for whoever comes down")
	await picture("lump_ashore")
	check(has_idea("lump"), "and Nipper knows where")
	var before := lumps().tile()
	lumps().begin()
	await wait(1.0)
	check(lumps().tile() == before, "it lies where it lay when the game is opened again")
	main.nipper.choose(main.nipper.key_of(["lump"]))
	await until(func() -> bool: return main.walker.is_walking(), "a touch on the line sets off", 5.0)
	await until(func() -> bool: return not main.walker.is_walking(), "and gets there", 30.0)
	check(maxi(absi(main.walker.tile.x - before.x), absi(main.walker.tile.y - before.y)) <= 1, "to where it lies")
	main.hud.hush()
	await pick_up()
	await wait(0.3)
	var said: String = main.hud.toast_text()
	check(SeaFinds.all().washed_bottle.crusted in said and main.words.sea_lumps.where in said, "Nipper says what he makes of it, and where to clean it: %s" % said)
	check(lumps().tile().x < 0, "it is gone from the beach")
	await wait(1.0)
	await picture("lump_taken")
	main.satchel.open()
	await wait(0.8)
	var cloth: Cloth = main.hud.cloth
	var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "lump")
	check(at >= 0 and at < 2, "it lies at the front of the satchel: %d" % at)
	main.hud.hush()
	await tap_at(cloth.middle_of(at))
	await wait(0.3)
	check(main.hud.toast_text() == main.words.sea_lumps.about, "a touch on it says what it is")
	check(cloth.act.is_empty(), "there is no bench down here to go to")
	cloth.open = false
	await through_file()
	check(SeaFinds.in_bag(sim), "it is still there after closing the game")
	await up_home()
	check(task().steps.size() == 2 and task().steps[0].done and task().steps[1].idea == "lump_bench" and has_idea("lump_bench"), "without a workbench, that comes first")
	sim.state.home.items = []
	put(SeaFinds.BENCH, Vector2i(3, 3))
	check(task().steps[1].idea == "lump_clean" and has_idea("lump_clean"), "then rubbing it clean")
	main.satchel.open("", "washed_bottle")
	await wait(0.8)
	check(cloth.act.get("says", "") == main.words.sea_lumps.bench, "the button leads to the workbench")
	await picture("lump_in_satchel")
	await tap_at(cloth.act_box().get_center() if cloth.has_method("act_box") else cloth.middle_of(cloth.chosen))
	await until(func() -> bool: return not cloth.open and (main.walker.is_walking() or main.hud.is_open()), "and goes there", 5.0)
	await wait(4.0)
	main.crabs.close_book()
	main.hud.close()
	await wait(1.0)
	SeaFinds.rub(sim, range(SeaFinds.ACROSS * SeaFinds.DOWN))
	check(task().steps.size() == 3 and task().steps[2].idea == "lump_mend" and has_idea("lump_mend"), "clean, it is to be mended")
	main.satchel.open("", "washed_bottle")
	await wait(0.8)
	check(cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "lump" and t.name == "Green bottle"), "and goes by its own name")
	await picture("lump_clean")
	cloth.open = false
	for p: Dictionary in SeaFinds.parts("washed_bottle"):
		SeaFinds.choose(sim, p.part, p.of.keys()[-1])
	sim.state.bag.materials.fibre = 9
	SeaFinds.mend_it(sim, main.clock.now())
	check(task().is_empty() and not has_idea("lump_mend"), "mended, it is off their mind")
	main.ideas_on = false


## The next one comes while the player is on the beach. It isn't seen to appear, and later ones aren't asked for.
func _not_before_somebodys_eyes() -> void:
	await up_home()
	SeaFinds.of(sim).made = {"washed_bottle": {"n": 3, "t": 1.0}}
	SeaFinds.of(sim).lump = null
	await stand_on("sounding_caves")
	await wait(1.0)
	brings("washed_jar")
	var which := "%s %s washed_jar 0" % [sim.state.crab.place, sim.state.crab.walks]
	var there := func() -> Vector3: return main.shore.global_transform * SeaLumps._lies(main.shore, lumps()._edge(main.shore, which))
	main.turn_towards(there.call())
	await wait(3.0)
	check(lumps()._is_seen(there.call()) and lumps().tile().x < 0, "nothing pops up while they look that way")
	check(not has_idea("lump"), "nor does anybody point at it")
	main.view.swing(main.view.turn + PI, 0.5)
	await until(func() -> bool: return lumps().tile().x >= 0, "it has come once they look round", 10.0)
	check(not has_idea("lump") and not has_idea("lump_home"), "by now they know, and nobody asks")
	check(not task().is_empty() and task().place == "sounding_caves", "it is only in mind")
	await pick_up()
	check(SeaFinds.of(sim).told.has("where") or main.words.sea_lumps.where in main.hud.toast_text(), "where to clean it is said once")
	SeaFinds.of(sim).lump = null
	brings()
	await up_home()
	await until(func() -> bool: return lumps().tile().x >= 0 or lumps()._is_seen(main.ashore.land().global_transform * SeaLumps._lies(main.ashore.land(), SeaLumps.EDGES.sounding_caves[0])), "from home it comes when it can't be seen", 5.0)
	main.ashore.go_down()
	await wait(0.5)
	check(lumps().tile().x >= 0, "and at the latest when somebody sets off to the beach")
	await quickly(func() -> bool: return main.mode == main.Mode.SHORE, "getting down")
	SeaFinds.of(sim).lump = null
	await up_home()


## A mended find that somebody is missing lies in the satchel, and the line says whose it is.
func _somebodys() -> void:
	for id: String in SeaFinds.all().keys().filter(SeaFinds.is_owned):
		var one: Dictionary = SeaFinds.all()[id]
		SeaFinds.of(sim).carry = id
		var t := task(Tasks.LUMP_BACK + id)
		check(t.get("title", "") == one.line and not t.done, "%s is in mind" % id)
		check(has_idea("lump_back"), "%s can be asked about" % id)
		check(main.nipper._goal_line(main.nipper._all.filter(func(i: Dictionary) -> bool: return i.id == "lump_back")[0], 0) == one.line, "%s has its line" % id)
		main.hopes.way_to(t)
		main.satchel.open()
		await wait(0.6)
		var at: int = main.hud.cloth.things.find_custom(func(x: Dictionary) -> bool: return x.kind == "sea_carry")
		check(at == 0, "%s lies in the satchel" % id)
		main.hud.hush()
		await tap_at(main.hud.cloth.middle_of(at))
		await wait(0.3)
		check(Tasks.who_is(sim, one.to) in main.hud.toast_text(), "%s: a touch says whose it is: %s" % [id, main.hud.toast_text()])
		await picture("back_" + id)
		main.hud.cloth.open = false
		await wait(0.5)
		check(not SeaFinds.give_back(sim, one.to, main.clock.now()).is_empty() and task(Tasks.LUMP_BACK + id).done, "%s is done once they have it" % id)
