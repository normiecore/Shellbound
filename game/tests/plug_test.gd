extends "res://tests/pastime_kit.gd"
## The plug in the rock pool: begun by touching it, pulled, gone down, played with, left, and found again.

var it: Pastime


func play() -> void:
	it = pastime("plug")
	if pictures:
		await _pictures()
		return
	_choosing()
	await _went_in()
	await _all()
	await _let_go()


## Never the same twice running, a seldom one first, every one sooner or later, and no long run of everyday ones.
func _choosing() -> void:
	var seen: Array = []
	var dry := 0
	for i in 400:
		var id := PlugEnds.choose(seen)
		if i == 0:
			check(PlugEnds.kind(id) == 1, "the first is a seldom one")
		check(seen.is_empty() or id != seen[-1], "not the same twice running")
		dry = dry + 1 if PlugEnds.kind(id) == 0 else 0
		check(dry <= PlugEnds.DRY, "not too many everyday ones running")
		seen.append(id)
	for id: String in PlugEnds.ALL:
		check(id in seen, "%s comes sooner or later" % id)


## By touching it on the beach, then sliding a thumb.
func _went_in() -> void:
	await stand_on("washing_cove")
	check(not it.idea().is_empty(), "Nipper can mention it")
	await _near()
	await tap_at(on_screen(it._shore.to_global(it.POOL)))
	await until(func() -> bool: return it.on, "a touch begins it")
	await wait(1.0)
	check(it.stage == it.FULL, "it waits to be pulled")
	for i in 14:
		if it.goal == 1.0:
			break
		await stroke([Vector2(200, 620), Vector2(200, 420)], 0.3)
		await wait(0.5)
	await until(func() -> bool: return it.stage == it.THERE, "a thumb slides all the way in")
	check(PlugEnds.kind(it.found) == 1, "a seldom one the first time")
	check(it.kept().seen == [it.found], "which one is kept")
	await wait(20.0)
	check(it.on and it.stage == it.THERE, "nothing runs out while nobody touches it")


## Every bottom plays, is touched everywhere, and is left cleanly.
func _all() -> void:
	for id: String in PlugEnds.ALL:
		it.show_end(id)
		check(it.bottom.spots.size() > 0, "%s can be touched" % id)
		await wait(0.4)
		for i in it.bottom.spots.size():
			await tap_at(on_screen(it.bottom.to_global(it.bottom.spot(i))))
			it.bottom.touch(i)
			await wait(0.2)
		await wait(4.0)
	it.show_end("village")
	var lit: bool = it.bottom.on[1]
	it.bottom.touch(1)
	check(it.bottom.on[1] != lit, "a house answers with its light")
	it.show_end("door")
	check(not it.bottom.who.visible, "the door is shut")
	it.bottom.touch(0)
	await until(func() -> bool: return it.bottom.who.visible, "somebody opens")
	await until(func() -> bool: return not it.bottom.who.visible, "and shuts it again")
	it.show_end("bath")
	it.bottom.touch(1)
	await until(func() -> bool: return it.bottom.curtain.scale.x > 0.9, "the curtain is drawn")
	await until(func() -> bool: return it.bottom.curtain.scale.x < 0.2, "and opened again")


## Leaving halfway, while the chain is pulled, with less movement, and by a touch the phone took away.
func _let_go() -> void:
	main.pastimes.leave()
	await wait(1.0)
	check(it.stage == it.FULL and not it._well.visible and it.found == "", "it is put away")
	check(main.view.turn == 0.0 and main.mode == main.Mode.SHORE, "and one is back on the beach")
	await _start()
	it._go(150.0)
	await wait(0.3)
	check(it.pulled > 0.0 and it.stage == it.FULL, "the chain gives a little")
	main.pastimes.leave()
	await wait(1.0)
	check(it.stage == it.FULL and not it._well.visible, "left at once")
	await _start()
	check(it.on, "and begun again")
	var up := InputEventScreenTouch.new()
	up.pressed = true
	it.touched(up)
	var gone := InputEventScreenTouch.new()
	gone.canceled = true
	it.touched(gone)
	check(it.stage == it.FULL, "a touch the phone took away does nothing")
	check(it.pulled == 0.0, "not even to the chain")
	main.view.still = true
	await _pull()
	it._go(100.0)
	await wait(1.0)
	check(it.stage == it.THERE, "with less movement it is there at once")
	main.view.still = false
	main.pastimes.leave()
	await wait(1.0)


## Along the beach, to where the pool is in view.
func _near() -> void:
	main.walker.go([Vector2i(4, 12)] as Array[Vector2i], false, func() -> void: pass)
	await until(func() -> bool: return main.walker.tile == Vector2i(4, 12), "along the beach")
	await wait(1.5)


func _start() -> void:
	main.pastimes.leave()
	await wait(0.5)
	if main.shore == null:
		await stand_on("washing_cove")
	main.walker.enter(it.STAND, main.shore.at, main.shore.can_walk)
	it.start()


func _pull() -> void:
	for i in 3:
		it._go(200.0)
		await wait(0.6)
	await until(func() -> bool: return it.stage != it.FULL, "the plug is out")
	await wait(0.6)


func _pictures() -> void:
	it.kept().told = true
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	if wants("place"):
		await stand_on("washing_cove")
		await _near()
		await picture("place_0")
	if wants("start"):
		await _start()
		await wait(3.0)
		await picture("start_0")
		it._go(160.0)
		await wait(0.5)
		it._go(160.0)
		await until(func() -> bool: return it._out > 0.8, "out")
		await picture("start_1")
	if wants("in"):
		await _start()
		await wait(3.0)
		await picture("in_0")
		it._go(160.0)
		await wait(0.5)
		await picture("in_1")
		it._go(160.0)
		await until(func() -> bool: return it._out > 0.7, "out")
		await picture("in_2")
		await until(func() -> bool: return it.stage == it.GOING, "in")
		await wait(1.0)
		for i in 7:
			await picture("in_%d" % (i + 3))
			it._go(150.0)
			await wait(1.6)
	for id: String in PlugEnds.ALL:
		if not wants("ends") and not id in only:
			continue
		if it.stage != it.THERE:
			await _start()
			await _pull()
			it.into = 0.99
			it.goal = 1.0
			await until(func() -> bool: return it.stage == it.THERE, "down there")
		it.show_end(id)
		await wait(5.0 if id == "eye" else 2.0)
		await picture("%s_0" % id)
		for i in 3:
			it.bottom.touch((it.bottom.spots.size() - 1 + i) % it.bottom.spots.size())
			await wait(1.6)
			await picture("%s_%d" % [id, i + 1])
	if wants("film"):
		await stand_on("washing_cove")
		await _near()
		film("plug")
		await wait(1.0)
		await tap_at(on_screen(it._shore.to_global(it.POOL)))
		await until(func() -> bool: return it.on, "it begins")
		await wait(2.0)
		it.kept().seen = []
		for i in 20:
			if it.stage == it.THERE or it.goal == 1.0:
				break
			await stroke([Vector2(210, 420), Vector2(205, 620)], 0.4)
			await wait(0.8)
		await until(func() -> bool: return it.stage == it.THERE, "it arrives")
		await wait(3.0)
		it.bottom.touch(0)
		await wait(1.5)
		it.bottom.touch(1)
		await wait(6.0)
		for id: String in ["village", "door", "eye"]:
			main.view.blink()
			await wait(0.2)
			it.show_end(id)
			await wait(6.0 if id == "eye" else 1.5)
			it.bottom.touch(it.bottom.spots.size() - 1)
			await wait(7.0 if id == "door" else 4.0)
		cut()
