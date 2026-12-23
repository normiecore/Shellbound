extends "res://tests/home_base.gd"
## Sits and lies on everything there is to rest on, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_rest_test.gd


func play() -> void:
	await sitting()
	await reclining()
	await swinging()
	await rocking()
	await bathing()
	await old_swing()
	await lifted()
	await reopened()
	await making()


func sitting() -> void:
	put("log_stool", Vector2i(2, 2))
	put("floor_cushion", Vector2i(4, 2))
	await tap_thing("log_stool", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.person.action == "sit", "the stool is sat on")
	await picture("stool")
	await tap_thing("floor_cushion", Vector3(0, 0.15, 0))
	await until(func() -> bool: return main.person.action == "floor", "the cushion is sat on")
	await picture("cushion")


func making() -> void:
	var made := await make_by_hand("log_stool")
	check(made.get("id", "") == "log_stool", "a stool is made from its pocket")


func clear() -> void:
	main.walker.stop()
	sim.state.home.items = []
	main.home.refresh()
	await wait(1.5)


func how_far(id: String, part: String) -> float:
	var node: Node3D = main.home.part_of(int(thing(id).uid), part)
	return node.basis.get_rotation_quaternion().get_angle() if node else -1.0


## The furthest it goes in a few seconds.
func reach(id: String, part: String, seconds := 4.0) -> float:
	var most := 0.0
	var left := seconds
	while left > 0.0:
		await wait(0.1)
		left -= 0.1
		most = maxf(most, how_far(id, part))
	return most


func on_it(id: String) -> bool:
	return main.furniture.sets.rest.riding(thing(id)) and main.walker._hop.is_empty()


func reclining() -> void:
	await clear()
	put("deck_chair", Vector2i(4, 2))
	put("parasol", Vector2i(1, 1))
	await tap_thing("deck_chair", Vector3(0, 0.55, -0.2))
	await until(func() -> bool: return on_it("deck_chair") and main.person.rotation.x < -0.15, "the deck chair tips whoever sits in it back")
	await picture("deck_chair")
	await tap_thing("parasol", Vector3(0.38, 0.05, 0.5))
	await until(func() -> bool: return main.person.action == "lie", "somebody lies down on the mat")
	await wait(1.0)
	check(main.person.rotation.x < -1.2, "flat on their back, not still leaning as in the chair")
	await picture("parasol")


func swinging() -> void:
	await clear()
	put("rope_swing", Vector2i(2, 2))
	await tap_thing("rope_swing", Vector3(0, 0.45, 0))
	await until(func() -> bool: return on_it("rope_swing"), "the swing is sat on")
	var idle := await reach("rope_swing", "swing", 6.0)
	check(idle > 0.05, "and it moves by itself (%.2f)" % idle)
	var part: Node3D = main.home.part_of(int(thing("rope_swing").uid), "swing")
	var seat: Vector3 = part.global_transform * (ObjectModels.seat("rope_swing")[0] - FurnitureModels.moves("rope_swing").swing)
	check(seat.distance_to(main.person.global_position) < 0.08, "whoever is on it goes with it")
	for i in 2:
		main._touch_thing(thing("rope_swing"))
		await wait(0.3)
	await wait(1.5)
	var high := await reach("rope_swing", "swing", 4.0)
	check(high > idle + 0.1 and high < 0.64, "a touch sends it higher (%.2f after %.2f)" % [high, idle])
	await picture("swing")
	main.walker.go([Vector2i(5, 5)] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking() and main.walker._hop.is_empty(), "they get off")
	check(absf(main.person.rotation.x) < 0.01, "and stand up straight")
	await until(func() -> bool: return main.furniture.sets.rest._moving.is_empty(), "it comes to rest", 60.0)
	check(how_far("rope_swing", "swing") < 0.001, "hanging straight down")


func rocking() -> void:
	for each: Array in [["rocking_chair", "chair", 0.40], ["hanging_chair", "egg", 0.9]]:
		await clear()
		put(each[0], Vector2i(3, 2), 1)
		await tap_thing(each[0], Vector3(0, each[2], 0.1))
		await until(func() -> bool: return on_it(each[0]) and main.person.action == "sit", "%s is sat in" % each[0])
		check(await reach(each[0], each[1]) > 0.02, "%s moves" % each[0])
		await picture(each[0])
		main.walker.stop()
		await wait(1.2)
		check(how_far(each[0], each[1]) >= 0.0 and not main.furniture.sets.rest._moving.is_empty(), "%s goes on a little after they get up" % each[0])


func bathing() -> void:
	await clear()
	put("bath_tub", Vector2i(2, 2))
	sim.state.kitchen.hot_until_utc = null
	check(not Kitchen.is_hot(sim, main.clock.now()), "not warm before the bath")
	await tap_thing("bath_tub", Vector3(0, 0.4, 0.4))
	await until(func() -> bool: return on_it("bath_tub") and main.person.action == "floor", "somebody gets into the bath")
	await until(func() -> bool: return Kitchen.is_hot(sim, main.clock.now()), "and it warms them")
	check(main.furniture.sets.rest._puffs.any(func(p: Node3D) -> bool: return p.visible), "it steams")
	main._touch_thing(thing("bath_tub"))
	await wait(0.2)
	check(on_it("bath_tub"), "a touch splashes, and leaves them in it")
	await picture("bath")
	main.walker.go([Vector2i(5, 5)] as Array[Vector2i], false)
	await wait(1.0)
	check(not main.furniture.sets.rest._puffs.any(func(p: Node3D) -> bool: return p.visible), "the steam goes when they do")


func old_swing() -> void:
	await clear()
	put("arbour", Vector2i(2, 2))
	await tap_thing("arbour", Vector3(0, 1.1, 0))
	await until(func() -> bool: return on_it("arbour"), "the arbour is sat in")
	check(await reach("arbour", "swing") > 0.04, "and its board swings")
	await picture("arbour")


## Into the satchel with somebody on it, out of it, in mid air.
func lifted() -> void:
	for id: String in ["rope_swing", "rocking_chair", "bath_tub", "deck_chair"]:
		await clear()
		var item := put(id, Vector2i(2, 2))
		main._touch_thing(item)
		await until(func() -> bool: return on_it(id), "%s is in use" % id)
		main.walker.stop()  # As the hand does when it lifts anything.
		main.furniture.put_away(item)
		sim.put_away(item)
		main.home.refresh()
		await wait(1.2)
		check(main.person.action == "" and absf(main.person.rotation.x) < 0.01 and main.furniture.sets.rest._moving.is_empty(), "%s can be put away while in use" % id)
		check(sim.stored_count(id) >= 1, "%s is in the satchel" % id)


## Saved while on the swing, and opened again: everything is where it was and can be used.
func reopened() -> void:
	await clear()
	put("rope_swing", Vector2i(2, 2))
	main._touch_thing(thing("rope_swing"))
	await until(func() -> bool: return on_it("rope_swing"), "back on the swing")
	var saved := SaveFile.encode(sim.state)
	var again := Sim.new(main.content, 3)
	again.resume(SaveFile.decode(saved), main.clock.now() + 60.0)
	check(again.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "rope_swing" and int(i.turn) == 0), "the swing is saved")
	check(again.seen("used:rope_swing") and again.seen("told:higher"), "and so is having been told")
	main.walker.stop()
