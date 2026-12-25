extends "res://tests/pastime_kit.gd"
## The shells that ring at the edge of the cave's pool: they answer at any time, and once somebody has asked for it a song
## of three notes is sung back to her, with other notes on the way, no hurry and nothing to hear.

var song: Pastime
var caves: Shore


func play() -> void:
	song = pastime("song")
	light("day")
	await stand_on("sounding_caves")
	caves = main.shore
	await go_in()
	if wants("place"):
		await the_place()
	if wants("free"):
		await at_any_time()
	if wants("answer"):
		await sung_back()
	if wants("away"):
		await called_away()
	if wants("night"):
		await by_night()


func go_in() -> void:
	main.walker.enter(PearlPlace.STAND, caves.at, caves.can_walk)
	await wait(2.0)
	main.hud.hush()


func meet() -> void:
	sim.state.neighbours = {"pearl": {"told": {"met": main.clock.now() - 200000.0}}}
	Named.ensure(sim)


func shell(i: int) -> Vector2:
	return on_screen(caves.global_transform * PearlModels.middle(i))


func the_place() -> void:
	check(not caves.can_walk(PearlPlace.TILE), "nobody walks through the seat")
	check(caves.can_walk(PearlPlace.STAND) and not caves.is_cut_off(PearlPlace.STAND), "there is a way to it")
	for p: Array in Shore.SPOTS.sounding_caves.pickups:
		check(caves.can_walk(Vector2i(p[0], p[1])) and not caves.is_cut_off(Vector2i(p[0], p[1])), "what lies at %s can still be picked up" % [p])
	check(absf(PearlPlace.SEAT.y - 0.55) < 0.5, "the seat is within a small crab's reach")
	var draws := 0
	var triangles := 0
	for each: String in ["pearl_things", "pearl_shells", "pearl_rings"]:
		draws += 1
		triangles += (caves.extras[each].mesh as Mesh).get_faces().size() / 3
	print("place: %d draws, %d triangles" % [draws, triangles])
	check(triangles < 7500, "it is light enough")
	caves.show_life(sim)
	await wait(0.5)
	check(is_instance_valid(caves.extras.pearl_shells) and caves.extras.pearl_things.material_override == caves.extras.wall.material_override, "it stays when life on the beach is laid out again")
	await picture("place")


func at_any_time() -> void:
	main.walker.enter(Vector2i(4, 5), caves.at, caves.can_walk)
	await wait(2.0)
	for i in 3:
		await tap_at(shell(i))
		await until(func() -> bool: return song._lit[i] > 0.5, "shell %d lights up" % i, 12.0)
	check(not song.on and not song.is_done(), "and nothing has begun by it")
	await picture("free")


func sung_back() -> void:
	meet()
	await go_in()
	check(song.is_asked(), "she has asked")
	await tap_at(shell(2))
	await until(func() -> bool: return song.on, "a touch on a shell begins it", 20.0)
	await until(func() -> bool: return song._shows, "she sings", 12.0)
	await wait(0.5)
	var her: Animal = main.whereabouts.node_of("pearl")
	check(her != null and her.doing == "sing", "and is seen to: %s" % (her.doing if her else "nobody there"))
	await picture("sings")
	await until(func() -> bool: return not song._shows, "to the end", 12.0)
	await wait(0.5)
	check(her.doing != "sing", "then she listens")
	await wait(20.0)
	check(song.on and not song.is_done(), "nobody is hurried")
	await until(func() -> bool: return not song._shows, "she waits again", 12.0)
	await tap_at(shell(0))
	await wait(0.6)
	check(song._got == 1, "the first is right")
	await tap_at(shell(1))
	await wait(0.6)
	check(song._got == 0 and song.on, "another note is only another note")
	await until(func() -> bool: return song._shows, "and it is shown again", 12.0)
	await until(func() -> bool: return not song._shows, "to the end", 12.0)
	for i: int in song.PHRASE:
		await tap_at(shell(i))
		await wait(1.4)
	check(song.is_done(), "sung back")
	await wait(1.2)
	await picture("answered")
	await until(func() -> bool: return not song.on, "and it ends by itself", 20.0)
	await through_file()
	check(song.is_done() and not song.is_asked(), "it is kept with the home")
	main.walker.enter(PearlPlace.STAND, caves.at, caves.can_walk)
	await wait(2.0)
	await tap_at(shell(1))
	await until(func() -> bool: return song._lit[1] > 0.5, "they still ring afterwards", 12.0)
	check(not song.on, "without asking again")


func called_away() -> void:
	meet()
	await go_in()
	main.view.still = true
	song.ask()
	await wait(3.0)
	check(song.on, "it begins with less movement too")
	song.back()
	await wait(0.5)
	check(not song.on and main.mode == main.Mode.SHORE and song.is_asked(), "leaving half way loses nothing")
	song.ask()
	await wait(0.4)
	for i: int in song.PHRASE:  # As quickly as somebody can, over her singing.
		await tap_at(shell(i))
		await wait(0.3)
	check(song.is_done(), "nobody has to wait for her to finish")
	song.back()
	await wait(8.0)
	check(not song.on, "and leaving while the cave answers is all right")
	main.view.still = false


func by_night() -> void:
	light("night")
	sim.state.neighbours = {}
	meet()
	await go_in()
	song.ask()
	await until(func() -> bool: return song._shows, "she sings at night", 12.0)
	await wait(0.5)
	await picture("night")
	for i: int in song.PHRASE:
		song._touch(i)
	await wait(4.6)
	await picture("night_answered")
