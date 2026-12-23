extends "res://tests/pastime_kit.gd"
## Lying back: joining stars at night, blowing clouds by day. With a folder the parts are night, day, dusk, dawn, garden,
## shapes, film and blow.

const KETTLE := [Vector2(120, 330), Vector2(200, 270), Vector2(285, 330), Vector2(290, 440), Vector2(200, 490), Vector2(115, 440)]

var it: Pastime


func play() -> void:
	it = pastime("stars")
	if pictures == "":
		await begun_by_a_touch()
		await joining()
		await looking_away()
		await kept_for_good()
		await old_home()
		await halfway()
		await clouds()
		await most_threads()
		await less_movement()
		return
	await shots()


# --- The test ---------------------------------------------------------------------------------------------------------------


func sit_down() -> void:
	main.uses.sit(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench")[0])
	await until(func() -> bool: return main.walker.is_seated() and not main.walker.is_walking(), "sitting down on the log")
	await wait(0.6)


## A point on the screen where there is only sky, or INF.
func sky_point() -> Vector2:
	for y in range(130, 420, 20):
		for x in range(60, 340, 30):
			var at := Vector2(x, y)
			if it._is_sky(main.view.project_ray_origin(at), main.view.project_ray_normal(at)) and main.hands.thing_at(at).is_empty() and main.travel.eye_gap(at) > 70.0:
				return at
	return Vector2.INF


func begun_by_a_touch() -> void:
	light("night")
	await sit_down()
	var found := Vector2.INF
	for i in 12:  # Look along the horizon and round until there is open sky.
		await drag(Vector2(195, 420), Vector2(215, 300) if i == 0 else Vector2(255, 420))
		await wait(0.6)
		found = sky_point()
		if found != Vector2.INF:
			break
	check(found != Vector2.INF, "sky can be seen from the seat")
	if found == Vector2.INF:
		return
	await tap_at(found)
	check(it.on and main.mode == main.Mode.PASTIME, "a touch on the sky lies back")
	await wait(3.0)
	it.leave()
	await wait(1.0)
	check(main.walker.is_seated(), "still sitting there afterwards")
	# And from a rest, when the picture shows the sky.
	main.travel.untouched = 9.0
	await until(func() -> bool: return main.quiet.still_for() > 21.0, "resting", 60.0)
	found = sky_point()
	if found != Vector2.INF:
		await tap_at(found)
		check(it.on and not main.quiet.resting(), "a touch on the sky while resting lies back")
	main.pastimes.leave()
	main.walker.get_up()
	await wait(0.8)
	check(not it.tap_home(Vector2(100, 200), main.view.global_position, Vector3(0.3, 0.8, 0.1).normalized()), "someone standing about only looks at the sky")
	it.start()
	await wait(0.8)
	check(main.walker.is_seated(), "begun standing, they sit down where they are")
	await wait(2.0)


## The stars nearest to some points on the screen, each only once.
func stars_at(points: Array) -> Array:
	var out := []
	for p: Vector2 in points:
		var best := -1
		var near := INF
		for i in it.dirs.size():
			var gap: float = it._screen(i).distance_to(p)
			if i not in out and gap < near and not it._is_by_moon(it.dirs[i]):
				near = gap
				best = i
		out.append(best)
	return out


func through(stars: Array) -> Array:
	return stars.map(func(i: int) -> Vector2: return it._screen(i))


func joining() -> void:
	it.lines.clear()
	var ring := stars_at(KETTLE)
	var way := through(ring)
	way.append(way[0])
	await stroke(way, 3.0)
	await wait(0.4)
	check(it.lines.size() >= 6, "a slow stroke joins the stars it passes: %s" % [it.lines])
	for i in ring.size():
		check(it._joined[ring[i]] == 1.0, "star %d is part of it" % ring[i])
	check(it.kept().lines.size() == it.lines.size(), "and it is kept")
	var before: int = it.lines.size()
	await stroke([way[0], way[1]], 0.6)
	check(it.lines.size() == before, "going over a thread again does not double it: %s" % [it.lines])
	await until(func() -> bool: return main.hud.toast_text() != "" and main.hud._who.text == "Nipper", "Nipper sees something in it", 12.0)
	# A touch on the middle of a thread takes only that one away.
	var pair: Array = it.lines[0]
	for each: Array in it.lines:
		if it._screen(each[0]).distance_to(it._screen(each[1])) > it._screen(pair[0]).distance_to(it._screen(pair[1])):
			pair = each
	await tap_at((it._screen(pair[0]) + it._screen(pair[1])) * 0.5)
	await wait(1.4)
	check(it.lines.size() == before - 1 and pair not in it.lines, "a touch on a thread wipes it away: %s from %s" % [pair, it.lines])
	# Let go in empty sky: nothing is left and nothing is lost.
	before = it.lines.size()
	var lone: Vector2 = it._screen(stars_at([Vector2(200, 380)])[0])
	await stroke([lone, lone + Vector2(10, 6)], 0.3)
	await wait(0.8)
	check(it.lines.size() == before and it._loose_end.is_empty() and it._from == -1, "a loose end slips back")
	var turned: float = main.view.turn
	var free := empty_sky()
	if free != Vector2.INF:
		await stroke([free, free + Vector2(70, 0)], 0.4)
		check(absf(main.view.turn - turned) > 0.1 and it.lines.size() == before, "empty sky follows the thumb round")


func empty_sky() -> Vector2:
	for y in range(150, 700, 10):
		for x in range(40, 280, 10):
			var at := Vector2(x, y)
			if it._star_at(at, it.NEAR + 2.0) < 0 and it._thread_at(at).is_empty():
				return at
	return Vector2.INF


func looking_away() -> void:
	var before: String = str(it.lines)
	await wait(60.0)
	check(it.on and str(it.lines) == before and main.hud.toast_text() == "", "a minute away changes nothing and asks for nothing")
	await tap_at(main.pastimes._button.position + main.pastimes._button.size * 0.5)
	check(not it.on and main.mode == main.Mode.HOME, "the button ends it")
	await wait(2.0)
	check(it._stars.visible and it._threads.visible and it._awake == 0.0, "what was joined stays over the home at night")
	light("day")
	await wait(1.0)
	check(not it._stars.visible, "and is gone by day")
	light("night")


func kept_for_good() -> void:
	var before: String = str(it.lines)
	await through_file()
	check(str(it.lines) == before and it.lines[0][0] is int, "the same threads after closing and opening")
	it.start()
	await wait(2.5)
	check(str(it.lines) == before, "and when lying back again")
	it.leave()


func old_home() -> void:
	sim.state.erase("quiet")
	main.pastimes.begin()
	await wait(2.0)
	check(it.lines.is_empty() and not it._stars.visible, "a home from before opens with a plain sky")
	sim.state.quiet = {"stars": {"lines": [[1, 1], [3.0, 5.0], [-4, 2], [2, 99999], "x", [1]]}}
	main.pastimes.begin()
	check(it.lines == [[3, 5]], "nonsense in a file is passed over: %s" % [it.lines])
	it.start()
	await wait(2.0)


func halfway() -> void:
	var way := through(stars_at(KETTLE.slice(0, 3)))
	await stroke(way, 1.0, false)
	it.leave()  # With the thumb still down.
	await wait(0.3)
	touch(way[-1], false)
	await wait(0.5)
	check(it._from == -1 and not it._down and main.mode == main.Mode.HOME, "it can end in the middle of a stroke")
	it.ended()
	it.start()
	it.leave()
	await wait(1.0)


func clouds() -> void:
	light("day")
	check(it.idea().is_empty(), "no idea about stars by day")
	it.start()
	await wait(3.0)
	check(it._balls.visible and not it._stars.visible, "clouds by day, and no stars")
	var c: Dictionary = nearest_cloud()
	await blow(c)
	check(c.apart >= 0.0, "a hard breath blows a cloud apart (%.2f)" % c.blown)
	await wait(1.5)
	check(gap_of(c) > 0.4, "it is in bits")
	var into: String = c.shape
	await wait(20.0)
	check(c.apart < 0.0, "within half a minute it has gathered again")
	check(gap_of(c) < 0.10, "into a %s (%.3f off)" % [into, gap_of(c)])
	await wait(60.0)
	check(gap_of(c) < 0.10, "and stays one")
	await blow(nearest_cloud())
	light("night")
	await wait(3.0)
	check(it._stars.visible and not it._balls.visible, "night can fall over it")
	light("dusk")
	await wait(3.0)
	check(it._balls.visible, "and the clouds come back")
	it.leave()
	await wait(2.5)
	check(not it._balls.visible, "the clouds are only there while somebody looks up")
	light("night")
	check(not it.idea().is_empty(), "he has an idea about stars at night")


func nearest_cloud() -> Dictionary:
	var best: Dictionary = it._clouds[0]
	for c: Dictionary in it._clouds:
		if it._on_screen(it._cloud_dir(c)).distance_to(Vector2(195, 400)) < it._on_screen(it._cloud_dir(best)).distance_to(Vector2(195, 400)):
			best = c
	return best


func blow(c: Dictionary) -> void:
	for i in 2:
		var at: Vector2 = it._on_screen(it._cloud_dir(c))
		await stroke([at - Vector2(90, 10), at + Vector2(110, 10)], 0.3)


func gap_of(c: Dictionary) -> float:
	var off := 0.0
	for i in c.at.size():
		off = maxf(off, (c.at[i] as Vector4).distance_to(c.to[i]))
	return off


func most_threads() -> void:
	it.lines.clear()
	for i in 305:
		it._join(i % 200, (i * 7 + 3) % 200)
	check(it.lines.size() <= it.MOST and it.kept().lines.size() <= it.MOST, "never more than %d threads" % it.MOST)
	it.start()
	await wait(1.0)
	check(it._threads.multimesh.visible_instance_count == it.lines.size(), "all of them are drawn")
	it.leave()


func less_movement() -> void:
	sim.state.options.still = true
	main.apply_wishes()
	light("day")
	it.start()
	await wait(2.0)
	var c := nearest_cloud()
	await blow(c)
	check(c.apart >= 0.0, "with less movement a cloud still changes")
	await wait(20.0)
	check(gap_of(c) < 0.10, "by going and coming back (%.3f)" % gap_of(c))
	it.leave()
	sim.state.options.still = false
	main.apply_wishes()


# --- Pictures ---------------------------------------------------------------------------------------------------------------


## Shows where the thumb is, for the films.
class Tip extends Control:
	var test: SceneTree
	var a := 0.0
	func _process(dt: float) -> void:
		position = test.pastime("stars")._thumb
		a = move_toward(a, float(test.pastime("stars")._down), dt * 5.0)
		queue_redraw()
	func _draw() -> void:
		draw_circle(Vector2(0, 0), 21.0, Color(1, 0.95, 0.88, 0.34 * a), true, -1.0, true)
		draw_arc(Vector2(0, 0), 21.0, 0, TAU, 40, Color(1, 0.97, 0.9, 0.8 * a), 2.0, true)


func shots() -> void:
	if only.has("film") or only.has("blow"):
		var tip := Tip.new()
		tip.test = self
		main.hud.add_over(tip)
	if wants("garden") or wants("night"):
		light("night")
		await sit_down()
		it.start()
		await wait(4.5)
		main.hud.hush()
		var way := through(stars_at(KETTLE))
		way.append(way[0])
		await stroke(way, 3.0)
		var spout := through(stars_at([Vector2(285, 330), Vector2(350, 290), Vector2(360, 220)]))
		await stroke(spout, 1.2)
		await wait(0.3)
		await picture("night")
		await wait(5.0)
		await picture("night_named")
		it.leave()
		await wait(3.0)
		if wants("garden"):
			await picture("garden_after")
			main.view.frame({"at": it._head, "yaw": it._best_yaw(), "pitch": 0.06, "distance": 7.0, "fov": 58.0, "lift": 3.6}, [0.5, 1.6, -0.3, 1.2, 0.0])
			await wait(4.0)
			main.hud.hush()
			await wait(1.0)
			await picture("garden")
			main.set_mode(main.Mode.LOOKING)
			await wait(4.0)
			await picture("garden_crab")
			main.set_mode(main.Mode.HOME)
	for when: String in ["day", "dusk", "dawn"]:
		if wants(when):
			light(when)
			it.start()
			it.kept().day = true
			await wait(4.5)
			await picture(when)
			it.leave()
			await wait(2.0)
	if wants("lying"):
		light("night")
		sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "lantern")
		sim.state.home.plants = []
		var bed := put("hammock", Vector2i(3, 3))
		main.uses.sit(bed)
		await until(func() -> bool: return main.person.action == "lie", "lying down")
		light("night")
		await wait(2.0)
		it.start()
		await wait(4.5)
		main.hud.hush()
		await wait(1.0)
		await picture("lying")
		it.leave()
		main.walker.get_up()
		await wait(1.0)
	if wants("shapes"):
		light("day")
		it.start()
		await wait(9.0)
		main.hud.hush()
		var names: Array = StarModels.SHAPES.keys()
		for part in 2:
			for i in 6:
				var c: Dictionary = it._clouds[i]
				c.size = 0.13
				c.to = StarModels.balls(StarModels.SHAPES[names[(part * 4 + i) % 8]])
				c.at = c.to.duplicate()
				var ray: Vector3 = main.view.project_ray_normal(Vector2(105 + 185 * (i % 2), 170 + 170 * (i / 2)))
				c.round = atan2(ray.x, ray.z)
				c.high = asin(ray.y)
				c.home = c.high
			await wait(0.1)
			await picture("shapes_%d" % part)
		it.leave()
		await wait(2.0)
	if wants("film"):
		light("night")
		await sit_down()
		it.kept().night = true
		it.start()
		await wait(3.5)
		film("film")
		await wait(0.5)
		await stroke(through([155, 171, 201, 211, 194, 175, 148, 120, 136, 125, 155, 144]), 5.4)
		await wait(0.5)
		await stroke(through([194, 205, 186, 175]), 1.6)
		await wait(4.6)
		cut()
		it.leave()
		await wait(2.0)
	if wants("blow"):
		light("day")
		it.kept().day = true
		it.start()
		await wait(3.5)
		film("blow")
		await wait(0.4)
		await blow(nearest_cloud())
		await wait(12.5)
		cut()
