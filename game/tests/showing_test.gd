extends "res://tests/together_test.gd"
## "Come and look at this": the next thing touched has a ring round it on every phone, and the others can go and see.
##   scripts/test.py showing


var ears := preload("res://tests/hard_hostile_test.gd").Ears.new()  ## A mistake in the game's own code is a failure here.


func _initialize() -> void:
	OS.add_logger(ears)
	await set_up(["ann", "ben", "cat"])
	await play([arrive, point, go_and_see, ground_only, guest_points, from_a_neighbour, a_crab, castle, stories, limits, ashore, leaving])
	check(ears.mistakes.is_empty(), "the code makes no mistakes: %s" % [ears.mistakes.slice(0, 3)])
	finish("Showing test")


## The words by the satchel, remembering what was put there.
class Pills extends Answers:
	var list := []

	func offer(id: String, words: String, do: Callable, seconds := FOR, invite := false, still := Callable(), through_walls := false) -> void:
		list.append({"id": id, "words": words, "do": do, "invite": invite})
		super(id, words, do, seconds, invite, still, through_walls)


func showing(who: String) -> Showing:
	return phones[who].main.together.showing


func pills(who: String) -> Array:
	return phones[who].main.together.answers.list


func beside(who: String, uid: int) -> bool:
	var sim: Sim = phones[who].main.here_sim()
	var thing := sim.by_uid(uid)
	var t: Vector2i = phones[who].main.walker.tile
	return sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))).any(func(c: Vector2i) -> bool: return maxi(absi(c.x - t.x), absi(c.y - t.y)) == 1)


func ring(who: String, by: String) -> bool:
	return showing(who)._marks.has(by) and is_instance_valid(showing(who)._marks[by].ring)


## Turns the view first, because the thing has to be touched within a few seconds of the words.
func say_and_touch(who: String, words: String, uid: int) -> void:
	var main: Node = phones[who].main
	var at := func() -> Vector2: return on_screen(who, main.here_home().things[uid].global_transform * ObjectModels.touch_points(main.here_sim().by_uid(uid).id)[0])
	await calm(who)
	for i in 28:
		if Rect2(20, 120, 350, 590).has_point(at.call()) and company(who).at(at.call()) == "" and int(main.hands.thing_at(at.call()).get("uid", -1)) == uid:
			break
		main.view.turn += 0.45
		await wait(0.5)
	await press_words(who)
	await press(who, words)
	await tap_thing(who, uid)


func arrive() -> void:
	await gather(["ben", "cat"])
	for who: String in ["ann", "ben", "cat"]:
		var t: Together = phones[who].main.together
		var p := Pills.new(t)
		t.parts[t.parts.find(t.answers)] = p
		t.answers = p
		t.add_child(p)
		p.build()


func point() -> void:
	var bench := put("bench")
	await until(func() -> bool: return away("ben").home.things.has(int(bench.uid)) and away("cat").home.things.has(int(bench.uid)), "the guests see the bench")
	var cat: Node = phones.cat.main
	var was := [cat.view.turn, cat.walker.tile]
	await press_words("ann")
	await press("ann", "Come and look at this")
	check(phones.ann.main.hud.toast_text() == "Touch the thing you mean.", "Ann is asked what she means: " + phones.ann.main.hud.toast_text())
	await picture("ann", "asked")
	await wait(3.5)
	await say_and_touch("ann", "Come and look at this", int(bench.uid))
	await until(func() -> bool: return ring("ann", "me") and ring("ben", "ann") and ring("cat", "ann"), "a ring lies round it on every phone")
	check(phones.ann.main.person.action == "", "Ann doesn't sit on it")
	check(pills("ben")[-1].words == "Go and see" and pills("cat")[-1].id == "ann" and pills("cat")[-1].invite, "the others are asked to go and see")
	await picture("ann", "ring")
	await wait(1.0)
	check(cat.view.turn == was[0] and cat.walker.tile == was[1], "and Cat, who touches nothing, stays as she was")


func go_and_see() -> void:
	var uid: int = put("bench").uid
	for who: String in ["ben", "cat"]:
		pills(who)[-1].do.call()
	await until(func() -> bool: return beside("ben", uid) and beside("cat", uid) and not phones.ben.main.walker.is_walking() and not phones.cat.main.walker.is_walking(), "both go to it")
	await wait(1.0)
	check(phones.ben.main.walker.tile != phones.cat.main.walker.tile, "and stand apart")
	check(beside("ben", uid) and beside("cat", uid), "still beside it")
	var way: Vector3 = away("ben").home.things[uid].position - phones.ben.main.person.position
	check(absf(wrapf(phones.ben.main.person.rotation.y - atan2(way.x, way.z), -PI, PI)) < 0.3, "facing it")
	check(phones.ben.main.hud.toast_text() == "Fern put this here on 23 December. Driftwood from Long Sand.", "and Ben reads its story: " + phones.ben.main.hud.toast_text())
	await picture("ben", "sees")
	await fits("ben", "the story")
	await until(func() -> bool: return not ring("ann", "me") and not ring("ben", "ann"), "the ring goes after a while")
	showing("ben").go("ann")
	check(not phones.ben.main.walker.is_walking(), "and then there is nothing to go to")
	for text: String in wire.log:
		for secret: String in ["Secret", "Private", "Real Name"]:
			check(not secret in text, "nothing typed is sent")


func ground_only() -> void:
	await press_words("ben")
	await press("ben", "Come and look at this")
	await wait(0.8)  # Before choosing: a small crab may walk under the finger in that time, and is shown then.
	var to := Vector2i(-1, -1)
	for x in 6:
		for y in 6:
			if can_touch_ground("ben", Vector2i(x, y)) and Vector2i(x, y) != phones.ben.main.walker.tile:
				to = Vector2i(x, y)
	await tap_at("ben", ground("ben", to))
	await until(func() -> bool: return phones.ben.main.walker.tile == to, "a touch on the ground only walks")
	check(showing("ben")._marks.is_empty() and showing("ben")._pointing == 0.0, "and shows nothing")


func guest_points() -> void:
	var before: String = str(phones.ann.sim.state.home)
	await say_and_touch("cat", "Come and look at this", 3)
	await until(func() -> bool: return ring("ann", "cat") and ring("ben", "cat"), "a guest can point, too")
	check(str(phones.ann.sim.state.home) == before, "and changes nothing by it")
	pills("ann")[-1].do.call()
	await until(func() -> bool: return beside("ann", 3) and phones.ann.main.hud.toast_text() == "You put this here on 22 December. Driftwood from Long Sand.", "Ann goes to see her own lantern: " + phones.ann.main.hud.toast_text())
	await picture("ann", "own")


## A neighbour's present has their name on it in one word, and a story like any other thing.
func from_a_neighbour() -> void:
	var basket := put("peg_basket")
	basket.merge({"by": "nell", "memory": "given"}, true)
	await until(func() -> bool: return away("cat").home.things.has(int(basket.uid)), "the basket stands there")
	phones.ann.main.hud.hush()
	showing("ann")._look_at({"u": int(basket.uid), "c": false})
	check(phones.ann.main.hud.toast_text().begins_with("You put this here on"), "Ann hears its story: " + phones.ann.main.hud.toast_text())
	phones.ann.main.together.tell_builders(basket)
	check(phones.ann.main.hud.toast_text() == phones.ann.main.words.objects.peg_basket, "and what it is")
	phones.ann.sim.put_away(basket)
	phones.ann.main.home.refresh()


func a_crab() -> void:
	await until(func() -> bool: return away("ben").pals.pals.size() == 3, "the crabs are there")
	var p: SmallCrabs.Pal = away("ben").pals.find_pal(1)
	phones.ann.main.crabs.at_home.find_pal(1).wait = 60.0
	await wait(3.0)
	var at := func() -> Vector2: return on_screen("ben", p.middle())
	for i in 28:
		if Rect2(20, 120, 350, 590).has_point(at.call()) and company("ben").at(at.call()) == "" and showing("ben")._under(at.call()) == {"u": 1, "c": true}:
			break
		phones.ben.main.view.turn += 0.45
		await wait(0.5)
	await press_words("ben")
	await press("ben", "Look, a crab!")
	await wait(0.8)
	await tap_at("ben", at.call())
	await until(func() -> bool: return ring("cat", "ben") and showing("cat")._marks.ben.c, "a crab can be shown")
	pills("cat")[-1].do.call()
	await until(func() -> bool: return phones.cat.main.hud.toast_text().begins_with("Biscuit") or phones.cat.main.hud.toast_text().contains(phones.cat.sim.crabs.kinds.biscuit.habit), "and is told about: " + phones.cat.main.hud.toast_text())
	await picture("cat", "crab")


func castle() -> void:
	for item: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench"):
		phones.ann.sim.put_away(item)
	var made := put("sandcastle")
	made.by = ["n_fern", "n_wren"]
	made.built_utc = made.placed_utc
	await until(func() -> bool: return away("ben").sim.by_uid(int(made.uid)).has("by") and away("cat").home.things.has(int(made.uid)), "a castle stands there")
	await say_and_touch("ann", "Come and look at this", int(made.uid))
	await until(func() -> bool: return ring("ben", "ann"), "it cost nothing, and can be shown all the same")
	pills("ben")[-1].do.call()
	await until(func() -> bool: return phones.ben.main.hud.toast_text().begins_with("Built by Fern and Wren, 23 December"), "with who made it: " + phones.ben.main.hud.toast_text())
	await picture("ben", "castle")


## What there is to say when things are missing or strange.
func stories() -> void:
	var s := showing("ben")
	check(s.story({"uid": 9, "id": "bench"}).is_empty(), "nothing known, nothing said")
	check(s.story({"uid": 9, "id": "RUDE", "from_place": "RUDE", "placed_utc": "RUDE"}).is_empty(), "nor of something unknown")
	check(s.story({"uid": 9, "id": "bench", "placed_utc": NAN, "from_place": ["x"], "memory": 4}).is_empty(), "nor of rubbish")
	check(PackedStringArray(s.story({"uid": 9, "id": "bench", "memory": "here_before"})) == PackedStringArray(["It was here before Fern was."]), "what was here before")
	check(PackedStringArray(s.story({"uid": 9, "id": "taro", "stage": 1, "from_place": "green_pool"})) == PackedStringArray(["Taro from the Green Pool."]), "a plant without a day")
	check(PackedStringArray(s.story(away("ben").sim.by_uid(1))) == PackedStringArray(["Pigface from Long Sand, planted on 22 December."]), "a plant: %s" % [s.story(away("ben").sim.by_uid(1))])
	var lamp: Dictionary = away("ben").sim.by_uid(3)
	s._told.clear()
	var said := range(4).map(func(_i: int) -> String: return s.about(lamp))
	check(said[0] != said[1] and said[1] != said[2] and said[3] == said[0], "they take turns: %s" % [said])


func limits() -> void:
	var t: Together = phones.ben.main.together
	await wait(4.0)
	var had := pills("ben").size()
	for i in 20:
		t._told("cat", "look", {"u": 3})
	check(pills("ben").size() == had + 1, "one person points once every few seconds")
	t._told("ann", "look", {"u": 3})
	check(showing("ben")._marks.ann.ring == showing("ben")._marks.cat.ring, "two who mean the same thing share a ring")
	var lamp: Dictionary = phones.ann.sim.by_uid(3)
	phones.ann.sim.put_away(lamp)
	phones.ann.main.home.refresh()
	await until(func() -> bool: return not away("ben").home.things.has(3), "Ann puts it away")
	await until(func() -> bool: return showing("ben")._marks.is_empty(), "and the ring goes with it")


func ashore() -> void:
	var ann: Node = phones.ann.main
	ann.ashore.go_down()
	await until(func() -> bool: return ann.shore != null and company("ben").people.ann.down, "Ann goes to the beach")
	var had := pills("ann").size()
	var castle_uid: int = put("sandcastle").uid
	await say_and_touch("ben", "Come and look at this", castle_uid)
	await until(func() -> bool: return ring("cat", "ben"), "the others go on without her")
	await wait(0.5)
	check(pills("ann").size() == had, "and she isn't asked")
	if pictures != "":  # Nothing is shown down here, but the garden can have sand in it one day.
		var ring_ := showing("ann")._draw_ring({"u": castle_uid, "c": false})
		ring_.reparent(ann.shore, false)
		ring_.position = ann.person.position + Vector3(0, 0.06, 0)
		await picture("ann", "on_sand")
		ring_.queue_free()
	showing("ann").go("ben")
	check(ann.shore != null and not ann.walker.is_walking(), "nor walked anywhere")
	ann.ashore.go_up()
	await until(func() -> bool: return ann.shore == null and ann.mode == ann.Mode.HOME, "Ann is back")


func leaving() -> void:
	await wait(3.0)
	phones.ben.main.together._told("cat", "look", {"u": int(put("sandcastle").uid)})
	showing("ben").go("cat")
	phones.cat.main.together.go_home()
	await until(func() -> bool: return company("ben").people.size() == 1, "Cat goes home")
	check(not showing("ben")._marks.has("cat"), "and what she showed is let go")
	phones.ben.main.together._told("ann", "look", {"u": int(put("sandcastle").uid)})
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben is home again", 30.0)
	check(showing("ben")._marks.is_empty(), "with nothing pointed at")
	await wait(0.5)
