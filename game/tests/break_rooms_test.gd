extends "res://tests/visit_rooms_test.gd"
## Doors in the middle of everything: phones put away, calls and lost lines on the way through one, and presents, bowls and
## swaps between people in the same room, in different places, and on either side of a door that has just shut.
##   scripts/test.py break_rooms        ALL=1 tries more moments. ONLY=, WHO=, HOW= and IN= pick some.
## Also run with: HALF=2
## Also run with: HALF=3


func _initialize() -> void:
	(wire as Filter).old = old
	await set_up(["ann", "ben", "cat"])
	furnish()
	await gather(["ben", "cat"])
	for who: String in ["ben", "cat"]:
		at_home[who] = own_home(who)
	things = count_things()
	var all := [doors, gifts_indoors, swaps, swap_cut, bowls, house_goes]
	if not OS.has_environment("ONLY"):
		all = {"2": [gifts_indoors, bowls], "3": [swaps, swap_cut, house_goes]}.get(OS.get_environment("HALF"), [doors])
	await play(all)
	finish("Broken doors test")


func party(who: String) -> Party:
	return together(who).party


func through(who: String) -> void:
	var main: Node = phones[who].main
	main.hud.close()
	if is_in(who):
		if who == "ann":
			main.rooms.leave()
		else:
			away(who).indoors.leave()
	elif who == "ann":
		main.stories.go_in(main.sim.by_uid(house))
	else:
		away(who).indoors.enter(away(who).sim.by_uid(house))


## A short nap, a call that freezes the game without a word, a longer one with the line gone, or only the line.
func interrupt(who: String, how: String) -> void:
	var main: Node = phones[who].main
	match how:
		"nap":
			sleep(who, true)
			await wait(5.0)
			sleep(who, false)
		"call":
			main.process_mode = Node.PROCESS_MODE_DISABLED
			wire.asleep[who] = true
			await wait(10.0)  # Longer, and a visit by code ends for everybody.
			wire.asleep.erase(who)
			main.process_mode = Node.PROCESS_MODE_INHERIT
		"gone":
			sleep(who, true)
			wire.drop(who)
			await wait(10.0 if who == "ann" else 20.0)  # The host may be away for less.
			sleep(who, false)
		"line":
			wire.cut[who] = true
			wire.drop(who)
			await wait(4.0)
			wire.cut.erase(who)


## Everybody agrees on who is where, and sees exactly those who are in the same place.
func agreed(what: String) -> void:
	print("  ", what)
	for who: String in ["ann", "ben", "cat"]:
		await until(func() -> bool: return settled(who), what + ": " + who + " stands somewhere", 40.0)
	for who: String in ["ann", "ben", "cat"]:
		for other: String in ["ann", "ben", "cat"]:
			if who != other:
				await until(func() -> bool: return sees(who, other) if is_in(who) == is_in(other) else does_not_see(who, other), "%s: %s knows where %s is" % [what, who, other], 60.0)
	await sound(what)


func doors() -> void:
	await all_out()
	var all := OS.has_environment("ALL")
	for who: String in (OS.get_environment("WHO").split(",") if OS.has_environment("WHO") else ["ann", "ben"]):
		for how: String in (OS.get_environment("HOW").split(",") if OS.has_environment("HOW") else ["nap", "call", "gone", "line"]):
			for moment: float in ([0.0, 0.2, 0.6] if all else [0.2]):
				for way: String in ["in", "out"]:
					through(who)
					await wait(moment)
					await interrupt(who, how)
					var what := "%s goes %s, %s after %.1f" % [who, way, how, moment]
					await until(func() -> bool: return is_there("ben") and is_there("cat"), what + ": all are still there", 90.0)
					await until(func() -> bool: return settled(who), what + ": the page has turned", 20.0)
					check(is_in(who) == (way == "in"), what + ": and it did what was asked")
					await agreed(what)
					if is_in(who) != (way == "in"):
						await all_out()


func give(from: String, to: String) -> void:
	together(from).giving.give_to(to, {"kind": "gift", "id": "ginger"})


func gifts_indoors() -> void:
	await all_out()
	phones.ann.sim.state.bag.gifts["ginger"] = int(phones.ann.sim.state.bag.gifts.get("ginger", 0))
	for inside: Array in ([Array(OS.get_environment("IN").split(","))] if OS.has_environment("IN") else [["ben"], ["ann"], ["ann", "ben"]]):
		for who: String in ["ann", "ben"]:
			if is_in(who) != inside.has(who):
				through(who)
				await until(func() -> bool: return is_in(who) == inside.has(who) and settled(who), who + " goes through")
		await agreed("%s in" % [inside])
		for how: String in ["none", "line", "gone"]:
			for pair: Array in [["ben", "ann"], ["ann", "ben"]]:
				if int(phones[pair[0]].sim.state.bag.gifts.get("ginger", 0)) == 0:
					continue
				give(pair[0], pair[1])
				if how != "none":
					await interrupt(pair[1], how)
				await until(func() -> bool: return together(pair[0])._giving.is_empty(), "%s in, %s: %s hears about it" % [inside, how, pair[0]], 60.0)
				await until(func() -> bool: return count_ginger() == GINGER, "%s in, %s, %s gives: all the ginger is somewhere" % [inside, how, pair[0]], 30.0)
				await wait(2.0)
				check(count_ginger() == GINGER, "%s in, %s, %s gives: %d of %d ginger" % [inside, how, pair[0], count_ginger(), GINGER])
				take_parcels()
				await agreed("%s in, %s, %s gives" % [inside, how, pair[0]])


## Everywhere, also in the parcels that wait in somebody's own garden.
func count_ginger() -> int:
	var out := super.count_ginger()
	for who: String in ["ben", "cat"]:
		for item: Dictionary in Rooms.items(phones[who].sim):
			for line: Dictionary in Presents.lines(item.get("gift")) if item.id == Friends.PARCEL else []:
				out += Presents.many(line) if line.id == "ginger" else 0
	return out


## Everybody empties their parcels, so that no garden fills up.
func take_parcels() -> void:
	for who: String in phones:
		var sim: Sim = phones[who].sim
		for item: Dictionary in Rooms.items(sim).filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL):
			for line: Dictionary in Presents.lines(item.get("gift")):
				sim.state.bag.gifts[line.id] = int(sim.state.bag.gifts.get(line.id, 0)) + Presents.many(line)
			Rooms.garden(sim).items.erase(item)
		if who != "ann":
			at_home[who] = own_home(who)
	if not phones.ann.main.rooms.on():
		phones.ann.main.home.refresh()


func swap_of(who: String) -> Swapping:
	return together(who).swapping


func begin_swap(who: String, other: String) -> bool:
	swap_of(who).ask(other)
	await wait(1.5)
	var says := Friends.say_in("swap", "answer", {"name": together(other).called(who)})
	if together(other).answers.words() != says:
		return false
	together(other).answers._pill.do.call()
	await until(func() -> bool: return [who, other].all(func(w: String) -> bool: return swap_of(w).swap != null and swap_of(w).swap.has_their_bag()), "%s and %s see each other's things" % [who, other])
	return true


func lay_down(who: String) -> void:
	var swap := swap_of(who).swap
	swap.set_give(phones[who].sim, swap.mine.find_custom(func(l: Dictionary) -> bool: return l.get("id", "") == "ginger"), 1)
	swap_of(who).changed()


func be_happy(who: String) -> void:
	swap_of(who).swap.be_happy(true)
	swap_of(who).changed()


func ginger_of(who: String) -> int:
	return int(phones[who].sim.state.bag.gifts.get("ginger", 0))


func share_out() -> void:
	take_parcels()
	for who: String in phones:
		phones[who].sim.state.bag.gifts["ginger"] = GINGER / 3


func swaps() -> void:
	await all_out()
	share_out()
	for inside: Array in [["ann", "ben"], ["ann"], ["ben"]]:
		for who: String in ["ann", "ben"]:
			if is_in(who) != inside.has(who):
				through(who)
				await until(func() -> bool: return is_in(who) == inside.has(who) and settled(who), who + " goes through")
		await agreed("swap with %s in" % [inside])
		for pair: Array in [["ben", "ann"], ["ann", "ben"]]:
			var what := "%s in, %s asks" % [inside, pair[0]]
			var began := await begin_swap(pair[0], pair[1])
			print("  %s: %s" % [what, "asked" if began else "not asked, \"%s\"" % phones[pair[0]].main.hud.toast_text()])
			check(began, what + ": %s is asked" % pair[1])
			if not began:
				swap_of(pair[0]).leave()
				await wait(2.0)
				continue
			lay_down(pair[0])
			await wait(2.0)
			be_happy(pair[1])
			await wait(1.0)
			be_happy(pair[0])
			var had := ginger_of(pair[1])
			await until(func() -> bool: return not swap_of("ann").is_on() and not swap_of("ben").is_on(), what + ": it is done", 20.0)
			check(ginger_of("ann") + ginger_of("ben") + ginger_of("cat") == GINGER, what + ": nothing lost or doubled")
			await agreed(what)
			await wait(4.0)


## The page is open, or things are changing hands, and one of them goes through the door, or the house goes, or the line.
func swap_cut() -> void:
	await all_out()
	share_out()
	for late: bool in [false, true]:
		for how: String in ["ann_goes", "ben_goes", "line", "gone", "house"]:
			for who: String in ["ann", "ben"]:
				if not is_in(who):
					through(who)
					await until(func() -> bool: return is_in(who) and settled(who), who + " goes in")
			share_out()
			var what := "%s, %s" % [how, "changing hands" if late else "page open"]
			if not await begin_swap("ben", "ann"):
				check(false, what + ": Ann is asked")
				continue
			lay_down("ben")
			await wait(2.0)
			if late:
				be_happy("ann")
				await wait(1.0)
				be_happy("ben")
			match how:
				"ann_goes": through("ann")
				"ben_goes": through("ben")
				"house": phones.ann.main.arrange.put_away([Rooms.garden(phones.ann.sim).items.filter(func(i: Dictionary) -> bool: return int(i.uid) == house)[0]]) if not is_in("ann") else phones.ann.main.rooms.out_now()
				_: await interrupt("ben", how)
			await wait(8.0)
			if late:
				await until(func() -> bool: return not swap_of("ann").is_on() and not swap_of("ben").is_on(), what + ": it is settled", 60.0)
			else:
				await until(func() -> bool: return swap_of("ann").is_on() == swap_of("ben").is_on(), what + ": it is over for both, or for neither", 60.0)
			for who: String in ["ann", "ben"]:
				if swap_of(who).is_on():  # It may go on, but then for both.
					print("  %s: still on for %s" % [what, who])
			for who: String in ["ann", "ben"]:
				swap_of(who).leave()
				phones[who].main.hud.close()
			await wait(4.0)
			check(ginger_of("ann") + ginger_of("ben") + ginger_of("cat") == GINGER, what + ": all is somewhere: %d" % (ginger_of("ann") + ginger_of("ben") + ginger_of("cat")))
			check(phones.ben.sim.state.swaps.waiting.is_empty(), what + ": and nothing is in doubt")
			await agreed(what)


func bowls_of(who: String) -> int:
	return phones[who].sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)


## Ben puts something in the pot, and somebody goes in, or is gone, before it is ready.
func bowls() -> void:
	await all_out()
	share_out()
	for p: Phone in phones.values():
		Kitchen.ensure(p.sim)
	var fire := put("fire_ring")
	things += 1
	fire.on = true
	refresh_ann()
	for how: String in ["ann_in", "ben_in", "both_in", "ann_in_ben_gone"]:
		await agreed("before the pot")
		var had := {"ann": bowls_of("ann"), "ben": bowls_of("ben")}
		phones.ben.sim.state.bag.gifts["ginger"] = 3
		together("ben").act({"id": "ginger"})
		await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 1, how + ": it is in the pot")
		await until(func() -> bool: return together("ben")._giving.is_empty(), how + ": and he knows")
		if how in ["ben_in", "both_in"]:
			through("ben")
		if how != "ben_in":
			through("ann")
		if how == "ann_in_ben_gone":
			await interrupt("ben", "gone")
		await until(func() -> bool: return bowls_of("ann") == had.ann + 1, how + ": Ann has her bowl", 90.0)
		await until(func() -> bool: return bowls_of("ben") == had.ben + 1, how + ": and Ben his", 60.0)
		await wait(6.0)
		check(bowls_of("ann") == had.ann + 1 and bowls_of("ben") == had.ben + 1, how + ": one each")
		await agreed(how)
		await all_out()
	share_out()


## The house is put away while Ben is on his way in, asleep in it, or out of reach in it.
func house_goes() -> void:
	for how: String in ["turning", "nap", "gone", "line"]:
		await all_out()
		through("ben")
		if how != "turning":
			await until(func() -> bool: return is_in("ben") and settled("ben"), "Ben is in")
		else:
			await wait(0.2)
		var item: Dictionary = phones.ann.sim.by_uid(house)
		if how == "turning":
			phones.ann.main.arrange.put_away([item])
		else:
			interrupt("ben", how)
			await wait(1.0)
			phones.ann.main.arrange.put_away([item])
			await wait(22.0)
		await until(func() -> bool: return is_there("ben") and not is_in("ben") and settled("ben"), how + ": Ben is in the garden", 60.0)
		await agreed(how + ": the house has gone")
		var sim: Sim = phones.ann.sim
		for y in range(1, 9):
			for x in 6:
				if sim.stored_count("cottage") > 0:
					var placed := sim.place_stored("cottage", Vector2i(x, y), 0, phones.ann.main.clock.now())
					house = int(placed.uid) if not placed.is_empty() else house
		refresh_ann()
		await until(func() -> bool: return away("ben").garden.things.has(house), how + ": it is back")
		await agreed(how + ": the house is back")
