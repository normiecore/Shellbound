extends "res://tests/meet_anytime_test.gd"
## Ann is at home and her phone is interrupted at every moment of a visit. Afterwards her home is hers to use, whoever she
## sees is there, and the next visit works.
##   scripts/test.py break_host


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await _befriend()
	if not OS.has_environment("WHERE") and not OS.has_environment("HOW"):
		await play([frozen_present])
		finish("Break host test")
		return
	var all := {"alone": alone, "knocking": knocking, "arriving": arriving, "garden": garden, "beach": beach_now, "way_down": way_down, "build": building_now, "bed": in_bed, "satchel": satchel_now,
		"talking": talking, "seat": on_the_seat, "page": page_open, "room": room_now, "getting_up": getting_up}
	var where := OS.get_environment("WHERE").split(",", false)
	var how := OS.get_environment("HOW").split(",", false)
	for w: String in all if where.is_empty() else where:
		for h: String in ["half", "call_long"] if how.is_empty() else how:
			await _one(w, all[w], h)
	finish("Break host test")


func where_is(what: String, otherwise: String) -> String:
	return OS.get_environment(what) if OS.has_environment(what) else otherwise


func _all_ginger() -> int:
	var n := 0
	for who: String in phones:
		n += int(phones[who].sim.state.bag.gifts.get("ginger", 0)) + phones[who].sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size()
	return n


## Somebody rings Ann, and the game stands still under the call without having been put away. Ben gives her something
## meanwhile, hears nothing, and has it back.
func frozen_present() -> void:
	near("ben").go(pal("ben"))
	await _see_each_other("before the call")
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	var before := _all_ginger()
	_hold_still(true)
	phones.ben.main.together._give("ann", {"kind": "gift", "id": "ginger"}, {"why": "parcel", "tile": [3, 3]}, true)
	await until(func() -> bool: return party("ben") == null, "Ben has given up on her", 60.0)
	check(int(phones.ben.sim.state.bag.gifts.ginger) == 3, "and has his ginger back")
	await wait(20.0)
	phones.ann.main.clock.skipped += 120.0
	_hold_still(false)
	await wait(1.0)
	check(_all_ginger() == before, "there is no more of it than there was: %d, not %d" % [_all_ginger(), before])
	await _see_each_other("after the call")
	await wait(3.0)
	check(_all_ginger() == before, "nor later: %d, not %d" % [_all_ginger(), before])
	await _ben_goes()
	await until(func() -> bool: return party("ann") == null, "Ann is alone", 60.0)


func _hold_still(on: bool) -> void:
	var main: Node = phones.ann.main
	if on:
		main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		wire.asleep["ann"] = true
		main.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		wire.asleep.erase("ann")
		main.process_mode = Node.PROCESS_MODE_INHERIT
		main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)


func _befriend() -> void:
	await inviting()
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await use("ben", shared())
	await until(func() -> bool: return button("ben", "Visit") != null, "he is in", 40.0)
	await press("ben", "Later")
	await quiet("ben")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return away("ben").on() and int(pal("ben").sent) == int(pal("ben").n), "Ben has been by", 60.0)
	await round_of("ann")
	await until(func() -> bool: return Visits.friends(phones.ann.sim).size() == 1, "Ann has a friend", 60.0)
	await _ben_goes()
	await until(func() -> bool: return party("ann") == null, "and is alone", 60.0)
	put("hut")
	await quiet("ann")
	await quiet("ben")


func _one(where: String, get_there: Callable, how: String) -> void:
	var before := failures.size()
	var t := wire.time
	await _comes(where not in ["alone", "knocking", "arriving", "room"], where)
	await get_there.call()
	var things: Array = _things()
	await _interrupt(how)
	await _after(where + ", " + how, where in ["alone"])
	check(_things() == things, "%s, %s: nothing is lost or doubled" % [where, how])
	if _things() != things:
		print("        was %s, is %s, now %s" % [things, _things(), phones.ann.sim.state.home.items.map(func(i: Dictionary) -> String: return i.id)])
	print("%s %s, %s (%d s)" % ["ok     " if failures.size() == before else "FAILED ", where, how, wire.time - t])
	for f in failures.slice(before):
		print("        " + f)
	if failures.size() > before:  # Start clean.
		await _ben_goes()


func _things() -> Array:
	return Rooms.garden(phones.ann.sim).items.map(func(i: Dictionary) -> int: return int(i.uid))  # Also from inside a room.


func _comes(all_the_way: bool, where: String) -> void:
	if where != "alone":
		near("ben").go(pal("ben"))
	if all_the_way:
		await _see_each_other("before " + where)
		await wait(1.0)


func _see_each_other(what: String) -> void:
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), what + ": they see each other", 120.0)


func _ben_goes() -> void:
	var ben: Node = phones.ben.main
	if away("ben").on():
		ben.together.go_home()
	await until(func() -> bool: return ben.mode == ben.Mode.HOME and not ben.together._turning, "Ben is at home", 60.0)


# --- Where Ann is -------------------------------------------------------------------------------------------------


func alone() -> void:
	await wait(3.0)


func knocking() -> void:
	await until(func() -> bool: return phones.ann.main.together._knocks.has("ben"), "Ben is by her door", 120.0)


func arriving() -> void:
	await until(func() -> bool: return party("ann") != null, "Ann's phone lets him in", 120.0)


func garden() -> void:
	await wait(1.0)


func beach_now() -> void:
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.shore != null and phones.ann.main.mode == phones.ann.main.Mode.SHORE, "Ann is on her beach", 40.0)


func way_down() -> void:
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.MOVING, "Ann is on her way down", 40.0)


func building_now() -> void:
	await quiet("ann")
	phones.ann.main.build.open()
	check(phones.ann.main.build.on, "Ann is in Build")


func in_bed() -> void:
	await quiet("ann")
	phones.ann.main.walker.take_seat(Transform3D(Basis(), phones.ann.main.person.position), "lie")
	await wait(1.0)


func getting_up() -> void:
	phones.ann.main._get_up("dawn")
	await wait(0.2)


func satchel_now() -> void:
	await quiet("ann")
	await open_satchel("ann")


func talking() -> void:
	await quiet("ann")
	phones.ann.main.residents.talk(Residents.LINE[0])
	await wait(0.5)


func on_the_seat() -> void:
	phones.ann.main.travel.go()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.PROW, "Ann sits in front", 40.0)


func page_open() -> void:
	await friends_page("ann")


func room_now() -> void:
	await quiet("ann")
	check(phones.ann.main.rooms.enter(_hut()), "Ann goes in")
	await until(func() -> bool: return phones.ann.main.rooms.on() and phones.ann.main.mode == phones.ann.main.Mode.HOME, "and is in the room")
	await until(func() -> bool: return phones.ann.main.together._knocks.has("ben"), "Ben is by her door", 120.0)
	await wait(5.0)


func _hut() -> Dictionary:
	return phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "hut")[0]


# --- What happens to her phone ------------------------------------------------------------------------------------


## `call`: another app is in front of the game, which stands still without having been put away. On an iPhone nothing is
## drawn and no frame is counted then, but Apple goes on hearing the others.
func _interrupt(how: String) -> void:
	var main: Node = phones.ann.main
	match how:
		"glance": await _nap(5.0, 5.0, false, true)
		"lock": await _nap(8.0, 8.0, true, true)
		"half": await _nap(30.0, 30.0, true, true)
		"3min": await _nap(180.0, 45.0, true, true)
		"10min": await _nap(600.0, 45.0, true, true)
		"5h": await _nap(18000.0, 45.0, true, true)
		"silent": await _nap(600.0, 45.0, false, true)
		"call": await _nap(10.0, 10.0, false, false)
		"call_long": await _nap(180.0, 45.0, false, false)
		"restart":
			main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
			main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
			await _reopen("ann")


func _nap(seconds: float, played: float, dropped: bool, paused: bool) -> void:
	var main: Node = phones.ann.main
	var before: float = main.clock.now()
	main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if paused:
		main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	wire.asleep["ann"] = true
	main.process_mode = Node.PROCESS_MODE_DISABLED
	if dropped:
		wire.drop("ann")
	await wait(played)
	for p: Phone in phones.values():
		p.main.clock.skipped += seconds - minf(seconds, main.clock.now() - before) if p.who != "ann" else 0.0
	main.clock.skipped += seconds - minf(seconds, main.clock.now() - before)
	wire.asleep.erase("ann")
	main.process_mode = Node.PROCESS_MODE_INHERIT
	main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)  # Godot says this one first.
	if paused:
		main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)


## The same phone and the same file, with the game started afresh. Apple tells the others.
func _reopen(who: String) -> void:
	var p: Phone = phones[who]
	var skipped: float = p.main.clock.skipped
	p.main.queue_free()
	p.main = null
	wire.leave(who)
	wire.on_way = wire.on_way.filter(func(m: Array) -> bool: return m[1] != who)
	await process_frame
	await process_frame
	p.main = (load("res://main.tscn") as PackedScene).instantiate()
	p.main.save_file = SaveFile.new(p.path)
	p.apple = new_apple()
	p.apple.who = who
	p.apple.wire = wire
	wire.links[who] = p.apple
	p.main.backup.apple = p.apple
	p.view.add_child(p.main)
	p.main.clock.skipped = skipped
	await until(func() -> bool: return p.main.mode == p.main.Mode.HOME, who + "'s home opens")
	show_screen(p, false)
	p.main.hud.close()


# --- And afterwards -----------------------------------------------------------------------------------------------


func _after(what: String, was_alone: bool) -> void:
	var ann: Node = phones.ann.main
	await wait(2.0)
	if ann.rooms.on():
		await ann.rooms.leave()
	ann.ashore.leave_now()
	ann.travel.leave()
	ann.hud.cloth.open = false
	ann.build.close()
	if ann.mode in [ann.Mode.SHORE, ann.Mode.PROW]:
		ann.set_mode(ann.Mode.HOME)
	await quiet("ann")
	if not was_alone:
		await _see_each_other(what + ", afterwards")
		_agree(what)
		await _ben_goes()
	await until(func() -> bool: return party("ann") == null, what + ": her home is her own again", 60.0)
	check(names_of("ann").is_empty(), what + ": nobody is shown who isn't there")
	await _can_do_all(what)
	near("ben").go(pal("ben"))
	await _see_each_other(what + ", the next visit")
	_agree(what)
	await _ben_goes()
	await until(func() -> bool: return party("ann") == null, what + ": and once more", 60.0)
	ann.save()
	await wait(0.3)
	var kept := SaveFile.new(phones.ann.path).read()
	check(kept.crab.name == "Secret ann" and kept.home.items.size() == phones.ann.sim.state.home.items.size() and kept.friends.away.key == phones.ann.sim.state.friends.away.key, what + ": the home is saved whole")


func _agree(what: String) -> void:
	for who: String in phones:
		var t: Together = phones[who].main.together
		check(t.party != null and names_of(who).size() == t.others().size() and t.others().all(func(id: String) -> bool: return id in names_of(who)), "%s: %s sees who is there: %s, %s" % [what, who, names_of(who), t.others()])


func _can_do_all(what: String) -> void:
	var ann: Node = phones.ann.main
	await quiet("ann")
	check(ann.mode == ann.Mode.HOME and not ann.together._turning, "%s: at home, mode %s" % [what, ann.Mode.find_key(ann.mode)])
	check(ann.rooms.enter(_hut()), what + ": she can go into her hut")
	await until(func() -> bool: return ann.rooms.on() and ann.mode == ann.Mode.HOME, what + ": and is in it")
	await ann.rooms.leave()
	ann.build.open()
	check(ann.build.on, what + ": she can build")
	ann.build.close()
	await _get_up_well(what)
	ann.ashore.go_down()
	await until(func() -> bool: return ann.mode == ann.Mode.SHORE, what + ": she can go ashore", 40.0)
	ann.ashore.leave_now()
	ann.set_mode(ann.Mode.HOME)
	await wait(0.5)


func _get_up_well(what: String) -> void:
	await phones.ann.main._get_up("day")
	check(phones.ann.main.mode == phones.ann.main.Mode.HOME, what + ": she can go to bed and get up")
