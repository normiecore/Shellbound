extends "res://tests/play_test.gd"
## The giant crab: what a touch on it meets, what gets out of the way ashore, its habits, its sleep, and a stroke.
##   scripts/test.py giant

const DT := 1.0 / 30.0


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	var path := "user://giant_test_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME and main._page <= 0.05, "the home opens")
	main.ideas_on = false
	await wait(1.0)
	main.moods.opened(90000.0)
	check(main.moods._waking >= 0.0, "after a day away it wakes up for you")
	await wait(1.0)
	check(main.crab.asleep > 0.0, "slowly")
	await until(func() -> bool: return main.moods._waking < 0.0, "it has found you", 20.0)
	touched()
	aside()
	apart()
	legs()
	habits()
	await sleeps()
	await brushed()
	await stroked()
	await makes()
	main.save_file.erase()
	for f in failures:
		printerr("FAILED: " + f)
	print("Giant test passed" if failures.is_empty() else "Giant test failed")
	quit(0 if failures.is_empty() else 1)


## From straight ahead, every part is where it is seen to be.
func touched() -> void:
	var crab: CrabModel = main.crab
	var ahead := crab.transform_here().basis.z
	for i in 2:
		var hit := crab.touched(crab.eye(i) + ahead * 30.0, -ahead)
		check(hit.get("what") == "eye" and hit.get("side") == i, "eye %d is under a touch on it: %s" % [i, hit])
	check(crab.touched(crab.face() + ahead * 30.0, -ahead).get("what") == "face", "so is its face")
	var claw := crab.on_claw(Vector3(0, 0, 1.0))
	var above := crab.touched(claw + Vector3(0, 30, 0), Vector3.DOWN)
	check(above.get("what") == "claw" and above.get("side") == 0, "so is its small claw: %s" % above)
	check(absf(above.get("along", 0.0) - 30.0) < 2.5, "as far off as it is")
	check(crab.touched(crab.position + Vector3(0, 60, 0), Vector3.UP).is_empty(), "the sky is not the crab")
	check(crab.touched(crab.position + Vector3(0, 6, 0) - ahead * 40.0, ahead).get("what") == "shell", "from behind it is all shell")


## Whatever is between the camera and the person ashore leaves, and comes back.
func aside() -> void:
	var c := CrabModel.new()
	main.add_child(c)
	c.build(main.look)
	c.jump_to(Vector3.ZERO, 0.0)
	c.step(DT, Vector3.ZERO, 0.0)
	var eye := c.transform_here() * Vector3(4.0, 3.0, 6.0) * CrabModel.SIZE
	var person := Vector3(6.0, 1.0, 20.0)
	for i in 60:
		c.keep_clear(eye, eye.direction_to(person), person, true)
		c.step(DT, Vector3.ZERO, 0.0)
	var hidden := 0
	for part: Array in c.limbs():
		var inv: Transform3D = part[0].affine_inverse()
		hidden += int((part[1] as AABB).intersects_segment(inv * eye, inv * person) != null)
	check(hidden == 0, "nothing of it hides the person: %d" % hidden)
	for i in 90:
		c.keep_clear(eye, Vector3.FORWARD, person, false)
		c.step(DT, Vector3.ZERO, 0.0)
	check(range(10).all(func(i: int) -> bool: return c._aside[i] == 0.0), "and everything comes back")
	c.free()


## A raised claw goes through neither a feeler, nor an eye, nor whoever sits in front.
func apart() -> void:
	var c := CrabModel.new()
	main.add_child(c)
	c.build(main.look)
	c.peek = 1.0
	for what: String in ["wipe", "stretch", "bump", "tap_claw"]:
		for side in 2:
			c.jump_to(Vector3.ZERO, 0.0)
			c.set("tap_side" if what == "tap_claw" else what + "_side", side)
			c.bump_at = main.moods.bump_place(side, Transform3D.IDENTITY)
			var feeler := INF
			var eye := INF
			var seat := INF
			for i in 24:
				c.set(what, minf(i / 20.0, 1.0))
				c.step(0.1, Vector3.ZERO, 0.0)
				var limbs := c._limbs.points()
				var face := c._face.points()
				var arm := c._limbs.triangles(range(CrabModel.ARM + side * 4, CrabModel.ARM + 4 + side * 4))
				var line := c._face.triangles(range(CrabModel.FEELER + side * 6, CrabModel.FEELER + 6 + side * 6))
				for a in range(0, arm.size(), 9):
					var at := limbs[arm[a]] * CrabModel.SIZE
					for e in 2:
						eye = minf(eye, at.distance_to(c.eye(e)) - CrabParts.LID * CrabModel.SIZE)
					seat = minf(seat, at.distance_to(Travel.SEAT + Vector3(0, 0.6, 0)))
					for b in range(0, line.size(), 60):
						feeler = minf(feeler, at.distance_to(c._body.transform * face[line[b]] * CrabModel.SIZE))
			check(feeler > 0.3 and eye > -0.05 and seat > 2.0, "%s %d touches nothing: feeler %.2f, eye %.2f, seat %.2f" % [what, side, feeler, eye, seat])
			c.set(what, 0.0)
	c.free()


## Its legs come out of the opening of its shell, round the lip, and never through the side of it.
func legs() -> void:
	var c := CrabModel.new()
	main.add_child(c)
	c.build(main.look)
	c.jump_to(Vector3.ZERO, 0.0)
	var shell := Sculpt.mesh("crab_shell").generate_triangle_mesh()
	var through := {}
	var at := Vector3.ZERO
	for i in 200:
		var turn := 0.0 if i < 80 else (i - 80) * 0.01
		if i > 20:
			at += Vector3(sin(turn), 0, cos(turn)) * 0.09
		c.step(0.05, at, turn)
		var into: Transform3D = (c.transform_here() * c._body.transform).affine_inverse() * c.transform_here()
		for leg in 6:
			var b: PackedVector3Array = c._bends[leg]
			for k in 2:
				for off: Vector3 in [Vector3.ZERO, Vector3(0, 0, -0.4), Vector3(0, -0.4, 0), Vector3(0, 0.4, 0)]:
					if not shell.intersect_segment(into * b[k] + off, into * b[k + 1] + off).is_empty():
						through["leg %d, bone %d" % [leg, k]] = through.get("leg %d, bone %d" % [leg, k], 0) + 1
	check(through.is_empty(), "no leg goes through the shell: %s" % through)
	c.free()


## Never two at once, long quiet between, and the ground under the home keeps still.
func habits() -> void:
	var moods: CrabMoods = main.moods
	var crab: CrabModel = main.crab
	var seen := {}
	var most := 0
	var idle := 0.0
	var low := INF
	var high := -INF
	var was := crab.back.global_position.y
	var quick := 0.0
	main.travel.touched()
	for i in int(900.0 / DT):
		main.travel.untouched = 0.0
		main.crab.drowsy = false
		moods.step(DT)
		var pose: Array = main.crab_pose()
		crab.step(DT, pose[0], pose[1])
		var now := [crab.wipe, crab.stretch, crab.yawn, crab.bump].filter(func(x: float) -> bool: return x > 0.02).size()
		most = maxi(most, now)
		idle += DT * float(moods.habit == "")
		if moods.habit != "":
			seen[moods.habit] = seen.get(moods.habit, 0) + 1
		var y := crab.back.global_position.y
		low = minf(low, y)
		high = maxf(high, y)
		quick = maxf(quick, absf(y - was) / DT)
		was = y
	check(most == 1, "one habit at a time: %d" % most)
	check(seen.size() >= 4, "it has several: %s" % [seen.keys()])
	check(idle > 600.0, "and mostly it is just there: %.0f of 900 seconds" % idle)
	check(high - low < 0.5 and quick < 0.5, "the garden hardly moves: %.2f m, %.2f a second" % [high - low, quick])


func sleeps() -> void:
	main.light_override = "night"
	main.walker.enter(Vector2i(3, 0), main.home.tile_middle, main.open_at_home)
	await until(func() -> bool:
		main.travel.untouched = 20.0
		return main.crab.asleep >= 1.0 or main.crab_is_moving() or sim.is_standing(main.clock.now()), "it falls asleep at night", 60.0)
	if main.crab.asleep >= 1.0:
		main.moods._was_near = false
		main.person.global_position = main.crab.face() + Vector3(0, 2.0, 0)
		main.moods._sleep(DT, "night")
		check(main.crab.peeping >= 0, "one eye opens for whoever comes near")
	main.light_override = "day"
	main.moods.habit = ""
	await wait(3.0)
	check(main.crab.asleep == 0.0, "and it is awake by day")


## In the garden a thumb lands on its shell, a leg or a claw all the time. It feels that, and says nothing.
func brushed() -> void:
	main.moods._petted = 0.0
	main.crab.happy = 0.0
	var heard: Dictionary = main.sound.small._last
	heard.erase("crab")
	var before: int = sim.state.crab.scratches
	var tried := {}
	await until(func() -> bool:
		if main.hud.is_open():
			main.hud.close()
		return not main.hud.is_open(), "nothing is open", 10.0)
	await wait(0.5)
	main.hud.hush()
	for turn: float in [0.0, 1.6, 3.1, 4.7]:
		main.view.turn = turn
		await wait(0.6)
		for y in range(140, 700, 24):
			for x in range(24, 380, 24):
				var at := Vector2(x, y)
				var hit: Dictionary = main.moods._under(at)
				var from: Vector3 = main.view.project_ray_origin(at)
				if hit.is_empty() or hit.what in ["eye", "face"] or tried.has(hit.what) or main.travel.eye_gap(at) < 60.0 or main.ashore.crab_along(from, main.view.project_ray_normal(at)) == INF:
					continue
				tried[hit.what] = true
				main.travel.touch_shell(from, main.moods.touch(at))
				var was: float = main.view.turn
				finger(at, true)
				for i in 40:
					await process_frame
					slide(at + Vector2(i * 0.8, 0), Vector2(0.8, 0))
				check(main.moods.stroking == "", "a finger on its %s turns the view" % hit.what)
				check(absf(main.view.turn - was) > 0.01, "and it does turn")
				finger(at + Vector2(32, 0), false)
				await wait(0.3)
	check(tried.has("shell"), "its shell can be touched: %s" % [tried.keys()])
	check(sim.state.crab.scratches == before and not heard.has("crab"), "and it makes no sound about it")
	main.view.turn = 0.0
	await wait(0.6)


## A slow finger strokes, and a quick one turns the view.
func stroked() -> void:
	main.moods._petted = 0.0
	main.travel.go()
	await until(func() -> bool: return main.travel.seated, "sitting down in front", 30.0)
	await wait(5.0)
	var at := on_screen(main.crab.eye(0))
	var turn: float = main.view.turn
	var before: int = sim.state.crab.scratches
	finger(at, true)
	for i in 100:
		await process_frame
		slide(at + Vector2(i * 0.6, 0), Vector2(0.6, 0))
	check(main.moods.stroking != "", "a slow finger on its eye is a stroke")
	check(absf(main.view.turn - turn) < 0.3, "and does not turn the view: %.2f" % (main.view.turn - turn))
	check(main.crab.near > 0.3 and main.crab.feeling == "blissful", "it leans in: %.2f %s" % [main.crab.near, main.crab.feeling])
	finger(at + Vector2(60, 0), false)
	await wait(0.2)
	check(main.moods.stroking == "" and sim.state.crab.scratches == before + 1, "one stroke is one scratch")
	await wait(2.0)
	at = on_screen(main.crab.eye(0))
	finger(at, true)
	await process_frame
	finger(at, false)
	await wait(0.2)
	check(main.travel.seated and sim.state.crab.scratches == before + 2, "a touch on its eye is one, too")
	check(main.sound.small._last.has("crab"), "and it answers")
	main.travel.leave()


func makes() -> void:
	main.moods._on_finished("build", "bench")
	main.moods._attend()
	check(main.crab.happy > 2.0, "it is pleased with what you make")


func finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	root.push_input(e)


func slide(at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	e.relative = by
	root.push_input(e)
