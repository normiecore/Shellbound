extends "res://tests/pastime_kit.gd"
## The old ferry landing at River Mouth, played with a thumb: three lamps to turn, the boathouse and the bucket.

var lamps: Pastime
var river: Shore


func play() -> void:
	lamps = pastime("lamps")
	light("night" if wants("night") and not only.is_empty() else "day")
	await stand_on("river_mouth")
	river = main.shore
	await wait(1.0)
	main.hud.hush()
	if wants("lamps"):
		await the_lamps()
	if wants("closed"):
		await closed_as_the_last_one_turned()
	if wants("inside"):
		await inside()


func world(at: Vector3) -> Vector2:
	return on_screen(river.global_transform * at)


func the_lamps() -> void:
	main.walker.enter(Vector2i(7, 12), river.at, river.can_walk)
	await wait(2.0)
	await picture("before")
	for i in 3:
		while not lamps.is_right(i):
			var was: int = lamps._aims[i]
			await tap_at(world(BoathouseModels.LAMPS[i]))
			await until(func() -> bool: return lamps._aims[i] != was, "lamp %d turns" % (i + 1), 20.0)
			await wait(1.5)
			await picture("lamp_%d_%d" % [i + 1, lamps._aims[i]])
		await wait(1.5)
		await picture("lit_%d" % (i + 1))
	await until(func() -> bool: return lamps.is_open() and not lamps._busy, "the door opens", 12.0)
	await wait(1.0)
	await picture("open")


## The side a lamp shows is kept at once, and the door only heard of it when the turn was over.
func closed_as_the_last_one_turned() -> void:
	sim.state.quiet.lamps = {"aims": [0.0, 1.0, 1.0]}
	lamps.begin()
	main.walker.enter(lamps.STAND[2], river.at, river.can_walk)
	await wait(1.0)
	check(not lamps.is_open(), "with two of them right it is shut")
	lamps._turn(2)
	await wait(0.2)
	check(lamps.is_right(2) and not lamps.is_open(), "the third is on its way round")
	await through_file()
	await until(func() -> bool: return lamps.is_open() and not lamps._busy, "the door opens all the same", 12.0)


func in_room(at: Vector3) -> Vector2:
	return on_screen(pastime("boathouse")._root.global_transform * at)


func doors_open() -> void:
	if not lamps.is_open():
		sim.state.quiet.lamps = {"aims": [0.0, 1.0, 2.0], "open": true}
		lamps.begin()


func inside() -> void:
	doors_open()
	var room := pastime("boathouse")
	main.walker.enter(Vector2i(11, 12), river.at, river.can_walk)
	await wait(2.0)
	await tap_at(world(BoathouseModels.DOOR + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return room.on, "a touch on the door goes in", 20.0)
	await wait(4.0)
	await picture("room")
	await tap_at(in_room(room._lantern.position))
	await until(func() -> bool: return room._burns, "a touch lights the lantern", 20.0)
	await until(func() -> bool: return room._told() == 1, "it shows the first of them", 6.0)
	await wait(1.0)
	await picture("told_1")
	for i in 2:
		while room._to < room.MARKS[i + 1] - 0.5:
			var from := in_room(room._lantern.position)
			await stroke([from, from - Vector2(0, 160)], 0.8)
			await wait(0.4)
		await until(func() -> bool: return room._told() == i + 2, "and the next, further up", 8.0)
		await wait(1.5)
		await picture("told_%d" % (i + 2))
	for i in 4:
		if room._busy:
			break
		await tap_at(in_room(room._lantern.position))
		await wait(1.5)
	await until(func() -> bool: return room._drawn > 0.4, "the sail is pulled aside", 8.0)
	await picture("sail")
	await until(func() -> bool: return room.kept().get("seen", false), "and somebody looks in", 15.0)
	await wait(1.0)
	await picture("looks")
	await until(func() -> bool: return not room._busy, "all said", 10.0)
	await tap_at(in_room(room._lantern.position))
	await until(func() -> bool: return room._hang < 1.4, "from the top it comes down again", 10.0)
	await wait(1.0)
	await tap_at(in_room(BoathouseModels.BUCKET + Vector3(0, 0.3, 0)))
	await until(func() -> bool: return main.hud.is_open(), "the bucket asks", 12.0)
	await wait(0.6)
	await picture("bucket")
	room._take()
	await wait(3.0)
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "ferry_bucket"), "and goes home")
	main.walker.go([BoathouseModels.ENTRY] as Array[Vector2i], false)
	await wait(3.0)
	await tap_at(in_room(BoathouseModels.EXIT))
	await until(func() -> bool: return not room.on, "out at the door", 12.0)
	await wait(2.0)
	check(main.walker.tile == Vector2i(12, 12) and main.mode == main.Mode.SHORE, "onto the boards")
	await picture("outside")
