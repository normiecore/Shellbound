extends "res://tests/pastime_kit.gd"
## The two planks in the dead tree at River Mouth, reached from the garden with a touch.

func play() -> void:
	var perch := pastime("perch")
	light("day")
	sim.state.crab.place = "river_mouth"
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	await wait(2.0)
	main.hud.hush()
	var at: Vector3 = main.ashore.shores.river_mouth.transform * Shore.PLANKS
	main.view.turn = -1.0
	for i in 40:
		if Rect2(20, 60, 350, 600).has_point(on_screen(at)) and not main.view.is_position_behind(at) and perch.gap_to(on_screen(at)) < main.ashore.hook_gap(on_screen(at)):
			break
		main.view.turn = wrapf(main.view.turn + 0.2, -PI, PI)
		await wait(0.6)
	await picture("from_home")
	await tap_at(on_screen(at))
	await until(func() -> bool: return perch.on, "a touch on the planks goes over", 15.0)
	await wait(0.6)
	await picture("over")
	await until(func() -> bool: return perch.stage == perch.THERE, "and lands", 5.0)
	await wait(2.0)
	await picture("there")
	await tap_at(on_screen(main.crab.eyes_position()))
	await until(func() -> bool: return main.crab.tap_claw > 0.85, "the crab waves back", 6.0)
	await wait(0.4)
	await picture("wave")
	await wait(3.5)
	check(main.crab.tap_claw == 0.0, "and puts its claw down")
	perch.back()
	await until(func() -> bool: return not perch.on, "back again", 6.0)
	await wait(1.0)
	check(main.mode == main.Mode.HOME and main.person.position.distance_to(main.home.tile_middle(main.walker.tile)) < 0.1, "on the grass")
	check(perch.tap_home(on_screen(at), Vector3.ZERO, Vector3.DOWN), "it can be done again")
	await until(func() -> bool: return perch.on, "over again", 15.0)
	await wait(0.4)
	main.pastimes.leave()
	await wait(0.5)
	check(main.person.position.distance_to(main.home.tile_middle(main.walker.tile)) < 0.1, "called away in the air, they are at home")
	sim.state.crab.place = "long_sand"
	check(not perch.tap_home(on_screen(at), Vector3.ZERO, Vector3.DOWN), "nowhere else")
