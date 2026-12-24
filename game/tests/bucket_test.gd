extends "res://tests/pastime_kit.gd"
## The ferry bucket at home, played with a thumb: let down to the crab, drawn up, looked into, let down again.

var bucket: Pastime
var thing: Dictionary


func play() -> void:
	bucket = pastime("bucket")
	light("night" if wants("night") and not only.is_empty() else "day")
	thing = put("ferry_bucket", main.free_tile_near(Vector2i(3, 4)))
	await wait(1.0)
	main.hud.hush()
	await picture("garden")
	if wants("round"):
		await a_round()
	if wants("ends"):
		await all_the_ends()
	if wants("away"):
		await called_away()


func begin_it() -> void:
	check(bucket.use(thing), "the bucket belongs to it")
	await until(func() -> bool: return bucket.on, "it is begun", 15.0)


## A touch where nothing else is.
func tap() -> void:
	await tap_at(Vector2(60, 640))


func a_round() -> void:
	await begin_it()
	await wait(2.0)
	check(not main.home.things[int(thing.uid)].visible, "it is only in one place")
	await picture("hung")
	await stroke([Vector2(200, 300), Vector2(200, 480)], 0.8)
	await until(func() -> bool: return bucket.low > 0.45, "it goes down", 10.0)
	await picture("halfway")
	await until(func() -> bool: return bucket.stage == bucket.GIVING, "the crab has it on its head", 15.0)
	for at: Array in [[1.0, "asks"], [2.4, "fetches"], [4.2, "brings"], [4.95, "over"], [6.0, "given"]]:
		await until(func() -> bool: return bucket._g >= at[0], at[1], 10.0)
		await picture(at[1])
	await until(func() -> bool: return bucket.stage == bucket.HANGING, "and is done", 10.0)
	check(bucket._holds() == "chalk", "the first is the chalk")
	await tap()
	await until(func() -> bool: return bucket.stage == bucket.OPEN, "it comes up to be looked into", 15.0)
	await wait(2.0)
	await picture("open")
	var was: int = bucket.end.times
	await tap_at(main.view.unproject_position(bucket._bucket.global_position + Vector3(0, 0.6, 0)))
	await wait(0.3)
	check(bucket.end.times == was + 1, "a touch gets an answer")
	await wait(1.0)
	await tap()
	await until(func() -> bool: return bucket.stage == bucket.GIVING and bucket._g > 3.0 and bucket._taking, "down again, and the crab takes it back", 20.0)
	await picture("takes")
	await until(func() -> bool: return bucket.stage == bucket.HANGING, "and gives it another", 20.0)
	check(bucket._holds() not in ["", "chalk"], "which is another")
	var held: String = bucket._holds()
	main.pastimes.leave()
	await wait(1.5)
	check(main.home.things[int(thing.uid)].visible and is_instance_valid(bucket._shown), "it stands in the garden again, with that in it")
	check(main.crab.give == 0.0, "and the claw is its own again")
	await picture("garden_after")
	await through_file()
	check(bucket._holds() == held, "and it is still in there the next day")


func all_the_ends() -> void:
	for id: String in BucketEnds.ALL:
		bucket.kept().holds = id
		await begin_it()
		bucket._open()
		await wait(2.5)
		await picture("end_" + id)
		for i in 2:
			await tap_at(main.view.unproject_position(bucket._bucket.global_position + Vector3(0, 0.6, 0)))
			await wait(0.9)
			await picture("end_%s_%d" % [id, i + 1])
		check(bucket.end != null and bucket.end.times == 2, "%s answers" % id)
		main.pastimes.leave()
		await wait(0.5)


## The phone rings at every sort of moment.
func called_away() -> void:
	for g: float in [-1.0, 0.5, 2.6, 5.3, 8.0]:
		bucket.kept().clear()
		await begin_it()
		if g >= 0.0:
			await wait(1.5)
			await tap()
			await until(func() -> bool: return bucket.stage == bucket.GIVING, "down", 15.0)
			await until(func() -> bool: return bucket._g >= g or bucket.stage == bucket.HANGING, "to %.1f" % g, 15.0)
		main.pastimes.leave()
		await wait(0.4)
		check(main.home.things[int(thing.uid)].visible and main.crab.give == 0.0 and bucket._root == null, "left at %.1f and all is in its place" % g)
		check((bucket._holds() == "") == (g < 0.0), "left at %.1f with what it was given" % g)
		check(g < 0.0 or bucket._holds() == "chalk" and bucket._seen().size() == 1, "left at %.1f and it is the chalk, once" % g)
	bucket.kept().holds = "something that was taken out of the game"
	await begin_it()
	await wait(1.0)
	main.pastimes.leave()
