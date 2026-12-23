extends "res://tests/play_test.gd"
## Nipper left to himself: every habit begins, ends, and is dropped at once when he is wanted. Then a finger on him.
## godot --headless --path game -s res://tests/nipper_test.gd

var nipper: Nipper
var body: NipperModel


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 8.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://nipper_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	(load("res://tests/shot.gd") as Script).furnish(main)
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	main.ideas_on = false  # He would have things to say, and this is about the rest of him.
	nipper = main.nipper
	body = nipper.body
	body.reparent(main.home, false)
	nipper._place(main.free_tile_near(Vector2i(4, 5)))
	await wait(3.0)
	poses()
	await habits()
	await naps()
	await company()
	await fingers()
	await play()
	for f in failures:
		printerr("FAILED: " + f)
	print("Nipper test passed" if failures.is_empty() else "Nipper test failed")
	quit(0 if failures.is_empty() else 1)


func on_ground() -> bool:
	return main.open_at_home(nipper._tile) and body.position.distance_to(main.home.tile_middle(nipper._tile)) < 0.75


## However he holds himself, nothing of him is under the ground, and no foot is off it.
func poses() -> void:
	var one := CreatureModels.nipper(main.look)
	root.add_child(one)
	for what: String in ["", "polish", "sit", "ride", "peer", "cheer", "curious", "pleased", "proud", "sleepy", "unsure", "asleep", "tickle", "startle"]:
		one.pose = what
		one.mood = what
		one.asleep = what == "asleep"
		if what == "tickle":
			one.tickle(3.0)
		elif what == "startle":
			one.startle()
		var least := INF
		for i in 90 if what != "asleep" else 240:
			one.step(0.033)
			if i % 15 == 14:
				for at in one.rig.points():
					least = minf(least, at.y)
		check(least > -0.012, "%s goes %.3f into the ground" % [what, -least])
	one.free()


func habits() -> void:
	nipper._place(Vector2i(3, 4))  # With a clear way to the edge.
	for what: String in ["polish", "peer", "sea", "leaf"]:
		await until(func() -> bool: return nipper._path.is_empty() and not body.is_occupied() and nipper._calm > 0.0, "he is free for %s" % what)
		check(nipper.life._begin(what), "there is a way to %s" % what)
		if what == "sea":
			await until(func() -> bool: return body.pose == "sit", "he sits down by the sea", 60.0)
			check(body.position.distance_to(nipper.life._sit) < 0.02, "at the edge")
			check(sim.terrace_of(nipper._tile) != "", "on firm ground")
		await until(func() -> bool: return nipper.life.habit != what, "%s comes to an end" % what, 200.0)
		check(on_ground(), "after %s he stands where he can" % what)
		check(not nipper.life._leaf.visible, "no leaf is left over")
		check(nipper.life._next > 5.0, "then all is quiet")


## Asleep on request, until somebody says his name, so to speak.
func naps() -> void:
	nipper.asleep = true
	await wait(4.0)
	check(nipper.asleep and body._doze > 0.95, "he is fast asleep")
	nipper.say("Hm?")
	check(not nipper.asleep, "speaking wakes him")
	await wait(4.0)
	check(body._doze < 0.05, "and he is up again")
	nipper.asleep = true
	await wait(3.0)
	nipper.startle(main.crab.eyes_position())
	check(not nipper.asleep and body._fright > 0.0, "a sneeze wakes him with a start")
	await until(func() -> bool: return body._fright <= 0.0, "he gets over it")


func company() -> void:
	main.person.action = "floor"
	await until(func() -> bool: return body.pose == "sit", "he sits when you sit", 60.0)
	check(nipper._tile != main.walker.tile, "beside you")
	main.person.action = ""
	await until(func() -> bool: return body.pose == "", "and gets up when you do")


func fingers() -> void:
	main.walker.enter(nipper._beside(nipper._tile, 1), main.home.tile_middle, main.open_at_home)
	await wait(2.0)
	await until(func() -> bool: return nipper._path.is_empty() and nipper._hop >= 1.0, "he stands still")
	main.view.cut()
	await wait(1.0)
	var at := on_screen(body.global_transform * NipperLife.SPOT)
	check(in_view(at), "he can be reached")
	var turn: float = main.view.turn
	check(nipper.rub(at, at + Vector2(8, 0), Vector2(8, 0)), "a finger on him is for him")
	for i in 6:
		nipper.rub(at, at + Vector2(6, 0), Vector2(6, 0))
	check(body._fond > 0.0 and not body.is_giggling(), "a stroke pleases him")
	for i in 14:
		var by := Vector2(9, 0) * (1.0 if i % 2 else -1.0)
		nipper.rub(at, at + by, by)
	check(body.is_giggling(), "to and fro tickles")
	check(is_equal_approx(turn, main.view.turn), "and the view stays where it was")
	check(not nipper.rub(at + Vector2(0, -260), at + Vector2(9, -260), Vector2(9, 0)), "a finger beside him turns the view")


func play() -> void:
	(load("res://tests/crab_film.gd") as Script).fill(main, ["biscuit", "teacup"])
	await until(func() -> bool: return nipper.life._playmate() != null, "a small crab has time for him", 60.0)
	await until(func() -> bool: return nipper.life._playmate() != null and nipper.life._begin("play"), "they play", 60.0)
	var friend: SmallCrabs.Pal = nipper.life._friend
	await until(func() -> bool: return nipper.life.habit == "" or nipper.life._stage > 1, "they begin", 60.0)
	if nipper.life.habit == "play":  # It may have been called away.
		check(nipper._tile.distance_squared_to(friend.tile) in [2, 4], "with room for four claws between them")
	await until(func() -> bool: return nipper.life.habit != "play", "and stop", 60.0)
