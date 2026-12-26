extends "res://tests/pastime_kit.gd"
## Fishing, from the rod coming off its foot to somebody new in the crab's shell. See play/pastimes/fishing.gd.

const PLACES := ["long_sand", "river_mouth", "green_pool", "washing_cove", "grass_shoulder", "sounding_caves"]


## Nothing is drawn between two pictures, which takes most of the time. Needs --fixed-fps.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


func play() -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	sim.state.crab.leaves_utc = main.clock.now() + 9e6
	Calm.part(sim, "cup").told = true
	if wants("rod"):
		await _rod_comes_along()
	Unfold.met_alone(sim, Fishing.PART, main.clock.now())
	Fishing.of(sim).told = {"open": true, "taken": true, "cast": true}
	if wants("spots"):
		await _every_spot()
	if wants("trip"):
		await _a_trip()
	if wants("home"):
		await _home_again()
	if wants("pail"):
		await _a_larger_one()
	if wants("chance"):
		_chances()


func _rod_comes_along() -> void:
	var cup := pastime("cup")
	cup.start()
	await wait(1.0)
	check(cup.also().is_empty(), "nobody is told of the rod before its turn")
	Unfold.met_alone(sim, Fishing.PART, main.clock.now())
	await wait(1.0)
	check(not cup.also().is_empty(), "then it can be taken along")
	await picture("rod_1_offer")
	cup.also().do.call()
	await wait(0.3)
	check(Fishing.is_along(sim) and not cup.on, "it is in the bag")
	await wait(1.4)
	await picture("rod_2_gone")
	main.satchel.open()
	await wait(0.8)
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "rod"), "and lies in the satchel")
	await picture("rod_3_satchel")
	main.hud.close()
	main.hud.cloth.open = false
	await through_file()
	check(cup.is_away(), "it is still along after closing the game")
	cup.start()
	await wait(0.6)
	check(not Fishing.is_along(sim) and cup._rod.visible, "whoever comes for the cup puts it back")
	cup.leave()
	await wait(0.4)


## Each has somewhere to stand, water under it, and a view of the float with nothing in front.
func _every_spot() -> void:
	Fishing.take_along(sim)
	var fishing := pastime("fishing")
	for landing: String in ["long_sand", "river_mouth", "washing_cove", "grass_shoulder", "sounding_caves"].filter(func(l: String) -> bool: return only.size() < 2 or l in only):
		light("day")
		await stand_on(landing)
		await wait(0.5)
		check(fishing._marks.size() >= 3, "rings are out at %s: %d" % [landing, fishing._marks.size()])
		await picture("spots_%s" % landing)
		for place: String in fishing.SPOTS:
			if Shore.landing_of(place) != landing:
				continue
			for i: int in fishing.SPOTS[place].size():
				var s: Dictionary = fishing.SPOTS[place][i]
				var name := "%s %d" % [place, i]
				var tile := Vector2i(s.from[0], s.from[1])
				check(main.shore.can_walk(tile), "%s has somewhere to stand" % name)
				var at := Vector3(s.at[0], fishing._level(place), s.at[1])
				check(main.shore.floor_at(at.x, at.z) < at.y - 0.02, "%s is water: %.2f" % [name, main.shore.floor_at(at.x, at.z)])
				if not main.shore.can_walk(tile):
					continue
				if place != landing:
					sim.walked_in = place
				main.walker.enter(tile, main.shore.at, main.shore.can_walk)
				main.person.position = main.shore.at(tile)
				fishing.spot = fishing._spot(place, i)
				fishing.start()
				await wait(2.6)
				check(fishing.stage == fishing.OUT, "%s can be cast at" % name)
				var float_at: Vector3 = fishing._float.global_position
				var ray: Vector3 = main.view.global_position.direction_to(float_at)
				var clear := func() -> bool: return main.ashore.crab_along(main.view.global_position, ray) > main.view.global_position.distance_to(float_at)
				if not clear.call():
					print("%s: crab %.2f near" % [name, main.ashore.near])
				check(clear.call(), "the crab is not before %s" % name)
				await picture("spot_%s_%d" % [place, i])
				fishing.leave()
				sim.walked_in = ""
				await wait(0.3)
		main.ashore.go_up()
		await quickly(func() -> bool: return main.mode == main.Mode.HOME, "getting home from %s" % landing)


func _a_trip() -> void:
	Fishing.take_along(sim)
	light("dusk")
	await stand_on("long_sand")
	await wait(0.5)
	var fishing := pastime("fishing")
	var mark: Dictionary = fishing._marks[0]
	fishing._go(mark.spot)
	await until(func() -> bool: return fishing.on, "walking up to a ring", 30.0)
	await until(func() -> bool: return fishing._hooked, "somebody pulling", 40.0)
	check(fishing.next_step().get("say") == main.words.what_next.fishing.pull, "it says when to pull")
	await picture("trip_1_pull")
	await wait(6.0)
	check(fishing.stage == fishing.OUT and fishing._hooked, "whoever looked away still has them on the line")
	fishing._pull()
	await wait(0.4)
	await picture("trip_2_up")
	await until(func() -> bool: return fishing.stage == fishing.HELD, "holding it up", 10.0)
	await wait(1.6)
	await picture("trip_3_held")
	check(Wildlife.has_met(sim, fishing.held.id) and Fishing.of(sim).best.has(fishing.held.id), "it is in the book")
	fishing.next_step().do.call()
	await wait(1.6)
	await picture("trip_4_bucket")
	var full := [["sand_whiting", 31.0], ["swallowtail_dart", 40.0], ["mulloway", 84.0], ["mulloway", 128.0]]
	sim.state.fishing.bucket = []
	for f: Array in full.slice(0, 2):
		check(Fishing.keep(sim, {"id": f[0], "cm": f[1], "place": "long_sand", "light": "dusk"}, 1.0), "%s fits" % f[0])
	fishing.held = {"id": "mulloway", "cm": 84.0, "place": "long_sand", "light": "dusk"}
	check(not Fishing.has_room(sim, fishing.held), "a large one takes two places")
	fishing._fish = Animal.make(main.look, "mulloway")
	fishing._fish.scale = Vector3.ONE * 0.84 / FishKit.UNIT
	fishing._root.add_child(fishing._fish)
	fishing._hold_up()
	fishing._look_at_catch()
	await wait(1.6)
	await picture("trip_5_large")
	fishing._into_bucket()
	await wait(0.6)
	check(main.hud.is_open(), "with a full bucket it asks who goes back")
	await picture("trip_6_who")
	fishing._swap(0)
	await wait(0.4)
	check(Fishing.bucket(sim).size() == 2 and Fishing.filled(sim) == 3, "and somebody makes room")
	check(not Fishing.can_go_in({"id": "mulloway", "cm": 128.0}) and Fishing.can_go_in({"id": "longfin_eel", "cm": 128.0}), "the longest stay in the sea, but an eel curls up")
	fishing.leave()
	await wait(0.5)
	main.satchel.open()
	await wait(0.8)
	await picture("trip_7_satchel")
	main.hud.cloth.open = false
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME, "getting home")


func _home_again() -> void:
	light("day")
	sim.state.fishing.bucket = [{"id": "sand_whiting", "cm": 31.0, "place": "long_sand", "light": "day", "t": 1.0}, {"id": "yellowfin_bream", "cm": 36.0, "place": "river_mouth", "light": "day", "t": 1.0},
		{"id": "rainbowfish", "cm": 9.0, "place": "green_pool", "light": "dawn", "t": 1.0}, {"id": "from_a_newer_build", "cm": 9.0, "place": "green_pool", "light": "dawn", "t": 1.0}]
	Fishing.take_along(sim)
	await wait(0.6)
	var bucket := pastime("fish_bucket")
	var cup := pastime("cup")
	cup.start()
	await wait(1.5)
	await picture("home_0_beside")
	cup.leave()
	await wait(0.3)
	bucket.start()
	await wait(3.0)
	check(bucket.on and SeaLife.who(sim).get("yellowfin_bream") == null, "a touch on the bucket tips nobody out")
	await picture("home_1_ask")
	bucket.leave()
	await wait(0.4)
	check(Fishing.bucket(sim).size() == 4, "and they stay in it if nobody wants to")
	bucket.start()
	await wait(1.5)
	bucket.next_step().do.call()
	await wait(1.7)
	await picture("home_1_tipping")
	await until(func() -> bool: return not bucket.on, "all of them going in", 20.0)
	check(SeaLife.who(sim).has("yellowfin_bream") and SeaLife.who(sim).rainbowfish.place == "green_pool", "they live in the shell now")
	check(Fishing.bucket(sim).size() == 1, "and whoever this build doesn't know waits in the bucket")
	for id: String in Fishing.all():
		SeaLife.let_in(sim, id, "river_mouth", "day")
	await wait(1.0)
	await picture("home_2_after")
	var room := pastime("sea_room")
	room.enter()
	await until(func() -> bool: return room.on, "going down", 20.0)
	await wait(5.0)
	await picture("home_3_room")
	check(room.says("rainbowfish").contains("Green Pool"), "it says where they came from: %s" % room.says("rainbowfish"))
	room.leave()
	await wait(0.5)
	AnimalBook.tab = "fish"
	for id: String in ["sand_whiting", "mulloway", "old_wife", "rainbowfish"]:
		Fishing.caught(sim, {"id": id, "cm": 30.0, "place": "long_sand", "light": "day"}, main.clock.now())
	KinBook._chosen = true  # Else it opens at those who live here.
	main.wildlife.open_page()
	await wait(1.5)
	await picture("home_4_book")


## Once the bucket has been full, a pail for six can be made of planks, and whoever was in the one is in the other.
func _a_larger_one() -> void:
	light("day")
	Fishing.take_along(sim)
	var in_it := []
	for i in 3:
		in_it.append({"id": "sand_whiting", "cm": 30.0, "place": "long_sand", "light": "day", "t": 1.0})
	sim.state.fishing.bucket = in_it
	sim.state.fishing.told.erase("full")
	sim.state.fishing.pail = false
	sim.state.bag.materials.planks = 1
	await wait(0.6)
	var bucket := pastime("fish_bucket")
	bucket.start()
	await wait(1.5)
	check(bucket.also().is_empty(), "nobody is offered a pail before the bucket was too small")
	sim.state.fishing.told.full = true
	await wait(0.6)
	check(bucket.also().get("say", "") == main.words.fishing.pail, "then it is offered")
	bucket.also().do.call()
	await wait(0.4)
	check(not Fishing.has_pail(sim) and sim.state.bag.materials.planks == 1, "not without the planks")

	await picture("pail_1_short")
	sim.state.bag.materials.planks = 4
	bucket.also().do.call()
	await wait(1.2)
	check(Fishing.has_pail(sim) and sim.state.bag.materials.planks == 1 and Fishing.bucket(sim).size() == 3, "three planks, and everybody is still in it")
	check(bucket.also().is_empty(), "one is enough")
	await picture("pail_2_made")
	bucket.leave()
	await wait(0.5)
	for i in 3:
		check(Fishing.keep(sim, {"id": "luderick", "cm": 40.0, "place": "grass_shoulder", "light": "day"}, 2.0), "there is room for six")
	check(not Fishing.keep(sim, {"id": "luderick", "cm": 40.0, "place": "grass_shoulder", "light": "day"}, 2.0), "and not for seven")
	var ashore := pastime("fishing")
	ashore.held = {"id": "silver_trevally", "cm": 41.0, "place": "grass_shoulder", "light": "day"}
	for large: float in [1.0, 1.45]:
		sim.state.options.text = large
		main.apply_wishes()
		ashore._ask_who_goes()
		await wait(0.8)
		await picture("pail_who_%d" % int(large * 100))
		check(main.hud.is_open(), "it asks who goes, with six in it")
		main.hud.close()
		await wait(0.4)
	sim.state.options.text = 1.0
	main.apply_wishes()
	ashore.held = {}
	await through_file()
	check(Fishing.has_pail(sim) and Fishing.bucket(sim).size() == 6, "it is still a pail after closing the game")
	main.satchel.open()
	await wait(0.8)
	await picture("pail_3_satchel")
	main.hud.close()
	main.hud.cloth.open = false
	bucket.start()
	await wait(1.5)
	await picture("pail_4_six")
	bucket.next_step().do.call()
	await until(func() -> bool: return not bucket.on, "all six going in", 25.0)
	sim.state.fishing.pail = false
	sim.state.bag.materials.planks = 3
	bucket.start()
	await wait(1.0)
	check(bucket.next_step().get("say", "") == main.words.fishing.pail, "an empty one can be made larger too")
	bucket.next_step().do.call()
	await wait(0.8)
	check(Fishing.has_pail(sim) and not bucket.on, "and then there is nothing left to do there")


## Everybody can be met by whoever goes on, and what is unusual stays unusual.
func _chances() -> void:
	var now: float = main.clock.now()
	for place: String in PLACES:
		for light_: String in ["dawn", "day", "dusk", "night"]:
			check(not Fishing.plan(sim, place, 0, light_, now, 1).is_empty(), "somebody lives at %s at %s" % [place, light_])
	sim.state.wildlife.met_utc = {}
	Fishing.of(sim).merge({"n": 0, "dry": 0}, true)
	var seen := {}
	var casts := 0
	while seen.size() < 24 and casts < 600:
		var place: String = PLACES[casts % PLACES.size()]
		var light_: String = ["dawn", "day", "dusk", "night"][(casts / PLACES.size()) % 4]
		var fish := Fishing.plan(sim, place, casts % 4, light_, now, casts)
		check(fish.cm >= Wildlife.all()[fish.id].caught.cm[0] and fish.cm <= Fishing.longest(fish.id), "%s is a size it can be" % fish.id)
		fish.merge({"place": place, "light": light_})
		Fishing.caught(sim, fish, now)
		seen[fish.id] = int(seen.get(fish.id, 0)) + 1
		casts += 1
	check(seen.size() == 24, "all twenty-four were met: %d in %d casts" % [seen.size(), casts])
	print("met all in %d casts: %s" % [casts, seen])
	check(not seen.has("old_wife"), "and one that is only somewhere else wasn't")
	var hidden := 0
	for n in 60:
		hidden += int(Fishing.plan(sim, "river_mouth", 4, "day", now, n, "walkway").id == "old_wife")
	check(hidden > 35, "it is there most of the time: %d of 60" % hidden)
