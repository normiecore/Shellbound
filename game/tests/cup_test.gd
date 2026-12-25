extends "res://tests/pastime_kit.gd"
## The cup of sea, played with a thumb: down, up, looked into, tipped back, left alone, and saved.

var cup: Pastime


func play() -> void:
	cup = pastime("cup")
	if pictures == "":
		await rules()
	if wants("tour") and pictures != "":
		await tour()
	if wants("bite") and pictures != "":
		await a_bite()
	if wants("film") and pictures != "":
		await by_thumb()
	if wants("lives") and pictures != "":
		await lives()
	if wants("scenes") and pictures != "":
		await scenes(OS.get_environment("WHICH").split(",") if OS.has_environment("WHICH") else PackedStringArray(CupScenes.ALL.keys()))


# --- What must hold ---------------------------------------------------------------------------------------------------


func rules() -> void:
	choosing()
	await not_yet()
	await by_hand()
	await bites()
	await everyone()
	await left_alone()
	await halfway()
	await in_passing()
	await turning()
	await out_of_the_way()


## Being quick makes the unusual ones likelier and nothing else: each of them can come to anybody.
func choosing() -> void:
	for place: String in ["long_sand", "sea"]:
		for hour: String in ["dawn", "day", "dusk", "night"]:
			var kinds := {}
			var unusual := [0, 0]
			for quick: bool in [false, true]:
				var seen := []
				var plain := 0
				for i in 600:
					var id := CupScenes.choose(place, hour, seen, quick)
					check(CupScenes.ALL[id][1] in ["both", "open" if place == "sea" else "shelter"] and hour in CupScenes.ALL[id][2], "%s belongs there" % id)
					check(seen.is_empty() or seen[-1] != id, "%s came twice running at %s" % [id, hour])
					check(i > 0 or CupScenes.kind(id) == 1, "the first is something special: %s" % id)
					plain = plain + 1 if CupScenes.kind(id) == 0 else 0
					check(plain <= CupScenes.DRY, "never too many everyday ones on end")
					seen.append(id)
					kinds[[id, quick]] = true
					unusual[int(quick)] += int(CupScenes.kind(id) > 0)
			var slowly := kinds.keys().filter(func(k: Array) -> bool: return not k[1])
			check(slowly.size() >= 6, "%s at %s has enough to find: %s" % [place, hour, slowly])
			for of in 3:
				for id: String in CupScenes.about(place, hour, of):
					check(kinds.has([id, false]), "%s comes to those who take their time, too" % id)
			check(unusual[1] > unusual[0] * 1.8, "quick is better: %s" % [unusual])


## Somebody comes to a cup in the water, again and again. A quick touch counts, and so does a late one.
func bites() -> void:
	light("day")
	cup.kept().at = "water"
	cup.kept().scene = ""
	cup.kept().erase("nudged")
	cup.begin()
	cup.start()
	await until(func() -> bool: return cup._bite.stage == Bite.NUDGING, "somebody comes", 20.0)
	await until(func() -> bool: return main.hud.toast_text() == cup.NUDGED, "and Nipper says what that is, once", 10.0)
	await until(func() -> bool: return cup._bite.stage == Bite.PULLING, "and pulls", 20.0)
	var high: float = cup._cup.global_position.y
	await wait(0.4)
	check(cup._cup.global_position.y < high - 0.04, "the cup is drawn down: %.2f to %.2f" % [high, cup._cup.global_position.y])
	check(cup._bite.in_time() and cup.inside == "", "there is time to touch it")
	await until(func() -> bool: return cup._bite.stage == Bite.AWAY, "it is over after a while", 10.0)
	check(cup.low == 1.0 and not cup._bite.in_time(), "and nothing is lost")
	await until(func() -> bool: return cup._bite.stage == Bite.PULLING, "it comes back", 40.0)
	await tap_at(Vector2(200, 400))
	check(cup._quick and cup.goal == 0.0, "a quick touch counts")
	await tap_at(Vector2(210, 400))
	check(cup.goal == 0.0, "and another one does not undo it")
	await until(func() -> bool: return cup.stage == cup.OPEN, "somebody is in it")
	check(not cup._quick, "that was used up")
	cup.tip()
	await until(func() -> bool: return cup.stage == cup.ROD, "it hangs again")
	cup._send(true)
	await until(func() -> bool: return cup.low == 1.0, "it is down again")
	# Whoever sat watching for more than a minute, and then touches it as it pulls, was not away.
	cup._idle = 90.0
	await until(func() -> bool: return cup._bite.stage == Bite.PULLING, "it pulls", 40.0)
	await tap_at(Vector2(200, 400))
	check(cup._quick and cup.goal == 0.0, "waiting patiently counts as being there")
	cup.leave()
	cup.kept().at = "rod"
	cup.kept().scene = ""
	cup.begin()


## Not before the first beach, and an old home without a word about it opens as usual.
func not_yet() -> void:
	sim.state.visit.number = 1
	var been: bool = sim.seen("shore")
	sim.state.steps_seen.erase("shore")
	sim.state.erase("quiet")
	cup.begin()
	check(not cup._root.visible and cup.idea().is_empty(), "there is no cup before the first beach")
	check(not cup.tap_home(on_screen(cup._cup.global_position), Vector3.ZERO, Vector3.DOWN), "and nothing to touch")
	sim.mark_seen("shore")
	await wait(0.5)
	check(cup._root.visible, "it is hung out while they are down there, on the same visit")
	if not been:
		sim.state.steps_seen.erase("shore")
	sim.state.visit.number = 2
	sim.state.erase("quiet")
	cup.begin()
	await wait(0.5)
	check(cup._root.visible and cup.low == 0.0 and cup.inside == "", "on the second it hangs there, empty")
	check(cup.idea().get("say", "") != "", "Nipper can say something about it")
	sim.state.quiet = {"brought": [], "cup": {"seen": ["shrimps", "gone_since"], "at": "stone", "scene": "gone_since"}}
	cup.begin()
	check(cup.stage == cup.ROD and cup.inside == "", "something no longer known is an empty cup")
	sim.state.erase("quiet")
	cup.begin()


## The cane and the string reach across half the picture. A touch on what is seen past them isn't meant for the cup.
func in_passing() -> void:
	light("day")
	for low: float in [0.0, 1.0]:
		cup.kept().at = "water" if low else "rod"
		cup.begin()
		main.view.recentre()
		await wait(2.0)
		var knot: Vector3 = cup._sling.global_transform * Vector3(0, SeaCupModels.KNOT, 0)
		var tip: Vector3 = cup._rod.global_transform * (SeaCupModels.LINE[-1] as Vector3)
		var past: Array[Vector3] = [cup._rod.global_transform * (SeaCupModels.LINE[3] as Vector3), tip]
		if low:
			past.append_array([tip.lerp(knot, 0.3), tip.lerp(knot, 0.6)])
		for p in past:
			check(not cup.tap_home(on_screen(p), Vector3.ZERO, Vector3.DOWN), "the cane or the string, with the cup at %d, is not a way in: %s" % [low, on_screen(p)])
		check(cup.gap_to(on_screen(cup._rod.global_transform * Vector3(-0.05, 0.30, 0))) < 1.0, "where the rod stands is, with the cup at %d" % low)
	var there: Vector3 = main.home.tile_middle(Vector2i(2, 2))
	var eye: Vector3 = main.view.global_position
	there = main.home.to_global(there)
	check(cup.is_hidden(eye + (there - eye) * 1.5) and not cup.is_hidden(eye + (there - eye) * 0.5), "nothing answers from behind the garden")
	cup.kept().at = "rod"
	cup.begin()


## The view is turned in strokes, and some of them begin on the cup, are very short or have hardly begun when they end.
func turning() -> void:
	light("day")
	main.view.recentre()
	await wait(2.0)
	var at := func() -> Vector2: return on_screen(cup._cup.global_transform * Vector3(0, 1.5, 0))
	var from: Vector2 = at.call()
	await stroke([from, from + Vector2(70, 0)], 0.15)
	await wait(0.3)
	check(not cup.on and absf(main.view.turn) > 0.2, "a stroke that begins on the cup turns the view: %.2f" % main.view.turn)
	await wait(2.0)
	main.view.recentre()
	await wait(2.0)
	from = at.call()
	await stroke([from, from + Vector2(11, 0)], 0.1)
	check(not cup.on, "a short one does not begin anything")
	await wait(2.0)
	touch(at.call(), true)
	await process_frame
	touch(at.call() + Vector2(60, 0), false)
	await process_frame
	check(not cup.on, "nor does a flick that was over before it was seen to move")
	await wait(2.0)
	await stroke([Vector2(200, 640), Vector2(240, 640)], 0.1)
	await tap_at(at.call())
	check(not cup.on, "nor does a finger put down again to go on turning")
	await wait(2.0)
	await tap_at(at.call())
	await until(func() -> bool: return cup.on, "a touch by itself does")
	cup.leave()
	main.view.recentre()
	await wait(1.0)


func by_hand() -> void:
	light("day")
	await wait(1.0)
	await tap_at(on_screen(cup._cup.global_transform * Vector3(0, 1.5, 0)))
	await until(func() -> bool: return cup.on, "touching the cup begins it")
	await until(func() -> bool: return main.walker.is_seated(), "somebody sits down beside it")
	await wait(0.8)
	check(main.person.position.distance_to(cup.SEAT.origin) < 0.5, "at the edge")
	# A short pull is not enough to mean anything. A longer one lets it go down by itself.
	await stroke([Vector2(200, 400), Vector2(202, 470), Vector2(203, 540)], 0.5)
	await until(func() -> bool: return cup.low == 1.0, "a drag down lowers the cup")
	check(cup.inside == "" and cup._cup.global_position.y < 0.0 and cup._cup.global_position.y > -0.3, "it floats: %s" % cup._cup.global_position)
	check(absf(cup._cup.position.x) > 6.5, "clear of the shell: %s" % cup._cup.position)
	check(cup.kept().at == "water", "and that is kept")
	await stroke([Vector2(200, 600), Vector2(198, 500), Vector2(197, 420)], 0.4)
	await until(func() -> bool: return cup.stage == cup.OPEN, "a drag up draws it up and stands it down")
	check(cup.inside != "" and cup.kept().scene == cup.inside, "somebody is in it: %s" % cup.inside)
	await wait(2.5)
	check(cup.on_water(in_cup(Vector3(0.5, 0, 0.3))).distance_to(Vector3(0.5, 0, 0.3)) < 0.03, "a touch meets the water where it looks")
	check(main.get_viewport().get_visible_rect().grow(-20).has_point(in_cup(Vector3(-1.8, 0, 0))) and main.get_viewport().get_visible_rect().grow(-20).has_point(in_cup(Vector3(1.8, 0, 0))), "all of the water is on the screen")
	# A stroke that begins in the water only stirs it, wherever it ends.
	await stroke([in_cup(Vector3(0, 0, 0)), Vector2(380, 700)], 0.3)
	check(cup.stage == cup.OPEN and not cup.scene.touching(), "stirring never tips it")
	await through_file()
	check(cup.stage == cup.OPEN and cup.inside != "", "it stands there still after the game was closed")
	cup.start()
	await wait(2.0)
	check(is_instance_valid(cup.scene), "and is alive when it is looked at again")
	var was: String = cup.inside
	main.pastimes.leave()
	check(cup.inside == was and cup.stage == cup.OPEN and not is_instance_valid(cup.scene), "leaving leaves it as it was")
	cup.start()
	await wait(2.0)
	await tap_at(Vector2(50, 130))
	await until(func() -> bool: return cup.stage == cup.ROD and cup.inside == "", "a tap beside the cup tips it back")
	check(cup.kept().scene == "" and cup.kept().at == "rod", "and it hangs there empty")
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.low == 1.0, "a tap lets it down")
	await through_file()
	check(cup.low == 1.0, "a cup left in the water is there after the game was closed")
	cup.start()
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.stage == cup.OPEN, "a tap draws it up")
	await stroke([Vector2(30, 200), Vector2(200, 210)], 0.2)
	check(cup.stage == cup.TIPPING, "a swipe tips it, too")
	await until(func() -> bool: return cup.stage == cup.ROD, "it hangs again")
	await tap_at(main.pastimes._button.get_global_rect().get_center())
	check(not cup.on and main.mode == main.Mode.HOME, "the button ends it")


## Every one of them lives, answers a finger anywhere, and stays inside the cup.
func everyone() -> void:
	for id: String in CupScenes.ALL:
		look_at_scene(id)
		await wait(1.0)
		check(is_instance_valid(cup.scene), "%s is there" % id)
		for p: Vector3 in [Vector3(0, 0, 0), Vector3(1.2, 0, 0.3), Vector3(-1.0, 0, -0.6)]:
			var before := in_cup(p)
			await stroke([before, before + Vector2(40, 30), before], 0.8)
			await wait(0.6)
		for part: Node in cup.scene.get_children():
			if part is Node3D and id != "storm":
				check(Vector2(part.position.x, part.position.z).length() < 1.5 and part.position.is_finite(), "%s keeps inside the cup: %s" % [id, part.position])
		check(cup.stage == cup.OPEN and cup.inside == id, "%s cannot be scared away" % id)
		cup.leave()


## Look away for a minute, wherever the cup is, and nothing has changed.
func left_alone() -> void:
	look_at_scene("fish")
	await wait(61.0)
	check(cup.on and cup.stage == cup.OPEN and cup.inside == "fish", "a minute later it is still there")
	await tap_at(Vector2(50, 130))
	check(cup.stage == cup.OPEN, "the first touch only says hello")
	await tap_at(Vector2(50, 130))
	check(cup.stage == cup.TIPPING, "the next one counts")
	await until(func() -> bool: return cup.stage == cup.ROD, "it hangs again")
	await tap_at(Vector2(200, 400))
	await wait(65.0)
	check(cup.low == 1.0 and cup.inside == "", "it stays down as long as it is left there")
	check(main.hud.toast_text() == "", "and nothing asks for anybody")
	cup.leave()


## Called away at any moment, everything is where it belongs.
func halfway() -> void:
	for moment: float in [0.05, 0.4, 0.9, 1.6, 3.0, 5.0, 7.5]:
		for pull: bool in [true, false]:
			cup.kept().at = "rod" if pull else "stone"
			cup.kept().scene = "" if pull else "whale"
			cup.begin()
			cup.start()
			await wait(0.3)
			if pull:
				cup._send(true)
			else:
				cup.tip()
			await wait(moment)
			if moment > 4.0 and pull:
				cup._send(false)
				await wait(0.5)
			cup.leave()
			check(cup.stage in [cup.ROD, cup.OPEN] and not cup._pour.visible and cup.dim == 0.0 and cup.goal in [0.0, 1.0], "left after %.1f s" % moment)
			check(not main.walker.is_seated() and main.person.action == "", "and they are up again")
			await through_file()
	cup.kept().at = "rod"
	cup.kept().scene = ""
	cup.begin()


## Neither string nor cup meets a leg or a claw, standing or walking.
func out_of_the_way() -> void:
	cup.start()
	cup._send(true)
	await until(func() -> bool: return cup.low == 1.0, "it is down")
	var stands := await nearest(3.0)
	print("nearest while standing: %.2f" % stands)
	check(stands > 0.45, "standing, the legs are well clear: %.2f" % stands)
	sim.state.crab.state = "walking"
	sim.state.crab.next_place = "river_mouth"
	sim.state.crab.walk_started_utc = main.clock.now()
	Engine.time_scale = 1.0
	await wait(4.0)
	var near := await nearest(50.0)
	print("nearest while walking: %.2f" % near)
	check(near > 0.05, "walking, no leg goes through the string: %.2f" % near)
	check(cup.low == 1.0 and cup._cup.global_position.y < 0.05, "it stays in the water on the way")
	cup.leave()


func nearest(seconds: float) -> float:
	var best := INF
	var tale := ""
	var until_ := float(main.time()) + seconds
	while main.time() < until_:
		await process_frame
		var a: Vector3 = main.home.to_global(cup._tip_of_rod())
		var b: Vector3 = cup._cup.global_position
		var limbs: Array = main.crab.limbs()
		for k in 18:
			var long: float = [CrabModel.THIGH, CrabModel.SHIN, CrabModel.TOE][k % 3]
			var thick: Array = [[0.60, 0.46], [0.46, 0.35], [0.35, 0.07]][k % 3]
			for i in 13:
				var t := i / 12.0
				var p: Vector3 = limbs[k][0] * Vector3(0, 0, long * t)
				var r: float = CrabModel.SIZE * lerpf(thick[0], thick[1], t)
				best = minf(best, p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)) - r)
				best = minf(best, p.distance_to(b + Vector3(0, 0.15, 0)) - r - 0.25)
	return best


func look_at_scene(id: String) -> void:
	var hours: PackedStringArray = (CupScenes.ALL[id][2] as String).split(" ")
	light(OS.get_environment("LIGHT") if OS.get_environment("LIGHT") in hours else hours[-1])
	cup.leave()
	cup.kept().at = "stone"
	cup.kept().scene = id
	cup.kept().told = true
	cup.begin()
	cup.start()


# --- Pictures ---------------------------------------------------------------------------------------------------------


func tour() -> void:
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	await wait(1.0)
	await picture("garden")
	await tap_at(on_screen(cup._cup.global_transform * Vector3(0, 1.5, 0)))
	await until(func() -> bool: return cup.on, "touching the cup begins it")
	await wait(4.0)
	await picture("rod")
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.low > 0.5, "one tap lets it down")
	await picture("half")
	await until(func() -> bool: return cup.low == 1.0, "it reaches the water")
	await wait(3.0)
	await picture("afloat")
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.stage == cup.SETTING, "one tap draws it up")
	await wait(0.8)
	await picture("setting")
	await until(func() -> bool: return cup.stage == cup.OPEN, "it is stood on the stone")
	await wait(2.0)
	await picture("open")
	await tap_at(Vector2(60, 120))
	check(cup.stage == cup.TIPPING, "a tap outside tips it")
	await wait(1.4)
	await picture("tipping")
	await until(func() -> bool: return cup.stage == cup.ROD, "it hangs empty again")


## From the first nudge to the pull and up, as a film and in pictures.
func a_bite() -> void:
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	cup.kept().at = "water"
	cup.kept().scene = ""
	cup.begin()
	cup.start()
	await quickly(func() -> bool: return main.walker.is_seated(), "sitting down")
	cup._bite.begin(5.0)
	show_thumb()
	await wait(4.0)
	film("bite")
	await until(func() -> bool: return cup._bite.stage == Bite.NUDGING, "nudges", 20.0)
	await until(func() -> bool: return cup._bite.stage == Bite.PULLING, "pulls", 20.0)
	await wait(0.45)
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.inside != "", "full")
	cup.inside = OS.get_environment("WHICH") if OS.has_environment("WHICH") else "turtle"
	await until(func() -> bool: return cup.stage == cup.OPEN, "standing there")
	await wait(3.0)
	cut()
	await wait(0.1)


## One picture of each with nobody touching it, and one with a finger in it.
func scenes(which: PackedStringArray) -> void:
	for id in which:
		look_at_scene(id)
		await quickly(func() -> bool: return cup.scene.time > 3.0, "settling")
		await wait(0.4)
		await picture(id)
		var at := in_cup(Vector3(0.45, 0, 0.35))
		touch(at, true)
		await wait(0.7)
		await picture(id + "_touched")
		touch(at, false)


## Let down, drawn up and looked into, with the thumb drawn in where it touches.
func by_thumb() -> void:
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	cup.kept().told = true
	cup.start()
	await quickly(func() -> bool: return main.walker.is_seated() and main.person.action == "sit", "sitting down")
	await wait(3.0)
	show_thumb()
	film("cup")
	await wait(0.5)
	await stroke([Vector2(205, 430), Vector2(208, 500), Vector2(214, 620)], 0.6)
	await until(func() -> bool: return cup.low == 1.0, "down")
	await wait(0.7)
	await stroke([Vector2(215, 600), Vector2(208, 500), Vector2(204, 400)], 0.5)
	await until(func() -> bool: return cup.inside != "", "full")
	cup.inside = OS.get_environment("WHICH") if OS.has_environment("WHICH") else "shrimps"
	await until(func() -> bool: return cup.stage == cup.OPEN, "standing there")
	await wait(0.6)
	await stroke([in_cup(Vector3(-0.9, 0, 0.8)), in_cup(Vector3(-0.3, 0, 0.1)), in_cup(Vector3(0.5, 0, 0.1))], 1.2, false)
	await wait(0.5)
	await stroke([in_cup(Vector3(0.5, 0, 0.1)), in_cup(Vector3(0.2, 0, -0.5)), in_cup(Vector3(-0.5, 0, 0.0))], 0.9)
	await wait(0.6)
	cut()


## A few seconds of each, stirred.
func lives() -> void:
	show_thumb()
	for id: String in OS.get_environment("WHICH").split(",") if OS.has_environment("WHICH") else PackedStringArray(CupScenes.ALL.keys()):
		look_at_scene(id)
		await quickly(func() -> bool: return cup.scene.time > 3.0, "settling")
		film("life_" + id)
		await wait(1.6)
		await stroke([in_cup(Vector3(-0.7, 0, 0.7)), in_cup(Vector3(0.0, 0, 0.0)), in_cup(Vector3(0.6, 0, 0.3))], 1.3, false)
		await wait(0.6)
		touch(in_cup(Vector3(0.6, 0, 0.3)), false)
		await wait(1.8)
		cut()


func show_thumb() -> void:
	var dot := Control.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.add_over(dot)
	dot.draw.connect(func() -> void:
		if _at != Vector2.INF:
			dot.draw_circle(_at, 24.0, Color(1, 0.97, 0.9, 0.30), true, -1.0, true)
			dot.draw_arc(_at, 24.0, 0.0, TAU, 40, Color(1, 0.97, 0.9, 0.85), 2.5, true))
	process_frame.connect(dot.queue_redraw)


var _at := Vector2.INF


func touch(at: Vector2, down: bool, finger := 0) -> void:
	_at = at if down else Vector2.INF
	super(at, down, finger)


func slide_to(at: Vector2, from: Vector2, finger := 0) -> void:
	_at = at
	super(at, from, finger)


func in_cup(p: Vector3) -> Vector2:
	return main.view.unproject_position(cup._in.global_transform * p)
