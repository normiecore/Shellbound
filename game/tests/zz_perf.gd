extends "res://tests/together_test.gd"
class Pacer extends Node:
	var phones := {}
	var worst := {}
	var all := {}
	var frame := 0.0
	var last := 0
	func reset() -> void:
		worst.clear(); all.clear(); last = 0
	func _process(dt: float) -> void:
		var t := Time.get_ticks_usec()
		if last: note("frame", (t - last) / 1000.0)
		last = t
		for who: String in phones:
			var m: Node = phones[who].main
			m.set_process(false)
			var a := Time.get_ticks_usec()
			m._process(dt)
			note(who, (Time.get_ticks_usec() - a) / 1000.0)
	func note(what: String, ms: float) -> void:
		all.get_or_add(what, []).append(ms)
	func tell(what: String) -> void:
		for k: String in all:
			var l: Array = all[k].duplicate(); l.sort()
			print("%-26s %-6s n %d  median %.1f  p95 %.1f  worst %s" % [what, k, l.size(), l[l.size() / 2], l[int(l.size() * 0.95)], l.slice(-4).map(func(x: float) -> String: return "%.0f" % x)])
		reset()
var pacer := Pacer.new()
func _initialize() -> void:
	await set_up(["ann", "ben"])
	fill("ann", int(OS.get_environment("MANY")) if OS.has_environment("MANY") else 0)
	pacer.phones = phones
	root.add_child(pacer)
	Engine.time_scale = 1.0
	await wait(3.0)
	pacer.reset()
	await wait(3.0)
	pacer.tell("before")
	var st: Dictionary = phones.ann.sim.state
	bench("for_friends", func() -> void: Friends.for_friends(st))
	var slim := Friends.for_friends(st)
	bench("pack", func() -> void: Party.pack(slim))
	var text := Party.pack(slim)
	print("size ", text.length())
	bench("unpack", func() -> void: Party.unpack(text))
	var got := Party.unpack(text)
	bench("tidy_home", func() -> void: Visits.tidy_home(got, phones.ben.sim))
	var mir := Mirror.new()
	bench("mirror", func() -> void: mir.changes(st))
	bench("copy_of", func() -> void: Visits.copy_of(phones.ann.sim))
	bench("refresh", func() -> void: phones.ann.main.home.refresh())
	bench("save", func() -> void: phones.ann.main.save())
	for who: String in phones: phones[who].sim.state.friends.name = "n_fern"
	var a: Together = phones.ann.main.together
	a._host_now()
	await until(func() -> bool: return a.hosting(), "open")
	a.door.share()
	pacer.reset()
	for round in 3:
		var t0 := Time.get_ticks_msec()
		phones.ben.main.together.visit(a.door.code)
		await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "there")
		print("joined in ", Time.get_ticks_msec() - t0, " ms")
		pacer.tell("joining")
		await wait(4.0)
		pacer.tell("visiting")
		phones.ben.main.together.go_home()
		await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "home")
		pacer.tell("leaving")
		await wait(2.0)
		print("nodes %d objects %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
		pacer.reset()
	finish("perf")
func bench(what: String, f: Callable) -> void:
	var best := INF
	for i in 3:
		var t := Time.get_ticks_usec(); f.call(); best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
	print("  %-12s %.1f ms" % [what, best])
func fill(who: String, many: int) -> void:
	var sim: Sim = phones[who].sim
	var h: Dictionary = sim.state.home
	h.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	h.items = []; h.plants = []
	var ids: Array = sim.content.objects.keys().filter(func(i: String) -> bool: return i not in ["path","rug","steps"])
	ids.append_array(["pot", "pot", "pot","pot","pot","pot","pot","pot","pot","pot","pot","pot"])
	var n := 0
	for l: String in h.terraces:
		var r: Rect2i = Content.TERRACE_RECTS[l]
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var t := Vector2i(x, y)
				for k in ids.size():
					var id: String = ids[(n + k) % ids.size()]
					if sim.can_place(id, t, 0):
						h.items.append({"id": id, "uid": sim._uid(), "tile": [x, y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": 1766400000.0, "placed_at": "long_sand", "memory": null})
						if id == "parcel": h.items[-1].merge({"gift": {"kind": "gift", "id": "ginger"}, "from": "n_wren"})
						if id == "pot":
							var p: Dictionary = sim._add_plant(sim.content.plants.keys()[n % 18], t, "long_sand", 1766400000.0)
							p.stage = n % 4
						n += 1
						break
				if sim.can_place("path", t, 0) or true:
					h.items.append({"id": "path", "uid": sim._uid(), "tile": [x, y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": 1766400000.0, "placed_at": "long_sand", "memory": null})
	while h.items.size() < many:
		h.items.append(h.items[randi() % 100].duplicate())
		h.items[-1].uid = sim._uid()
	for i in 3000: sim.state.events.append({"t": 1766400000.0, "type": "place", "id": "long_sand"})
	for id: String in sim.content.creatures: sim.state.creatures[id] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	for l: String in ["terrace_2", "terrace_3"]: phones[who].main.home.open_terrace(l)
	var kinds: Array = sim.crabs.kinds.keys()
	sim.crabs.data.mine.clear()
	for i in 6: sim.crabs.data.mine.append({"uid": i + 1, "kind": kinds[i], "glaze": 0, "name": "Private", "age": "grand", "shell": "smooth", "shared": 4, "out": true, "ready_utc": null, "for_uid": -1, "extra_day": "", "last_day": "", "met_utc": 0.0, "met_at": "long_sand"})
	phones[who].main.home.refresh()
	phones[who].main.home.show_animals()
	print("%d items %d plants" % [h.items.size(), h.plants.size()])
