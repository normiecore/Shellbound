extends "res://tests/pastime_kit.gd"
## The string that goes up into a cloud: begun by touching it, wound in, looked at, let go, and found again.

var it: Pastime


func play() -> void:
	it = pastime("string")
	if pictures:
		await _pictures()
		return
	choosing()
	await _found()
	await _wound()
	await _all()
	await _let_go()


## What it is tied to: every one of them comes, none twice running, and never only everyday ones for long.
func choosing() -> void:
	for light_: String in ["dawn", "day", "dusk", "night"]:
		check(StringEnds.kind(StringEnds.choose(light_, [])) == 1, "%s: the first one ever is a seldom one" % light_)
		var seen := []
		var plain := 0
		for i in 400:
			var id := StringEnds.choose(light_, seen)
			check(seen.is_empty() or id != seen[-1], "%s: %s is not there twice running" % [light_, id])
			check(light_ in (StringEnds.ALL[id][1] as String).split(" "), "%s is there at %s" % [id, light_])
			plain = plain + 1 if StringEnds.kind(id) == 0 else 0
			check(plain <= StringEnds.DRY, "%s: no more than a few everyday ones in a row" % light_)
			seen.append(id)
		for of in 3:
			for id: String in StringEnds.about(light_, of):
				check(id in seen, "%s: %s comes" % [light_, id])


func _found() -> void:
	check(it.idea().is_empty(), "nobody mentions it where it is not")
	await stand_on("grass_shoulder")
	check(it.idea().get("say", "") != "", "Nipper has seen it")
	var shore: Shore = main.shore
	check(not shore.can_walk(it.STONE), "nobody walks through the stone")
	check(shore.can_walk(it.STAND) and not main.walker.find_path(main.walker.tile, {it.STAND: true}).is_empty(), "there is room to stand at it")
	check(it._line.visible and it._bows.visible, "it can be seen by whoever steps ashore")
	await wait(2.0)
	await tap_at(on_screen(shore.to_global(it._foot() + Vector3(0, 1.4, 0))))
	await until(func() -> bool: return it.on, "a touch on the string begins it")
	check(main.walker.tile == it.STAND, "the person stands beside it")


func _wound() -> void:
	await wait(1.0)
	check(it.up == 0.0, "nothing moves until it is pulled")
	touch(Vector2(200, 400), true)
	await wait(20.0)
	check(it.up == 0.0, "a resting thumb does nothing")
	touch(Vector2(200, 400), false)
	await wait(1.0)
	check(it.up == 0.0, "nor does taking it away")
	await stroke([Vector2(200, 600), Vector2(200, 400)], 0.3)
	await wait(1.0)
	check(it.up < 0.02, "pushing it up does nothing")
	await stroke([Vector2(200, 400), Vector2(200, 600)], 0.4)
	await until(func() -> bool: return it.up > 0.2 and it._speed == 0.0, "a long pull winds some in (%.2f)" % it.up)
	var was: float = it.up
	await tap_at(Vector2(200, 500))
	await until(func() -> bool: return it.up > was + 0.1 and it._speed == 0.0, "and so does a touch")
	was = it.up
	await wait(60.0)
	check(it.on and absf(it.up - was) < 0.001, "a minute later it is where it was left")
	check(main.hud.toast_text() == "", "and nobody has said a word")
	var times := 0
	while it.stage == it.BELOW and times < 20:
		times += 1
		await tap_at(Vector2(200, 500))
		await wait(1.5)
	check(it._tugged, "something pulled back on the way")
	await until(func() -> bool: return it.stage == it.ABOVE, "it goes up through the cloud (%d touches)" % times)
	check(it.end != null and it.kept().seen.size() == 1, "somebody is up there")
	check(StringEnds.kind(it.tied) == 1, "and the first time it is something special (%s)" % it.tied)
	await wait(2.0)
	check(it.shut == 0.0 and not it._door.visible, "the cloud has opened")


## Each of them, touched too often, touched beside, and left alone.
func _all() -> void:
	for id: String in StringEnds.ALL:
		it.show_end(id)
		await wait(1.0)
		var at: Vector2 = on_screen(it._over.to_global(it.end.middle))
		check(Rect2(20, 60, 350, 700).has_point(at), "%s can be seen (%s)" % [id, at])
		for i in 5:
			await tap_at(on_screen(it._over.to_global(it.end.middle)))
			await wait(0.4)
		check(it.end.times == 5, "%s answers a touch (%d)" % [id, it.end.times])
		await wait(9.0)
		await tap_at(on_screen(it._over.to_global(it.end.middle)))
		await tap_at(Vector2(30, 150))
		check(it.end.times <= 7, "%s: a touch on the sky is not for it" % id)
		await wait(4.0)
		check(it.end.tied().length() < 9.0, "%s keeps hold of its string" % id)
	it.show_end("kite")
	await wait(1.0)
	await tap_at(on_screen(it._over.to_global(it.end.middle)))
	await wait(0.4)
	var was: Vector3 = it.end.body.position
	it.end.touch()
	it.end.times += 1
	await wait(0.05)
	check(it.end.body.position.distance_to(was) < 0.5, "a touch while the kite loops doesn't throw it to the other side")
	await stroke([Vector2(100, 400), Vector2(300, 400)], 0.4)
	check(absf(main.view.turn) > 0.3 and absf(main.view.turn) <= 1.1, "a thumb looks round")
	await wait(60.0)
	check(it.on and it.stage == it.ABOVE and it.end != null, "it is all still there a minute later")


func _let_go() -> void:
	var seen: int = it.kept().seen.size()
	await tap_at(main.pastimes._button.position + main.pastimes._button.size * 0.5)
	check(not it.on and main.mode == main.Mode.SHORE, "the button lets it go")
	await wait(1.5)
	check(it.end == null and it._line.visible and it._cloud.visible and not it._over.visible, "and everything is as it was")
	check(main.view.turn == 0.0 and main.view.global_position.y < 25.0, "the view is down again (%.1f)" % main.view.global_position.y)
	await until(func() -> bool: return main.person.action == "", "the hands are free")
	await through_file()
	await tap_at(on_screen(it._shore.to_global(it._foot() + Vector3(0, 1.4, 0))))
	await until(func() -> bool: return it.on, "it begins again")
	check(it.kept().seen.size() == seen, "what was seen is kept")
	# Left at every awkward moment.
	for much: float in [0.05, 0.4, 0.93, 1.0]:
		it.up = much
		it.goal = much
		await wait(0.1)
		it.leave()
		await wait(0.1)
		it.start()
		check(it.up == 0.0 and it.stage == it.BELOW, "started again from below after %.2f" % much)
	await stroke([Vector2(200, 400), Vector2(200, 500)], 0.2, false)
	main.pastimes.lose_finger()
	check(not it._down, "a call takes the thumb away and nothing else")
	# Less movement: no flying.
	it.leave()
	await wait(1.0)
	main.view.still = true
	it.start()
	await tap_at(Vector2(200, 500))
	await until(func() -> bool: return it.stage == it.ABOVE, "with less movement it is there behind a blink")
	await wait(2.0)
	main.view.still = false
	main._come_back(main.clock.now())
	check(not it.on and main.mode == main.Mode.HOME, "coming back hours later is no trouble")
	await wait(1.0)
	check(it.end == null, "and nothing is left up there")
	sim.state.erase("quiet")
	main.pastimes.begin()
	check(it.idea().get("say", "") != "", "an old home can begin it")


func _start() -> void:
	main.pastimes.leave()
	await wait(0.5)
	if main.shore == null:
		await stand_on("grass_shoulder")
	main.walker.enter(it.STAND, main.shore.at, main.shore.can_walk)
	it.start()


func _pictures() -> void:
	it.kept().told = true
	var when := OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
	light(when)
	if wants("place"):
		await stand_on("grass_shoulder")
		await wait(3.0)
		await picture("place_0")
	if wants("up"):
		await _start()
		await wait(3.0)
		await picture("up_0")
		for i in 6:
			it._wind(0.17)
			await wait(1.3)
			await picture("up_%d" % (i + 1))
	if wants("film"):
		seed(3)
		await stand_on("grass_shoulder")
		await wait(3.0)
		film("string")
		await wait(1.0)
		await tap_at(on_screen(main.shore.to_global(it._foot() + Vector3(0, 3.0, 0))))
		await until(func() -> bool: return it.on, "it begins")
		await wait(2.0)
		for i in 12:
			if it.stage != it.BELOW or it.goal == 1.0:
				break
			await stroke([Vector2(210, 420), Vector2(205, 620)], 0.45)
			await wait(0.75)
		await until(func() -> bool: return it.stage == it.ABOVE, "it arrives")
		if OS.has_environment("WHICH"):
			it.show_end(OS.get_environment("WHICH"))
		await wait(4.0)
		await tap_at(on_screen(it._over.to_global(it.end.middle)))
		await wait(5.0)
		await stroke([Vector2(120, 420), Vector2(260, 420)], 0.9)
		await wait(3.0)
		cut()
	for id: String in StringEnds.ALL:
		if not wants("ends") and not id in only:
			continue
		if it.stage != it.ABOVE:
			await _start()
			it.up = 0.99
			it.goal = 1.0
			it._tugged = true
			await until(func() -> bool: return it.stage == it.ABOVE, "up there")
			await wait(2.5)
		it.show_end(id)
		await wait(2.0)
		await picture("%s_0" % id)
		for i in 3:
			it.end.touch()
			it.end.times += 1
			await wait(1.3)
			await picture("%s_%d" % [id, i + 1])
