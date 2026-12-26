extends "res://tests/home_base.gd"
## The water wheel (core/wheel.gd): where its water goes and what the belt does, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/wheel_test.gd

const T0 := 1782000000.0


func play() -> void:
	water()
	where_ropes_go()
	belt()
	kept()
	await by_hand()


func fresh(built: int) -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = {}
	lay(s, "water_wheel", 2, 2).built = built
	return s


func lay(s: Sim, id: String, x: int, y: int) -> Dictionary:
	var item := {"id": id, "from_place": "long_sand", "skin": null, "uid": 5000 + s.state.home.items.size(), "tile": [x, y], "turn": 0}
	s.state.home.items.append(item)
	return item


func water() -> void:
	var s := fresh(1)
	lay(s, "channel_clay", 4, 2)
	lay(s, "channel_clay", 5, 2)
	lay(s, "channel_clay", 2, -2)
	lay(s, "channel_clay", 3, -2)
	lay(s, "pot", 2, -6)
	check(Workshop.watered(s).has(Vector2i(1, 1)) and not Workshop.watered(s).has(Vector2i(0, 2)), "the wheel waters what is right beside it")
	check(Workshop.running(s).keys().size() == 2, "and channels on its own terrace run from it: %s" % [Workshop.running(s)])
	check(Wheel.landings(s).is_empty(), "nothing goes up yet")
	s.state.home.items[0].built = 2
	check(Wheel.fills(s) == [Vector2i(2, -2)] and Workshop.running(s).size() == 4, "then buckets go to the nearest channel above, and it runs on: %s" % [Workshop.running(s)])
	check(Workshop.watered(s).has(Vector2i(4, -3)) and not Workshop.watered(s).has(Vector2i(2, -6)), "a pot further up is still dry")
	s.state.home.items[0].built = 3
	check(Workshop.watered(s).has(Vector2i(2, -6)), "then that is watered too")
	var up := s._add_plant("sea_daisy", Vector2i(4, -3), "long_sand", T0)
	var dry := s._add_plant("sea_daisy", Vector2i(0, -4), "long_sand", T0)
	s._advance_plants(T0)
	check(up.cared_this_stage and not dry.cared_this_stage, "it is as good as a watering by hand, where the water comes")
	s.state.home.items.remove_at(0)
	check(Workshop.watered(s).is_empty(), "without the wheel all is dry")


func where_ropes_go() -> void:
	var s := fresh(3)
	lay(s, "pot", 2, -2)
	check(Wheel.landings(s) == [{"tile": Vector2i(2, -2), "level": "terrace_2", "to": "pot"}], "a pot has a rope if there is no channel: %s" % [Wheel.landings(s)])
	lay(s, "channel_clay", 5, -4)
	check(Wheel.landings(s).size() == 1 and Wheel.landings(s)[0].to == "channel", "one rope for a terrace, and the channel has it")
	check(Workshop.watered(s).has(Vector2i(2, -2)), "the pot there still has its water")
	lay(s, "pot", 5, 5)
	check(not Workshop.watered(s).has(Vector2i(5, 5)) or Wheel.landings(s).any(func(l: Dictionary) -> bool: return l.level == "terrace_1"), "no water without a rope")
	var better := lay(s, "water_wheel", 0, 4)
	better.built = 4
	check(Wheel.standing(s) == better, "of two, the ropes are of the one that does more")


func belt() -> void:
	var s := fresh(4)
	var wheel: Dictionary = s.state.home.items[0]
	var bench := lay(s, "saw_bench", 0, 4)
	s.state.bag.materials = {"driftwood": 25}
	check(Wheel.saw(s) == bench and Wheel.work_saw(s, T0) == 0, "the belt goes to the saw")
	check(int(s.state.bag.materials.driftwood) == 21, "which takes what can be spared, and leaves twenty: %s" % s.state.bag.materials)
	check(Wheel.work_saw(s, T0 + 1.0) == 0, "it is at work")
	var later := T0 + s.walk_seconds() + 1.0
	check(Wheel.work_saw(s, later) == 2 and int(s.state.bag.materials.planks) == 2 and Refine.load_of(bench) == 0, "the planks come by themselves, and it rests")
	s.state.bag.materials = {"driftwood": 90, "planks": 18}
	Wheel.work_saw(s, later)
	check(Refine.load_of(bench) == 2, "it stops at twenty planks: %d" % Refine.load_of(bench))
	Refine.take_back(s, bench)
	Wheel.turn_belt(s, wheel)
	Wheel.work_saw(s, later)
	check(Wheel.saw(s).is_empty() and Refine.load_of(bench) == 0 and wheel.look == {"belt": 0}, "with the belt off nothing is taken")
	Wheel.turn_belt(s, wheel)
	check(Wheel.saw(s) == bench and not wheel.has("look"), "and on again")
	wheel.built = 3
	check(Wheel.saw(s).is_empty(), "there is no belt before it is built")


func kept() -> void:
	var s := fresh(4)
	Wheel.turn_belt(s, s.state.home.items[0])
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 100.0)
	var wheel := Wheel.standing(again)
	check(Stages.built(wheel) == 4 and not Wheel.is_belt_on(wheel), "a belt that is off stays off")
	s.state.home.items[0].look = {"belt": "x"}
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 100.0)
	check(Stages.built(Wheel.standing(again)) == 4 and Wheel.is_belt_on(Wheel.standing(again)), "a damaged one is on")


func thing(id: String) -> Dictionary:
	var at: int = sim.state.home.items.find_custom(func(i: Dictionary) -> bool: return i.id == id)
	return {} if at < 0 else sim.state.home.items[at]


func token(kind: String) -> int:
	return main.arrange.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)


func by_hand() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	for step: String in ["made:rope", "made:bricks", "made:planks", "planks_used", "tokens"]:
		sim.mark_seen(step)
	sim.state.places.get_or_add("river_mouth", {"spots": [], "refills_utc": 0.0}).visits = 1
	sim.state.bag.materials = {"planks": 5, "bricks": 6, "rope": 2}
	put("site_water_wheel", Vector2i(2, 1))
	await wait(0.6)
	await tap_thing("site_water_wheel", Vector3(0, 0.2, 0))
	await until(func() -> bool: return thing("water_wheel").size() > 0, "with all of it there, it is a wheel")
	await wait(2.0)
	await picture("wheel_1")
	await tap_thing("water_wheel", Vector3(0, 1.0, 0))
	await until(func() -> bool: return sim.seen("wheel_1"), "a touch sends it round, and it says what it does")
	var wheel := thing("water_wheel")
	put("channel_clay", Vector2i(3, -2))
	wheel.built = 4
	sim.state.bag.materials = {"driftwood": 60}
	put("saw_bench", Vector2i(0, 4))
	await until(func() -> bool: return Refine.load_of(thing("saw_bench")) == 4, "the belt fills the saw")
	check(int(sim.state.bag.materials.driftwood) == 52, "with eight pieces of wood")
	await wait(1.0)
	await picture("wheel_4")
	thing("saw_bench").look.done_utc = main.clock.now() - 1.0
	await until(func() -> bool: return int(sim.state.bag.materials.get("planks", 0)) == 4, "the planks come by themselves")
	await tap_thing("water_wheel", Vector3(0, 1.0, 0))
	await until(func() -> bool: return sim.seen("wheel_4"), "it says what the belt does")
	await until(func() -> bool: return token("belt") >= 0 and main.arrange.token_at(main.arrange.tokens[token("belt")].at) >= 0, "the belt's button lies beside it")
	await wait(0.3)
	await picture("belt")
	await tap_at(main.arrange.tokens[token("belt")].at)
	await until(func() -> bool: return not Wheel.is_belt_on(wheel), "it takes the belt off")
	Refine.take_back(sim, thing("saw_bench"))
	await wait(3.0)
	check(Refine.load_of(thing("saw_bench")) == 0, "and the saw takes nothing more")
	await picture("belt_off")
