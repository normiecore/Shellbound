extends "res://tests/pastime_kit.gd"
## What goes by while somebody rests, the giant crab's bubbles, and a twig on the fire.
##   scripts/test.py passing
## Pictures: godot --path game --fixed-fps 30 -s res://tests/passing_test.gd -- FOLDER KIND_LIGHT[_SECONDS[_PLACE[_VIEW]]],...
## such as bottle_day_6, bubbles_dusk_14_seat, hearth_night_2_fire, or "film".

var kinds: Pastime
var fire: Pastime


func play() -> void:
	kinds = pastime("passing")
	fire = pastime("hearth")
	if pictures != "":
		await _pictures()
		return
	await _by_the_fire()
	await _each_kind()
	await _bubbles()
	await _awake()
	await _less_movement()
	await _twenty_minutes()
	await _other_homes()


## Sits down on something and settles at once.
func rest(id := "bench") -> void:
	main.quiet.wake(false)
	main.pastimes.leave()
	main.set_mode(main.Mode.HOME)
	var items: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)
	if not items.is_empty():
		main.uses.sit(items[0])
	await quickly(func() -> bool: return main.walker.is_seated() and not main.walker.is_walking(), "sitting down on the %s" % id)
	await settle()


func settle() -> void:
	main.hud.hush()
	if not main.quiet.resting():
		main.quiet._settle()
	main.quiet._for = maxf(main.quiet._for, 25.0)
	main.travel.untouched = 30.0
	await process_frame


func fire_ring(lit := true) -> Dictionary:
	var ring: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "fire_ring")[0]
	if sim.is_on(ring) != lit:
		sim.switch(ring)
		main.home.refresh()
	return ring


## Looks for a view that has a place for this, the way another would come along by itself.
func call_up(kind: String) -> bool:
	var place: String = main.quiet._place()
	for i in 120:
		if kinds.passing(kind):
			return true
		var view: Dictionary = main.quiet.views.make(["person", "crab", "sky", "water", "person", "low"][i % (6 if place == "shore" else 5)])
		if not view.is_empty():
			main.quiet._show(view, true)
			main.quiet._left = 60.0
			await process_frame
			await process_frame
	return false


# --- The test ---------------------------------------------------------------------------------------------------------


func _by_the_fire() -> void:
	sim.state.places.washing_cove = sim.state.places.get("washing_cove", {})
	sim.state.places.washing_cove.visits = 1
	fire_ring(false)
	await rest("flat_stone")
	await wait(1.5)
	check(fire._spot == null, "a cold fire has nothing to toss a twig in")
	var ring := fire_ring()
	await wait(3.0)
	check(is_instance_valid(fire._spot), "a lit fire comes alive beside someone resting")
	var at := on_screen(main.home.things[int(ring.uid)].global_position + Vector3(0, 0.4, 0))
	if not Rect2(10, 10, 370, 824).has_point(at):
		main.quiet._show({"at": main.home.things[int(ring.uid)].global_position + Vector3(0, 0.5, 0), "yaw": 0.4, "pitch": 0.3, "distance": 8.0, "fov": 46.0, "lift": 0.5}, true)
		await wait(0.4)
		at = on_screen(main.home.things[int(ring.uid)].global_position + Vector3(0, 0.4, 0))
	await tap_at(at)
	await wait(0.3)
	check(fire._twig.size() == 2 and main.quiet.resting(), "a touch tosses in a twig and wakes nobody")
	await wait(2.0)
	check(fire._tall > 0.9 and fire._spark.size() > 2, "it stands taller and embers climb (%.2f, %d)" % [fire._tall, fire._spark.size()])
	light("night")
	await wait(1.0)
	var glow: Array[Vector4] = main._lamps()
	check(glow.any(func(l: Vector4) -> bool: return l.w > 0.75 and l.w < 1.0), "its light reaches further")
	await wait(50.0)
	check(fire._tall < 0.1 and main.quiet.resting(), "looking away for a while leaves an ordinary fire (%.2f)" % fire._tall)
	fire._sea_wood = 0.0
	await wait(5.0)
	check(fire._salt > 0.9, "driftwood from the sea burns blue")
	fire.toss()
	await wait(0.2)
	main.quiet.wake(false)
	await wait(6.0)
	check(fire._spot == null, "nothing of it is left once they get up")
	light("day")


func _each_kind() -> void:
	fire_ring(false)
	await rest()
	await wait(4.0)
	kinds._wait = 9999.0
	kinds._blow = 9999.0
	for kind: String in kinds.ALL:
		light("night" if kind in ["lanterns", "star", "jellies"] else ("dusk" if kind == "sparkle" else "day"))
		await wait(3.0)
		kinds.clear()
		main.quiet._for = 0.0  # Long before the first fireflies.
		await wait(4.0)
		var before := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var came := await call_up(kind)
		check(came, "%s has a place in some view" % kind)
		if not came:
			continue
		check(kind in kinds.going(), "%s goes by" % kind)
		kinds._now[0].more = 9
		var most := Vector2i.ZERO
		var left := 160.0
		while kinds.going().size() and left > 0.0:
			var now: Vector2i = kinds.cost()
			main.quiet._for = 0.0
			most = Vector2i(maxi(most.x, now.x), maxi(most.y, now.y))
			left -= root.get_process_delta_time()
			await process_frame
		check(left > 0.0, "%s comes to an end" % kind)
		await wait(4.0)
		check(most.x <= 3 and most.y <= 4000, "%s costs %s" % [kind, most])
		print("%s: %d draws, %d triangles at most" % [kind, most.x, most.y])
		check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= before, "%s leaves nothing behind (%d nodes, %d before)" % [kind, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), before])


func bubble_in_sight() -> Dictionary:
	for p: Dictionary in kinds._now:
		if p.kind == "bubbles":
			for b: Dictionary in p.bubbles:
				if b.gone < 0.0 and p.t > b.born + 2.0 and not main.view.is_position_behind(b.at) and Rect2(20, 60, 350, 700).has_point(on_screen(b.at)):
					return b
	return {}


func _bubbles() -> void:
	await rest()
	kinds.clear()
	check(await call_up("bubbles"), "the crab blows bubbles")
	for i in 2:
		# Where the crab blows them is up to the view, and the rest of a chain can drift past its edge. Then another is blown.
		for chain in 3:
			await quickly(func() -> bool: return not bubble_in_sight().is_empty() or "bubbles" not in kinds.going(), "a chain of bubbles goes by")
			if not bubble_in_sight().is_empty():
				break
			await settle()
			await call_up("bubbles")
		await until(func() -> bool: return not bubble_in_sight().is_empty(), "a bubble comes by", 40.0)
		var one := bubble_in_sight()
		if one.is_empty():
			return
		await settle()
		await tap_at(on_screen(one.at))
		await process_frame
		check(kinds._row >= 1 and kinds._drop.size() > 0 and main.quiet.resting(), "a touch pops it and wakes nobody")
	# A touch on nothing is still what wakes everyone.
	kinds.clear()
	await settle()
	await tap_at(Vector2(30, 60))
	check(not main.quiet.resting(), "a touch on the sky wakes them")


## Bubbles still in the air when somebody gets up can be popped as well.
func _awake() -> void:
	await rest()
	await call_up("bubbles")
	main.quiet.wake(false)
	main.view.cut()
	await until(func() -> bool:
		main.travel.touched()  # Or they would only settle down again.
		return not bubble_in_sight().is_empty(), "a bubble comes by someone who is up", 40.0)
	check(not main.quiet.resting(), "they are up")
	var b := bubble_in_sight()
	if b.is_empty():
		return
	check(kinds.tap_home(on_screen(b.at), Vector3.ZERO, Vector3.ZERO), "and it pops")
	await wait(35.0)
	check(kinds.going().is_empty(), "the rest burst by themselves")


func _less_movement() -> void:
	sim.state.options.still = true
	main.apply_wishes()
	await rest()
	await call_up("bubbles")
	kinds._wait = 9999.0
	await wait(9.0)
	var many: MultiMesh = kinds._now[0].nodes[0].multimesh
	check(many.get_instance_custom_data(0).g == 0.0, "with less movement bubbles do not wobble")
	for i in 40:
		check(kinds._pick() not in kinds.FLIGHTS, "nor does anything fly past close by")
	sim.state.options.still = false
	main.apply_wishes()
	kinds.clear()


## Somebody has fallen asleep in front of the news.
func _twenty_minutes() -> void:
	kinds.begin()
	fire_ring()
	light("day")
	await rest("flat_stone")
	Engine.time_scale = 15.0
	await wait(3.0)
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var t := 0.0
	var empty := 0.0
	var longest := 0.0
	var most := 0
	var cost := Vector2i.ZERO
	var words := false
	var came := {}
	var before: float = main._time
	var hours := ["day", "dusk", "night", "dawn"]
	while t < 1200.0:
		light(hours[int(t / 300.0)])
		main.travel.untouched = maxf(main.travel.untouched, 40.0)
		await process_frame
		var dt: float = main._time - before
		before = main._time
		t += dt
		var now: Array[String] = kinds.going()
		empty = empty + dt if now.is_empty() else 0.0
		longest = maxf(longest, empty)
		most = maxi(most, now.size())
		var c: Vector2i = kinds.cost() + fire.cost()
		cost = Vector2i(maxi(cost.x, c.x), maxi(cost.y, c.y))
		words = words or main.hud.toast_text() != "" or main.hud.is_open()
		for kind in now:
			came[kind] = int(came.get(kind, 0)) + 1
		if not main.quiet.resting():
			check(false, "they rest on (after %d s)" % t)
			break
	print("Twenty minutes: %s, %.0f s at most with nothing, at most %d draws and %d triangles" % [came.keys(), longest, cost.x, cost.y])
	check(longest < 90.0, "something goes by in every 90 seconds (%.0f s without)" % longest)
	check(most <= 2, "never more than two at once (%d)" % most)
	check(cost.x <= 8 and cost.y <= 6000, "never more than 8 draws and 6000 triangles (%s)" % cost)
	check(not words, "words stay away")
	check(came.size() >= 7, "it is not always the same (%s)" % [came.keys()])
	Engine.time_scale = 5.0
	light("day")
	kinds.clear()
	kinds._wait = 9999.0
	kinds._blow = 9999.0
	await wait(12.0)
	check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 12, "nothing is left behind (%d nodes, %d before)" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes])


func _other_homes() -> void:
	await rest()
	await call_up("bottle")
	if kinds.going().has("bottle"):
		kinds._open_bottle(kinds._now[0])
		await wait(3.0)
		check(kinds._now[0].has("sheet"), "a touched bottle shows its drawing")
		main.pastimes.named("stars").begin()
		main.pastimes.start(main.pastimes.named("stars"))
		await wait(1.0)
		check(kinds._now[0].get("closing", 1.0) > 0.0, "the drawing goes when something else begins")
		var gone: float = kinds._now[0].get("closing", 9.0)
		kinds._open_bottle(kinds._now[0])
		await wait(0.2)
		check(kinds._now[0].get("closing", 9.0) >= gone, "and another touch doesn't open it again")
		await wait(3.0)
		check(not kinds._now[0].has("sheet"), "the drawing is gone")
		main.pastimes.leave()
		await through_file()
		check(kinds.going().is_empty(), "opening the home again starts with a clear sky")
		check(int(kinds.kept().drawing) >= 1, "the next bottle holds another drawing")
	sim.state.erase("quiet")  # A home from before any of this.
	main.pastimes.begin()
	await rest()
	check(await call_up("petals") or await call_up("sail"), "an old home has it all too")
	kinds.ended()
	kinds.clear()


# --- Pictures ---------------------------------------------------------------------------------------------------------


func _pictures() -> void:
	sim.state.places.washing_cove = sim.state.places.get("washing_cove", {})
	sim.state.places.washing_cove.visits = 1
	Engine.time_scale = 1.0
	for name in only:
		if name == "film":
			await _evening()
			continue
		var parts := name.split("_")
		var kind := parts[0]
		light(parts[1] if parts.size() > 1 else "day")
		var after := float(parts[2]) if parts.size() > 2 else 6.0
		var where := parts[3] if parts.size() > 3 else "seat"
		kinds.clear()
		kinds._wait = 9999.0
		kinds._blow = 9999.0
		RenderingServer.render_loop_enabled = false
		if where == "fire":
			fire_ring()
			await rest("flat_stone")
		else:
			await rest()
		if parts.size() > 4:
			var view: Dictionary = main.quiet.views.make(parts[4])
			if not view.is_empty():
				main.quiet._show(view, true)
		main.quiet._left = 999.0
		main.quiet._check = 999.0
		main.quiet.words_gone = 1.0
		main.view.pace = 30.0
		for i in 40:
			await process_frame
		if where == "fire":
			var ring := fire_ring()
			main.quiet._show({"at": main.home.things[int(ring.uid)].global_position + Vector3(0, 0.45, 0), "yaw": 1.25, "pitch": 0.24, "distance": 5.2, "fov": 46.0, "lift": 0.35, "far": true}, true)
			main.quiet._left = 999.0
			main.quiet._check = 999.0
			await wait(2.0)
		var came := true
		if kind == "hearth":
			fire.toss()
			if parts.size() > 4:
				fire._salt_for = 60.0
		elif kind == "flies":
			main.quiet._for = 400.0
		elif kind == "letter":
			came = await call_up("bottle")
			if came:
				await wait(3.0)
				kinds._open_bottle(kinds._now[0])
		elif kind != "none":
			came = await call_up(kind)
		if not came:
			print("%s: no place for it" % name)
			RenderingServer.render_loop_enabled = true
			continue
		main.quiet._left = 999.0
		main.quiet._check = 999.0
		await wait(after)
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		await picture(name)
		print("%s: of mine %s, view %s" % [name, kinds.cost() + fire.cost(), main.quiet._view.get("id", "")])


## A thumb at dusk: two bubbles, a twig on the fire, and one bubble more.
func _evening() -> void:
	light("dusk")
	kinds.clear()
	kinds._wait = 9999.0
	kinds._blow = 9999.0
	RenderingServer.render_loop_enabled = false
	var ring := fire_ring()
	await rest("flat_stone")
	var hearth: Node3D = main.home.things[int(ring.uid)]
	main.quiet._show({"at": func() -> Vector3: return hearth.global_position.lerp(main.person.global_position, 0.45) + Vector3(0, 0.9, 0), "yaw": 1.25, "pitch": 0.17, "distance": 7.4, "fov": 46.0, "lift": 1.5, "far": true}, true)
	main.quiet.words_gone = 1.0
	main.view.pace = 30.0
	main.quiet._left = 999.0
	main.quiet._check = 999.0
	main.quiet._for = 60.0
	await wait(3.0)
	for i in 60:
		kinds.clear()
		kinds.passing("bubbles")
		if kinds._now[0].bubbles.size() >= 7:
			break
	fire._settle = 99.0
	fire._sea_wood = 999.0
	await wait(9.5)
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	film("film")
	await wait(1.6)
	await _thumb_pops()
	await wait(1.2)
	await _thumb_pops()
	await wait(1.3)
	await _thumb(on_screen(hearth.global_position + Vector3(0, 0.45, 0)))
	await wait(4.0)
	await _thumb_pops()
	await wait(2.6)
	cut()
	await picture("film_end")


func _thumb_pops() -> void:
	var b := bubble_in_sight()
	if not b.is_empty():
		await _thumb(on_screen(b.at))


## A round mark where the thumb touches, for whoever watches the film.
func _thumb(at: Vector2) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var mark := Control.new()
	layer.add_child(mark)
	mark.position = at
	mark.draw.connect(func() -> void:
		mark.draw_circle(Vector2.ZERO, 23.0, Color(1, 1, 1, 0.45), true, -1.0, true)
		mark.draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 40, Color(1, 1, 1, 0.95), 2.5, true))
	mark.scale = Vector2.ONE * 1.5
	mark.modulate.a = 0.0
	var t := mark.create_tween()
	t.tween_property(mark, "modulate:a", 1.0, 0.14)
	t.parallel().tween_property(mark, "scale", Vector2.ONE, 0.14)
	await wait(0.16)
	await tap_at(at)
	var gone := mark.create_tween()
	gone.tween_property(mark, "modulate:a", 0.0, 0.3)
	gone.tween_callback(layer.queue_free)
