extends "res://tests/pastime_kit.gd"
## The red boat beside the jetty, out on its rope and in again.

func play() -> void:
	var boat := pastime("drift")
	light("day")
	await stand_on("washing_cove")
	var beach: Shore = main.shore
	main.walker.enter(Vector2i(7, 13), beach.at, beach.can_walk)
	await wait(2.0)
	main.hud.hush()
	await picture("moored")
	await tap_at(on_screen(beach.global_transform * (boat._boat.position + Vector3(0, 0.3, 0))))
	await until(func() -> bool: return boat.on, "a touch on the boat", 12.0)
	await until(func() -> bool: return boat.stage == boat.OUT_THERE, "gets in", 5.0)
	await wait(3.0)
	await picture("going")
	await until(func() -> bool: return boat._gone >= 1.0, "and goes out", 15.0)
	await wait(1.0)
	await picture("out")
	var was: float = boat._spin
	await tap_at(Vector2(195, 500))
	check(boat._spin > was, "a touch rocks it")
	await wait(1.0)
	await picture("rocks")
	boat.back()
	await wait(1.0)
	check(main.mode == main.Mode.SHORE and main.walker.tile == boat.STAND and boat._boat.position.distance_to(boat.MOORED) < 0.1, "in again, and back on the jetty")
	await picture("back")
