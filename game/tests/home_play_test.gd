extends "res://tests/home_base.gd"
## Plays with everything there is to play with, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_play_test.gd
## PART=music does one part of it. See play().

var play_set: HomeSet


## Sound as it will be once there is more of it: more voices, and music that can be asked for.
class Fuller extends Sound:
	var asked := []
	var going := false

	func has(what: String) -> bool:
		return what in ["wood", "pluck", "drum", "music_box", "bubble"] or super(what)

	func effect(what: String, _pitch := 1.0, _loud := 1.0) -> void:
		asked.append(what)

	func can_tune() -> bool:
		return true

	func next_tune() -> void:
		going = true
		asked.append("next_tune")

	func stop_tune() -> void:
		going = false

	func tune_name() -> String:
		return "Salt and Butter"

	func tune_playing() -> bool:
		return going


func play() -> void:
	play_set = main.furniture.sets.play
	var parts := {"wind": wind, "ball": ball, "beats": beats, "tunes": tunes, "bubbles": bubbles, "sand": sand, "telescope": telescope, "saved": saved}
	for part: String in [OS.get_environment("PART")] if OS.has_environment("PART") else parts.keys():
		await parts[part].call()
		main.walker.stop()
		sim.state.home.items = []
		main.hud.hush()
		main.home.refresh()
		await wait(1.5)


func node(id: String) -> Node3D:
	return main.home.things[int(thing(id).uid)]


## Long enough on the ground for a tap to use it and not turn it. put() doesn't warm a thing, so this is only a breath.
func settle() -> void:
	await wait(1.2)


func stow(id: String) -> void:
	main.furniture.put_away(thing(id))
	sim.put_away(thing(id))
	main.home.refresh()
	await wait(0.5)


## The same one out of the satchel again, where put() would bring a new one.
func bring_back(id: String, tile: Vector2i) -> void:
	check(not sim.place_stored(id, tile, 0, main.clock.now()).is_empty(), "%s comes back out" % id)
	main.home.refresh()
	await settle()


func wind() -> void:
	put("pinwheel", Vector2i(1, 2))
	put("weathervane", Vector2i(3, 2))
	put("kite", Vector2i(2, 4), 1)
	put("wind_harp", Vector2i(4, 4))
	await settle()
	var was: float = node("pinwheel").get_node("wheel").rotation.z
	await wait(0.4)
	check(node("pinwheel").get_node("wheel").rotation.z != was, "the pinwheel goes round by itself")
	await tap_thing("pinwheel", Vector3(0, 0.98, 0.1))
	await until(func() -> bool: return play_set._wind[int(thing("pinwheel").uid)] > 6.0, "a touch sends it round fast")
	await tap_thing("weathervane", Vector3(0, 1.38, 0))
	await until(func() -> bool: return main.content.place_in(main.travel.wish()) in main.hud.toast_text(), "the whale says where the crab means to go")
	await wait(4.0)
	var vane: Node3D = node("weathervane").get_node("vane")
	var way: Vector3 = Landmarks.point(main.travel.wish(), 0.0) - vane.global_position
	var nose: Vector3 = vane.global_basis.z
	check(Vector2(way.x, way.z).normalized().dot(Vector2(nose.x, nose.z).normalized()) > 0.95, "and points there")
	sim.state.crab.next_place = "washing_cove" if main.travel.wish() != "washing_cove" else "river_mouth"
	await wait(3.0)
	way = Landmarks.point(main.travel.wish(), 0.0) - vane.global_position
	nose = vane.global_basis.z
	check(Vector2(way.x, way.z).normalized().dot(Vector2(nose.x, nose.z).normalized()) > 0.95, "and comes round when it changes its mind")
	await tap_thing("kite", Vector3(0, 0.55, 0))
	await until(func() -> bool: return node("kite").get_node("kite").global_position.y > node("kite").global_position.y + 3.5, "the kite goes up")
	check(HomeSet.own(thing("kite"), "up", false), "and it is known to be up")
	await picture("kite")
	await wait(2.0)
	# Its string ends at the kite, whichever way the peg is turned.
	var line: Node3D = node("kite").get_node("line")
	check(line.visible and line.to_global(Vector3.UP).distance_to(node("kite").get_node("kite").global_position) < 0.4, "with its string on it")
	main.save()
	check(HomeSet.own(main.save_file.read().home.items.filter(func(i: Dictionary) -> bool: return i.id == "kite")[0], "up", false), "it is still up after the game has been closed")
	await recentre()
	var there := func() -> Vector2: return on_screen(node("kite").get_node("kite").global_position)
	await bring(there)
	await tap_at(there.call())
	await until(func() -> bool: return not HomeSet.own(thing("kite"), "up", false) and node("kite").get_node("kite").position.y < 1.0, "a touch on the kite itself brings it down")
	await tap_thing("kite", Vector3(0, 0.55, 0))
	await wait(3.0)
	await stow("kite")
	check(sim.next_stored("kite").get("look") == null, "in the satchel it lies with the other kites")
	await bring_back("kite", Vector2i(2, 4))
	check(node("kite").get_node("kite").position.y < 1.0 and not node("kite").get_node("line").visible, "and comes out on its peg")
	await tap_thing("wind_harp", Vector3(0, 1.1, 0))
	await until(func() -> bool: return absf(node("wind_harp").get_node("strings").position.x) > 0.001, "the strings of the harp move")
	await until(func() -> bool: return node("wind_harp").get_node("strings").position.x == 0.0, "and come to rest")
	check(sim.seen("used:wind_harp"), "the harp has been used")


func ball() -> void:
	put("beach_ball", Vector2i(2, 2))
	put("drum", Vector2i(5, 3))
	await settle()
	for i in 8:
		var uid := int(thing("beach_ball").uid)
		var before := Sim.tile_of(thing("beach_ball"))
		await tap_thing("beach_ball", Vector3(0, 0.3, 0))
		await until(func() -> bool: return Sim.tile_of(thing("beach_ball")) != before, "kick %d sends the ball somewhere" % i)
		var to := Sim.tile_of(thing("beach_ball"))
		check(sim.terrace_of(to) == "terrace_1" and sim.can_place("beach_ball", to, 0, uid), "it stays in the garden, off everything else: %s" % to)
		check(maxi(absi(to.x - before.x), absi(to.y - before.y)) in [1, 2, 3], "it rolls up to three tiles: %s to %s" % [before, to])
		await until(func() -> bool: return play_set._ball.is_empty(), "it comes to rest")
		check(node("beach_ball").position.distance_to(main.home.rest_of(thing("beach_ball")).origin) < 0.01 and node("beach_ball").rotation.x == 0.0, "where it is saved")
	# Shut in on all sides, it bounces where it is.
	var tile := Sim.tile_of(thing("beach_ball"))
	sim.state.home.items = [thing("beach_ball")]
	thing("beach_ball").tile = [0, 0]
	for t: Vector2i in [Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(0, 1)]:
		put("pot", t)
	main.walker.enter(Vector2i(1, 0), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	await wait(1.0)
	await tap_thing("beach_ball", Vector3(0, 0.3, 0))
	await until(func() -> bool: return not play_set._ball.is_empty(), "a ball in a corner is still kicked")
	await until(func() -> bool: return play_set._ball.is_empty(), "and lands")
	check(Sim.tile_of(thing("beach_ball")) == Vector2i(0, 0), "where it was (%s, from %s)" % [Sim.tile_of(thing("beach_ball")), tile])


func beats() -> void:
	put("marimba", Vector2i(2, 2))
	put("drum", Vector2i(4, 4))
	main.walker.enter(Vector2i(0, 5), main.home.tile_middle, main.open_at_home)
	main.view.zoom = 0.5
	await settle()
	var models := preload("res://look/models/home/play.gd")
	var bar := func(i: int) -> Vector2: return on_screen(node("marimba").global_transform * models.bar_at(i))
	await tap_thing("marimba", models.bar_at(6))
	check(play_set.last_bar == 6, "a touch on a bar plays that bar (%d)" % play_set.last_bar)
	await until(func() -> bool: return play_set._is_beside(thing("marimba")) and not main.walker.is_walking(), "the player comes over")
	await wait(1.0)
	var stands: Vector2i = main.walker.tile
	main.view.zoom = 0.5
	await wait(1.0)
	await bring(func() -> Vector2: return bar.call(3))
	await tap_at(bar.call(2))
	check(play_set.last_bar == 2, "another touch, another bar (%d)" % play_set.last_bar)
	check((node("marimba").get_node("bar_2") as Node3D).position.y < -0.001, "and the bar dips")
	await wait(1.0)
	check(main.walker.tile == stands, "without walking round it again")
	var turned: float = main.view.turn
	var heard := {}
	var from: Vector2 = bar.call(0)
	var to: Vector2 = bar.call(7)
	touch(from, true)
	for i in 24:
		await process_frame
		slide_to(from.lerp(to, (i + 1) / 24.0), from.lerp(to, i / 24.0))
		heard[play_set.last_bar] = true
	touch(to, false)
	await process_frame
	check(heard.size() >= 7, "a finger along it plays them all: %s" % [heard.keys()])
	check(main.view.turn == turned and not main.hands.busy(), "and neither turns the view nor lifts it")
	check(main.walker.tile == stands, "nor sends anybody away")
	await wait(1.5)
	check(node("marimba").get_node("bar_4").position.y == 0.0, "all the bars come back up")
	await drag(Vector2(80, 700), Vector2(180, 700))
	check(main.view.turn != turned, "a finger on the grass still turns the view")
	await tap_thing("drum", Vector3(0, 0.60, 0))
	check(play_set.last_beat == "low", "the middle of the drum is low")
	await wait(1.0)
	var edge: Vector2 = on_screen(node("drum").global_transform * Vector3(0, 0.28, 0))
	await tap_at(edge)
	check(play_set.last_beat == "high", "its side is high")
	await until(func() -> bool: return play_set._is_beside(thing("drum")), "the player comes over to it")
	# Held for a moment, an instrument comes loose like anything else.
	await tap_thing("drum", Vector3(0, 0.60, 0))
	await wait(0.5)
	touch(on_screen(node("drum").global_transform * Vector3(0, 0.3, 0)), true)
	await until(func() -> bool: return main.hands.busy(), "a held drum is lifted")
	touch(main.hands.finger, false)
	await wait(1.0)


func tunes() -> void:
	main.sound.others = true  # Somebody's own music is on, so the gramophone has only its own little tunes.
	put("gramophone", Vector2i(2, 2))
	put("music_box", Vector2i(4, 4))
	await settle()
	var uid := int(thing("gramophone").uid)
	for i in 3:
		await tap_thing("gramophone", Vector3(0, 0.45, 0))
		await until(func() -> bool: return play_set.playing() == uid and play_set._record == i, "record %d plays" % i)
		check(main.hud.toast_text() == play_set.line("record_%d" % i), "and says what it is")
		var was: float = node("gramophone").get_node("record").rotation.y
		await wait(0.6)
		check(node("gramophone").get_node("record").rotation.y != was, "the record goes round")
	await tap_thing("gramophone", Vector3(0, 0.45, 0))
	await until(func() -> bool: return play_set.playing() == -1, "after the last one it is quiet")
	await tap_thing("gramophone", Vector3(0, 0.45, 0))
	await until(func() -> bool: return play_set.playing() == uid, "and it starts again")
	await stow("gramophone")
	check(play_set.playing() == -1, "it stops when it is put away")
	await tap_thing("music_box", Vector3(0, 0.35, 0))
	await until(func() -> bool: return play_set.playing() == int(thing("music_box").uid), "the music box plays")
	var turned: float = node("music_box").get_node("crab").rotation.y
	await wait(1.0)
	check(node("music_box").get_node("crab").rotation.y != turned, "and the crab turns")
	await until(func() -> bool: return play_set.playing() == -1, "until it has run down", 40.0)
	await fuller()
	for piece: Dictionary in play_set.RECORDS + [play_set.WOUND]:
		check(piece.tune.split("|").size() == piece.under.size(), "every bar of a record has something under it")
		for b: String in piece.tune.split("|"):
			var beats_in := 0
			for word: String in b.split(" "):
				beats_in += word.get_slice(":", 1).to_int()
			check(beats_in == piece.bar, "a bar of %d has %d beats: %s" % [piece.bar, beats_in, b])


## The same with more sound in the game: the gramophone plays its music, and each instrument has a voice of its own.
func fuller() -> void:
	var usual: Sound = main.sound
	main.sound.others = false
	var more := Fuller.new()
	root.add_child(more)
	main.sound = more
	await bring_back("gramophone", Vector2i(2, 2))
	var uid := int(thing("gramophone").uid)
	for i in 3:
		await tap_thing("gramophone", Vector3(0, 0.45, 0))
		await until(func() -> bool: return more.asked.count("next_tune") == i + 1 and play_set.playing() == uid, "the gramophone plays the game's own music")
	await until(func() -> bool: return main.hud.toast_text() == "Salt and Butter.", "and says its name")
	await tap_thing("gramophone", Vector3(0, 0.45, 0))
	await until(func() -> bool: return play_set.playing() == -1 and not more.going, "then it is quiet")
	await tap_thing("gramophone", Vector3(0, 0.45, 0))
	await until(func() -> bool: return more.going, "it starts again")
	more.going = false
	await until(func() -> bool: return play_set.playing() == -1, "a piece that ends by itself stops the record")
	await tap_thing("music_box", Vector3(0, 0.35, 0))
	await until(func() -> bool: return "music_box" in more.asked, "the music box has a voice of its own", 20.0)
	await stow("music_box")
	main.sound = usual
	more.queue_free()


func bubbles() -> void:
	put("bubble_bowl", Vector2i(2, 3))
	await settle()
	await tap_thing("bubble_bowl", Vector3(0, 0.33, 0))
	await until(func() -> bool: return play_set.bubbles_in_the_air() >= 5, "bubbles go up")
	await tap_thing("bubble_bowl", Vector3(0, 0.33, 0))
	await wait(1.5)
	check(play_set._bubbles.size() <= 12, "never more than a dozen")
	await recentre()
	await tap_thing("bubble_bowl", Vector3(0, 0.33, 0))
	await wait(3.0)
	var there: Array = play_set._bubbles.filter(func(b: Dictionary) -> bool: return b.pop == 0.0 and b.age > 0.0 and in_view(on_screen(b.node.global_position)))
	check(not there.is_empty(), "some of them can be reached")
	if not there.is_empty():
		var stands: Vector2i = main.walker.tile
		var popped := func() -> int: return play_set._bubbles.filter(func(b: Dictionary) -> bool: return b.pop > 0.0 and b.age <= b.life).size()  # Not those whose time was up.
		var before: int = popped.call()
		await tap_at(on_screen(there[-1].node.global_position))
		check(popped.call() == before + 1, "a touch pops one")
		await wait(0.3)
		check(main.walker.tile == stands and not main.walker.is_walking(), "and does nothing else")
	await stow("bubble_bowl")
	await until(func() -> bool: return play_set._bubbles.is_empty(), "the rest go by themselves", 30.0)


func sand() -> void:
	put("sandpit", Vector2i(2, 2))
	put("crab_slide", Vector2i(0, 5))
	await settle()
	for what in 4:
		for i in 4:
			await tap_thing("sandpit", Vector3(0, 0.25, 0))
			await until(func() -> bool: return int(HomeSet.own(thing("sandpit"), "scoops", 0)) == i + 1, "scoop %d of the %d. thing" % [i + 1, what + 1])
			await wait(0.7)
		if what == 0:
			check(main.hud.toast_text() == play_set.line("sand_0"), "a castle, and it is said so")
			await picture("castle")
			await stow("sandpit")
			await bring_back("sandpit", Vector2i(2, 2))
			check(int(HomeSet.own(thing("sandpit"), "scoops", 0)) == 4, "a castle comes along in the satchel")
		await tap_thing("sandpit", Vector3(0, 0.25, 0))
		await until(func() -> bool: return int(HomeSet.own(thing("sandpit"), "scoops", 0)) == 0, "it is patted flat")
		await wait(0.7)
		check(int(HomeSet.own(thing("sandpit"), "builds", 0)) == (what + 1) % 3, "and something else comes next")
	await tap_thing("crab_slide", Vector3(-0.6, 0.45, 0))
	await until(func() -> bool: return main.hud.toast_text() == play_set.line("slide"), "the slide has something said about it")


func telescope() -> void:
	put("telescope", Vector2i(3, 3))
	put("wind_harp", Vector2i(3, 4))
	await settle()
	var seen := {}
	for light: String in ["day", "night"]:
		main.light_override = light
		for i in 5:
			await tap_thing("telescope", Vector3(0, 1.15, 0))
			await until(func() -> bool: return play_set.looking_at() != "", "a look through the telescope")
			var sight: String = play_set.looking_at()
			seen[sight] = true
			check(main.hud.toast_text() == play_set.line("look_" + sight) and main.hud.toast_text() != "", "and it says what is there: %s" % sight)
			await wait(1.8)
			if Landmarks.nodes.has(sight):
				var p := on_screen(Landmarks.point(sight, Landmarks.TOP[sight] * 0.45))
				check(p.distance_to(Vector2(195, 388)) < 60.0, "%s is in the middle of it: %s" % [sight, p])
			await picture("spy_" + sight + "_" + light)
			if i == 1:
				await until(func() -> bool: return play_set.looking_at() == "", "left alone it comes back by itself")
			else:
				await tap_at(Vector2(195, 380))
			await until(func() -> bool: return play_set._glass.is_empty() and main.view.shot == "home" and main.person.visible, "a touch comes home")
			check(main.home.things.values().all(func(n: Node3D) -> bool: return n.visible), "to a home with everything in it")
			await wait(0.8)
	main.light_override = ""
	check(seen.size() >= 3 and seen.has("stars"), "there are different things to see: %s" % [seen.keys()])
	Berg.arrive(sim, main.clock.now())
	main.chill.place()
	await wait(0.5)
	await tap_thing("telescope", Vector3(0, 1.15, 0))
	await until(func() -> bool: return play_set.looking_at() == "berg", "an iceberg comes first")
	await wait(1.5)
	await picture("spy_berg")
	# Something else taking over while somebody is looking puts everything back.
	main.hud.open_talk("", ["Hello."], main.hud.close)
	await until(func() -> bool: return play_set._glass.is_empty() and main.person.visible and main.view.shot == "home", "a page of words ends it")
	main.hud.close()
	await wait(1.0)


## Closing and opening the game again.
func saved() -> void:
	put("beach_ball", Vector2i(2, 2))
	put("sandpit", Vector2i(3, 0))
	put("kite", Vector2i(1, 4))
	await settle()
	for id: String in ["sandpit", "kite", "beach_ball"]:
		await tap_thing(id, Vector3(0, 0.3, 0))
		await wait(3.0)
	var at := Sim.tile_of(thing("beach_ball"))
	main.save()
	main.swap_home(0.0)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens again")
	await wait(1.0)
	check(Sim.tile_of(thing("beach_ball")) == at and at != Vector2i(2, 2), "the ball lies where it rolled")
	check(int(HomeSet.own(thing("sandpit"), "scoops", 0)) == 1, "the sand is as it was")
	check(node("kite").get_node("kite").position.y > 3.0, "the kite is still up")
