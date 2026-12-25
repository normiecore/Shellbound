extends "res://tests/pastime_kit.gd"
## Drawing in wet sand, by hand.

var sand: Pastime


func play() -> void:
	sand = pastime("sand")
	var code: String = main.look.paint.shader.code
	for line: String in SandModels.HOOKS:
		check(code.count(line) == 1, "paint.gdshader still has the line %s" % line.strip_edges())
	check(sand.idea().is_empty(), "he does not speak of sand in the garden")
	light("day")
	if pictures == "":
		await by_hand()
		await other_beaches()
	else:
		await show()


# --- Without a screen --------------------------------------------------------------------------------------------------


func by_hand() -> void:
	await stand_on("long_sand")
	check(not sand.idea().is_empty(), "he knows of the sand down here")
	await begin_it()
	await wait(5.0)
	check(sand._things.all(func(n: Node3D) -> bool: return Rect2(10, 300, 370, 480).has_point(on_screen(n.global_position))), "everything beside it is in the picture")
	for corner: Vector2 in [Vector2(0.03, 0.03), Vector2(0.97, 0.03), Vector2(0.03, 0.97), Vector2(0.97, 0.97)]:
		check(Rect2(0, 60, 390, 660).has_point(at(corner.x, corner.y)), "all of the sand is in the picture")
	var him: Vector2 = on_screen(main.nipper.body.global_position)
	check(not Rect2(0, 100, 390, 610).has_point(him), "Nipper is not standing on any of it: %s" % him)
	await draw_face()
	await settled()
	var lines: Array = sand.kept().lines
	check(lines.size() == 4, "a face is four lines: %d" % lines.size())
	check(sand.relief.height(spot(0.5, 0.55 + 0.30 * SandModels.SIZE.x / SandModels.SIZE.y)) < -0.8, "there is a groove where the finger went")
	check(absf(sand.relief.height(spot(0.5, 0.52))) < 0.4, "and none where it did not")
	# Somebody looks away for a minute, with the finger up, and again with it left on the sand.
	var before: PackedFloat32Array = sand.relief._now.duplicate()
	await quickly_wait(60.0)
	check(sand.on and sand.kept().lines.size() == 4 and sand.relief._now == before, "a minute away changes nothing")
	await stroke([at(0.2, 0.15), at(0.8, 0.12)], 0.6, false)
	await quickly_wait(60.0)
	touch(at(0.8, 0.12), false)
	await settled()
	check(sand.kept().lines.size() == 5, "a finger left on the sand is still only one line")
	# A shell is dragged on, and leaves its print when it is moved again.
	var shell: Node3D = sand._things[0]
	await stroke([on_screen(shell.global_position), at(0.5, 0.40)], 0.7)
	await wait(0.6)
	check(on_screen(shell.global_position).distance_to(at(0.5, 0.40)) < 14.0, "the shell lies where it was put")
	check(sand.kept().lines.size() == 5, "nothing is printed by carrying it on")
	await stroke([on_screen(shell.global_position), at(0.75, 0.80)], 0.7)
	await wait(0.6)
	check(sand.kept().lines.size() == 6 and sand.relief.height(spot(0.5, 0.41)) < -0.5, "it has left its print")
	# Leaving with the button, and coming back.
	before = sand.relief._now.duplicate()
	await tap_at(main.pastimes._button.position + Vector2.ONE * 27)
	check(not sand.on and main.mode == main.Mode.SHORE, "the button ends it")
	await wait(1.0)
	check(not main.walker.is_seated(), "and they get up")
	await begin_it()
	check(sand.relief._now == before, "it is as it was")
	# The game is closed and opened again.
	var shell_at := shell.position
	sand._pressed_in = 0  # A game just opened has nothing in the picture.
	sand._place = ""
	await through_file()
	await until(func() -> bool: return sand._todo.is_empty() and main.shore != null, "it is drawn again")
	var off := 0.0
	for i in before.size():
		off += absf(before[i] - sand.relief._now[i])
	check(off / before.size() < 0.04, "after opening the game it looks the same (%.4f)" % (off / before.size()))
	check(shell.position.distance_to(shell_at) < 0.02, "and the shell is where it was")
	# Called away in the middle of a line.
	await begin_it()
	await wait(3.0)
	await stroke([at(0.2, 0.3), at(0.5, 0.35)], 0.4, false)
	main.pastimes.leave()
	touch(at(0.5, 0.35), false)
	await wait(0.5)
	check(sand._line.is_empty() and sand.kept().lines.size() == 7, "a line cut short is kept")
	# A great deal of drawing still fits, and old lines go before new ones.
	await begin_it()
	await wait(3.0)
	var long := PackedVector3Array()
	for i in 240:
		long.append(Vector3(144 + cos(i * 0.31) * (20 + i * 0.4), 170 + sin(i * 0.31) * (20 + i * 0.5), 5.0))
	var from := Time.get_ticks_usec()
	for i in 12:
		sand._press_in(SandRelief.line_of(long))
	print("One long line takes %.1f ms" % ((Time.get_ticks_usec() - from) / 12000.0))
	for i in 40:
		sand._keep_line(SandRelief.line_of(long))
	var size := JSON.stringify(sand.kept().lines).length()
	check(size <= 12200, "no more is kept than fits: %d" % size)
	# The sea.
	await tap_at(at(0.5, 1.07))
	await wait(4.0)
	check(sand.kept().lines.is_empty() and sand.relief.empty, "a wave smooths it")
	check(sand.kept().things.size() == 1 and sand.on, "and leaves the shell, and whoever is drawing")
	check(sand._left.visible, "and something for the drawing")
	sand._place = ""
	await through_file()
	await until(func() -> bool: return sand._left.visible, "which is still there when the game is opened again")
	await begin_it()
	await wait(3.0)
	var had_shells := int(sim.state.bag.materials.get("shells", 0))
	await tap_at(at(sand.LEFT[1].x, sand.LEFT[1].y))
	await wait(0.5)
	check(int(sim.state.bag.materials.get("shells", 0)) == had_shells + Links.SHELLS and not sand._left.visible and sand.kept().lines.is_empty(), "a touch puts them in the satchel, and draws nothing")
	await draw_face()
	await settled()
	await tap_at(at(0.5, 1.07))
	await wait(4.0)
	check(sand.kept().lines.is_empty() and not sand._left.visible, "the next are not at once")
	# Somebody small.
	await draw_face()
	await settled()
	for which in 3:
		var had: int = sand.kept().lines.size()
		sand.add_from_somebody(which)
		check(sand.kept().lines.size() > had, "somebody small can add something (%d)" % which)
	sand._place = ""
	await through_file()
	await until(func() -> bool: return sand._todo.is_empty(), "with what they added")
	check(sand._ring.visible, "the ring of shells is still there")
	main.pastimes.leave()
	sand.kept().at = float(sand.kept().at) - 4000.0
	var lines_now: int = sand.kept().lines.size()
	for i in 30:
		sand.kept().at = float(sand.kept().at) - 4000.0
		main.pastimes.begin()
		await process_frame
		await process_frame
	check(sand.kept().lines.size() > lines_now, "and now and then does")
	check(sand.kept().lines.filter(func(l: Array) -> bool: return l[0] == sand.RING).size() == 1, "one ring of shells is enough, as only one can be shown")
	# The crab moves on, and comes back another day.
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	sim.state.crab.arrived_utc = float(sim.state.crab.arrived_utc) + 90000.0
	main.pastimes.begin()
	check(sand.kept().lines.is_empty() and sand.relief.empty, "when the crab has been away the sand is smooth")
	# A home from before there was any of this.
	sim.state.erase("quiet")
	main.pastimes.begin()
	await wait(1.5)
	check(sand._place == "long_sand" and sand.kept().lines.is_empty(), "an old home opens")
	sim.state.crab.place = "grass_shoulder"
	main.pastimes.begin()
	sand.ended()
	check(sand.idea().is_empty() and sand._place == "", "there is none where there is no sand")


func other_beaches() -> void:
	var stand := {"long_sand": [Passers.SPOT.long_sand[0]], "washing_cove": Passers.HOME.values().map(func(h: Array) -> Vector2i: return h[0]) + [preload("res://world/neighbours/norris.gd").BESIDE_WREN]}
	for place: String in stand:
		for t: Vector2i in stand[place]:
			check([t.x, t.y] not in sand.PLACES[place].keep_off, "nobody stands on the sand for drawing: %s at %s" % [place, t])
			check(Shore.tile_height(place, t) > 0.0 and not main.ashore.shores[place].is_blocked(main.ashore.shores[place].at(t)), "and %s is ground to stand on" % t)
	main.view.still = true
	for place: String in ["washing_cove"]:
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await stand_on(place)
		await begin_it()
		await wait(2.5)
		await stroke([at(0.2, 0.3), at(0.8, 0.7)], 0.5)
		await settled()
		check(sand.kept().lines.size() == 1, "it can be drawn in at %s" % place)
		await tap_at(at(0.5, 1.07))
		await wait(4.0)
		check(sand.kept().lines.is_empty(), "and smoothed, with less movement too")
	main.view.still = false


func settled() -> void:
	await until(func() -> bool: return sand._line.is_empty(), "the line is finished")


func quickly_wait(seconds: float) -> void:
	var speed := Engine.time_scale
	Engine.time_scale = 12.0
	await wait(seconds)
	Engine.time_scale = speed


func spot(x: float, y: float) -> Vector2:
	return Vector2((1.0 - x) * SandRelief.W, y * SandRelief.H)


# --- Pictures ----------------------------------------------------------------------------------------------------------


func show() -> void:
	for place: String in ["long_sand", "washing_cove"]:
		if wants(place):
			main.pastimes.leave()
			main.ashore.leave_now()
			main.set_mode(main.Mode.HOME)
			await stand_on(place)
			if place in only or only.is_empty():
				await picture("shore_" + place)
			await begin_it()
			await quickly(func() -> bool: return sand._for > 9.0 and main.hud.toast_text() == "", "the view comes to rest")
			await draw_face()
			await wait(0.3)
			await picture(place)
			if wants("left"):
				await tap_at(at(0.5, 1.07))
				await quickly(func() -> bool: return sand._wave < 0.0 and sand._left.visible and sand._left.get_node("star").scale.x > 0.5, "the sea leaves shells")
				await picture("left_" + place)
				await tap_at(at(sand.LEFT[1].x, sand.LEFT[1].y))
				await wait(0.4)
				await picture("taken_" + place)
			if wants("hours"):
				for hour: String in ["dusk", "night"]:
					light(hour)
					await wait(0.3)
					await picture(hour)
				light("day")
	if wants("others"):
		for i in 3:
			sand.add_from_somebody(i)
		await stroke([on_screen(sand._things[0].global_position), at(0.80, 0.80)], 0.5)
		await wait(0.4)
		await stroke([on_screen(sand._things[0].global_position), at(0.80, 0.14)], 0.5)
		await stroke([on_screen(sand._things[4].global_position), at(0.20, 0.12)], 0.5)
		await wait(0.5)
		await picture("others")
	if wants("film"):
		await the_film()


## Somebody's thumb, for the film.
class Thumb extends Node2D:
	func _draw() -> void:
		var skin := Color("d99a78")
		draw_set_transform(Vector2.ZERO, -0.62)
		for pass_: Array in [[27.0, skin.darkened(0.45)], [25.0, skin]]:
			draw_circle(Vector2(0, 16), pass_[0], pass_[1], true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(-pass_[0], 16), Vector2(pass_[0], 16), Vector2(pass_[0] + 9, 130), Vector2(pass_[0] + 30, 1100), Vector2(-pass_[0] - 28, 1100), Vector2(-pass_[0] - 6, 130)]), pass_[1])
		draw_circle(Vector2(0, 11), 16.0, Color("f2c9b0"), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, 11), Vector2(16, 11), Vector2(15, 34), Vector2(-15, 34)]), Color("f2c9b0"))
		draw_arc(Vector2(0, 62), 20.0, PI * 1.2, PI * 1.8, 12, skin.darkened(0.22), 1.6, true)


var _thumb: Thumb
var _thumb_at := Vector2(420, 900)


## The thumb goes to a point, and then along the line.
func thumb(points: Array, seconds: float, first := 0.28) -> void:
	var from := _thumb_at
	var t := 0.0
	while t < first:
		t += root.get_process_delta_time()
		_thumb_at = from.lerp(points[0], smoothstep(0.0, 1.0, t / first)) + Vector2(10, 14) * sin(clampf(t / first, 0.0, 1.0) * PI)
		await process_frame
	if points.size() == 1:
		await tap_at(points[0])
	else:
		await stroke(points, seconds)
	_thumb_at = points[-1]


func the_film() -> void:
	main.pastimes.leave()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	light("day")
	await stand_on("long_sand")
	await bring(func() -> Vector2: return at(0.8, 0.9))
	await quickly(func() -> bool: return main.hud.toast_text() == "", "the words go")
	main.hud._fps.visible = false
	_thumb = Thumb.new()
	_thumb.z_index = 100
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	layer.add_child(_thumb)
	process_frame.connect(func() -> void:
		var down: Vector2 = main.hands.finger if main.pastimes._finger != Pastimes.NONE else _thumb_at
		_thumb.position = down + Vector2(0, 0 if main.pastimes._finger != Pastimes.NONE else 6))
	main.walker.enter(Vector2i(4, 10), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(0.8)
	film("film")
	await thumb([at(0.35, 0.75)], 0.0, 0.5)
	await until(func() -> bool: return sand.on, "it begins")
	await wait(1.9)
	# A hermit crab: its shell in one curl, then its face and its legs.
	var curl := []
	for i in 46:
		var k := i / 45.0
		curl.append(at(0.60 + cos(-0.5 + k * 11.5) * 0.21 * (1.0 - k * 0.88), 0.62 + sin(-0.5 + k * 11.5) * 0.21 * 0.833 * (1.0 - k * 0.88)))
	await thumb(curl, 1.9)
	await thumb([at(0.42, 0.66), at(0.33, 0.655), at(0.25, 0.60), at(0.245, 0.53), at(0.31, 0.475), at(0.43, 0.47)], 0.6)
	await thumb([at(0.27, 0.62), at(0.225, 0.70)], 0.18, 0.2)
	await thumb([at(0.33, 0.65), at(0.325, 0.74)], 0.18, 0.2)
	await thumb([at(0.35, 0.475), at(0.30, 0.39)], 0.18, 0.2)
	await thumb([at(0.46, 0.46), at(0.44, 0.37)], 0.18, 0.2)
	await thumb([at(0.29, 0.565), at(0.315, 0.535), at(0.35, 0.53)], 0.2, 0.2)
	await thumb([on_screen(sand._things[0].global_position), at(0.55, 0.12), at(0.76, 0.27)], 0.7, 0.3)
	await wait(0.4)
	await picture("crab")
	await thumb([at(0.45, 1.06)], 0.0, 0.4)
	_thumb_at = at(0.62, 0.92)
	for i in 100:
		_thumb_at = _thumb_at.lerp(Vector2(400, 640), 0.05)
		await process_frame
	cut()
	await picture("after")


## A point on the drawing as it is on the screen: 0 to 1 from left to right, and from the feet up to the sea.
func at(x: float, y: float) -> Vector2:
	var p := Vector2((1.0 - x) * SandModels.SIZE.x, y * SandModels.SIZE.y)
	return on_screen(sand._sheets[sand._place].global_transform * sand._on_sand(p, 0.0))


func begin_it() -> void:
	await bring(func() -> Vector2: return at(0.8, 0.9))
	await tap_at(at(0.8, 0.9))
	await until(func() -> bool: return sand.on, "touching the wet sand begins it")


func round_(x: float, y: float, r: float, from := 0.0, to := TAU, n := 28) -> Array:
	var out := []
	for i in n + 1:
		var a := lerpf(from, to, float(i) / n)
		out.append(at(x + cos(a) * r, y + sin(a) * r * SandModels.SIZE.x / SandModels.SIZE.y))
	return out


func draw_face() -> void:
	await stroke(round_(0.5, 0.55, 0.30, 1.6, 1.6 + TAU), 1.8)
	await stroke([at(0.40, 0.62), at(0.40, 0.60)], 0.15)
	await stroke([at(0.60, 0.62), at(0.60, 0.60)], 0.15)
	await stroke(round_(0.5, 0.55, 0.17, PI + 0.4, TAU - 0.4, 14), 0.7)
