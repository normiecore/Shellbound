extends "res://tests/meet_anytime_test.gd"
## Three and four friends at one home, and somebody always goes missing. After each time everybody has to agree about who
## is here, and nobody is there twice, or kept out, or without what they were owed.
##   scripts/test.py break_crowd
## ONLY=... plays some of the steps. Everybody becomes friends first in any case.

const NAMES := {"ann": "Fern", "ben": "Pip", "cat": "Teal", "dee": "Hazel", "eve": "Wren"}


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben", "cat"] if not OS.has_environment("ALL") or OS.get_environment("CROWD") == "3" else ["ann", "ben", "cat", "dee"])
	await befriend()
	if OS.has_environment("ALL"):
		await play([three_come, one_drops, two_drop, host_drops, hand_in_hand, on_a_seat, in_a_picture, a_fifth, one_goes_one_comes, bowl_for_the_dropped,
		still_on_the_beach, sent_home_out_of_reach, sent_home_is_not_for_ever])
	else:  # What once went wrong. The rest has always held, and takes longer.
		await play([three_come, one_goes_one_comes, still_on_the_beach, sent_home_is_not_for_ever])
	finish("Crowd test")


func befriend() -> void:
	doorman.on = false  # With visits on nobody has to open.
	Engine.time_scale = 8.0
	await let_visit("ann", "Fern")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return shared() != "", "the message is ready", 40.0)
	await press("ann", "Close")
	for who: String in phones:
		if who != "ann":
			await join_in(who)
	await round_of("ann")
	await until(func() -> bool: return Visits.friends(phones.ann.sim).size() == phones.size() - 1, "Ann knows them all", 60.0)
	Engine.time_scale = 4.0


func join_in(who: String) -> void:
	await let_visit(who, NAMES[who])
	await press(who, "Close")
	await use(who, shared())
	await until(func() -> bool: return button(who, "Visit") != null, who + " is in", 40.0)
	phones[who].main.hud.close()
	await round_of(who)


func guests() -> Array:
	return phones.keys().filter(func(w: String) -> bool: return w not in ["ann", "eve"])


func go_there(who: String) -> void:
	await quiet(who)
	near(who).go(pal(who))
	await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.VISITING, who + " is at Ann's", 60.0)


## Whether all these phones say the same about who is here, and show each of them once.
func agree(all: Array) -> bool:
	return all.all(func(w: String) -> bool: return wrong_at(w, all) == "")


func wrong_at(who: String, all: Array) -> String:
	var rest := all.filter(func(w: String) -> bool: return w != who)
	rest.sort()
	var seen := names_of(who)
	seen.sort()
	if seen != rest:
		return "%s sees %s" % [who, seen]
	if party(who) == null:
		return who + " is in no visit"
	var known: Array = phones[who].main.together.others()
	known.sort()
	if known != rest or party(who).people.size() != rest.size():
		return "%s knows %s of %s" % [who, known, party(who).people.keys()]
	var home: Home = phones[who].main.here_home()
	var stand := home.get_children().filter(func(n: Node) -> bool: return n is PersonModel and not n.is_queued_for_deletion() and n != phones[who].main.person).size()
	return "" if stand == rest.size() else "%s has %d people standing about" % [who, stand]


func all_agree(all: Array, what: String, limit := 150.0) -> void:
	await until(agree.bind(all), what, limit)
	for who: String in all:
		if wrong_at(who, all) != "":
			check(false, "%s: %s" % [what, wrong_at(who, all)])
	if agree(all) and all.size() > 1:
		var ids := func(sim: Sim) -> String: return str(sim.state.home.items.map(func(i: Dictionary) -> Array: return [int(i.uid), i.id, Sim.tile_of(i)]))
		await wait(2.0)
		for who: String in all:
			if who != "ann":
				check(ids.call(away(who).sim) == ids.call(phones.ann.sim), "%s: %s has the home as it is" % [what, who])


func three_come() -> void:
	for who: String in guests():
		await go_there(who)
	await all_agree(phones.keys(), "everybody is here")


func gather_all() -> void:
	for who: String in guests():
		if not away(who).on():
			await go_there(who)
	await all_agree(phones.keys(), "everybody is here again")


func one_drops() -> void:
	await gather_all()
	out("ben")
	await until(func() -> bool: return not "ben" in names_of("ann"), "Ann hears that Ben has gone", 60.0)
	await all_agree(phones.keys().filter(func(w: String) -> bool: return w != "ben"), "the others stay", 30.0)
	out("ben", false)
	await all_agree(phones.keys(), "Ben is back among them")


func two_drop() -> void:
	await gather_all()
	for who: String in ["ben", "cat"]:
		out(who)
	await wait(50.0)
	await all_agree(phones.keys().filter(func(w: String) -> bool: return w not in ["ben", "cat"]), "whoever is left", 30.0)
	for who: String in ["ben", "cat"]:
		out(who, false)
	await all_agree(phones.keys(), "both are back")


func host_drops() -> void:
	await gather_all()
	out("ann")
	await until(func() -> bool: return guests().all(func(w: String) -> bool: return not away(w).pal.is_empty()), "all of them stay in the kept copy", 90.0)
	for who: String in guests():
		check(names_of(who).is_empty() and phones[who].main.mode == phones[who].main.Mode.VISITING, who + " is alone there")
	out("ann", false)
	await all_agree(phones.keys(), "Ann is back with all of them", 240.0)


## Ben leads Cat when his phone goes.
func hand_in_hand() -> void:
	await gather_all()
	company("cat").hands["me"] = "ben"
	phones.cat.main.together._tell_hands()
	await until(func() -> bool: return company("ann").hands.get("cat", "") == "ben" and company("ben").hands.get("cat", "") == "me", "Ben leads Cat")
	out("ben")
	await until(func() -> bool: return not "ben" in names_of("cat"), "he has gone", 60.0)
	for who: String in phones:
		if who != "ben":
			check(company(who).hands.is_empty(), "nobody holds his hand at %s's: %s" % [who, company(who).hands])
	out("ben", false)
	await all_agree(phones.keys(), "he is back")
	for who: String in phones:
		check(company(who).hands.is_empty(), "and holds nobody's at %s's: %s" % [who, company(who).hands])


## He sits on the bench when his phone goes. The seat is somebody else's then, and he finds another when he is back.
func on_a_seat() -> void:
	await gather_all()
	var bench := put("bench")
	await until(func() -> bool: return phones.keys().all(func(w: String) -> bool: return phones[w].main.here_home().things.has(int(bench.uid))), "the bench is there")
	phones.ben.main.uses.sit(away("ben").sim.by_uid(int(bench.uid)))
	await until(func() -> bool: return phones.ben.main.person.action == "sit" and company("cat").people.ben.person.action == "sit", "Ben sits", 30.0)
	var at: Vector3 = phones.ben.main.person.position
	out("ben")
	await until(func() -> bool: return not "ben" in names_of("cat") and not "ben" in names_of("ann"), "he has gone", 60.0)
	for who: String in ["cat", "ann"]:
		phones[who].main.uses.sit(phones[who].main.here_sim().by_uid(int(bench.uid)))
		await until(func() -> bool: return phones[who].main.person.action == "sit", who + " has a seat", 30.0)
	await wait(2.0)
	out("ben", false)
	await all_agree(phones.keys(), "he is back")
	await wait(4.0)
	for who: String in ["cat", "ann"]:
		if phones[who].main.person.action != "sit":
			print("  %s had to get up for Ben" % who)
		check(phones[who].main.person.position.distance_to(phones.ben.main.person.position) > 0.5, "Ben is not on %s's knee: %s, sat at %s" % [who, phones.ben.main.person.position, at])
		var ghost: PersonModel = company(who).people.ben.person
		check(ghost.position.distance_to(phones.ben.main.person.position) < 0.6 and ghost.action == phones.ben.main.person.action, "%s sees Ben where he is, doing \"%s\", not \"%s\"" % [who, phones.ben.main.person.action, ghost.action])
	for who: String in ["cat", "ann"]:
		phones[who].main.walker.stop()


## Cat frames a picture with Ben in it. First he goes, then she does.
func in_a_picture() -> void:
	await gather_all()
	await quiet("cat")
	phones.cat.main.postcards.open()
	await until(func() -> bool: return phones.ben.main.together.portrait._framers.has("cat"), "Ben hears of the picture")
	phones.ben.main.together.portrait.join("cat")
	await until(func() -> bool: return phones.cat.main.together.portrait._eyes.has("ben"), "he is in it")
	out("cat")
	await until(func() -> bool: return not "cat" in names_of("ben"), "Cat has gone", 60.0)
	await wait(1.0)
	for who: String in ["ann", "ben"]:
		var p: Portrait = phones[who].main.together.portrait
		check(p._framers.is_empty() and p._in == "" and not p._eyes.has("cat") and not p._eyes.has("ben"), "nobody poses for her at %s's: %s %s %s" % [who, p._framers, p._in, p._eyes])
	out("cat", false)
	await wait(1.0)
	phones.cat.main.postcards.close()
	await all_agree(phones.keys(), "she is back")


## Somebody comes when there are four. They look round the copy, and are let in when a place is free.
func a_fifth() -> void:
	await gather_all()
	await turn_on("eve")
	phones.ann.main.hud.close()
	await join_in("eve")
	await round_of("ann")
	await go_there("eve")
	await wait(30.0)
	var four := phones.keys().filter(func(w: String) -> bool: return w != "eve")
	await all_agree(four, "the four are as they were", 10.0)
	check(not away("eve").pal.is_empty() and names_of("eve").is_empty(), "Eve is in the copy")
	print("eve reads: ", toast("eve"))
	phones.dee.main.together.go_home()
	await until(func() -> bool: return at_home("dee"), "Dee goes home")
	await all_agree(["ann", "ben", "cat", "eve"], "and Eve has her place", 200.0)
	phones.eve.main.together.go_home()
	await until(func() -> bool: return at_home("eve"), "Eve goes home")


func at_home(who: String) -> bool:
	return phones[who].main.mode == phones[who].main.Mode.HOME and party(who) == null


func all_home() -> void:
	for who: String in phones:
		if phones[who].main.together.away.on():
			phones[who].main.together.go_home()
	await until(func() -> bool: return phones.keys().all(at_home), "everybody is at home", 90.0)


## The last guest leaves just as another is at the door.
func one_goes_one_comes() -> void:
	await all_home()
	await go_there("ben")
	await all_agree(["ann", "ben"], "Ben is here")
	await until(func() -> bool: return not near("ann")._busy, "Ann's round is over")
	near("ann")._next = 60.0
	shelf.process_mode = Node.PROCESS_MODE_DISABLED  # iCloud is slow, and Ann looks there for what Cat has left before she lets her in.
	go_there("cat")
	await until(func() -> bool: return phones.ann.main.together._knocks.has("cat"), "Cat is at the door", 90.0)
	phones.ben.main.together.go_home()
	free_shelf()
	var cut := [0]
	var began := wire.time
	var before := party("ann")
	while wire.time - began < 90.0 and not agree(["ann", "cat"]):
		if party("ann") != before:
			cut[0] = 1
		await process_frame
	print("Cat was let in %.1f seconds after Ben left, first visit cut: %s" % [wire.time - began, cut[0] == 1])
	check(agree(["ann", "cat"]) and cut[0] == 0, "Cat comes in as Ben goes, and isn't sent off to look again")
	await all_home()


func free_shelf() -> void:
	await wait(5.0)
	shelf.process_mode = Node.PROCESS_MODE_INHERIT


## Ben has put something in the pot, and his phone goes before it is ready. His bowl waits for him.
func bowl_for_the_dropped() -> void:
	await all_home()
	await go_there("ben")
	await all_agree(["ann", "ben"], "Ben is here")
	await wait(1.0)
	var fire := put("fire_ring")
	fire.on = true
	phones.ann.main.home.refresh()
	var bowls := func() -> int: return phones.ben.sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	var had: int = bowls.call()
	phones.ben.sim.state.bag.gifts["taro"] = 2
	phones.ben.main.together._give("ann", {"kind": "gift", "id": "taro"}, {"why": "pot"}, true)
	await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 1, "his taro is in the pot")
	await until(func() -> bool: return int(phones.ben.sim.state.bag.gifts.taro) == 1, "and not in his satchel")
	out("ben")
	await until(func() -> bool: return party("ann") == null, "Ann is alone again", 90.0)
	out("ben", false)
	await all_agree(["ann", "ben"], "he is back")
	await until(func() -> bool: return bowls.call() == had + 1, "and has his bowl", 30.0)
	await wait(5.0)
	check(bowls.call() == had + 1, "one: %d, had %d" % [bowls.call(), had])


## Ann comes home while Ben is down on her beach. Nobody stands in her garden who isn't there.
func still_on_the_beach() -> void:
	await all_home()
	out("ann")
	await go_there("ben")
	away("ben").go_down()
	await until(func() -> bool: return phones.ben.main.shore != null and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is on the beach")
	out("ann", false)
	await until(func() -> bool: return "ben" in names_of("ann"), "they have found each other", 120.0)
	await wait(3.0)
	var g: Company.Guest = company("ann").people.ben
	check(g.down and not g.person.visible, "Ann doesn't see him in the garden")
	print("ann reads: ", toast("ann"))
	away("ben").go_up()
	await all_agree(["ann", "ben"], "then he comes up")
	await wait(1.0)
	check(not company("ann").people.ben.down and company("ann").people.ben.person.visible, "and she sees him")


## Ann sends Ben home while his phone is out of reach. It goes for him when he is back, too.
func sent_home_out_of_reach() -> void:
	await gather_all()
	out("ben")
	await wait(3.0)
	phones.ann.main.together.send_home("ben")
	var rest := phones.keys().filter(func(w: String) -> bool: return w not in ["ben", "eve"])
	await wait(2.0)
	await all_agree(rest, "he has gone for all of them", 60.0)
	out("ben", false)
	await wait(60.0)
	await all_agree(rest, "and stays away", 5.0)
	check(names_of("ben").is_empty(), "Ben sees nobody")


## She sent him home this evening. That isn't for ever.
func sent_home_is_not_for_ever() -> void:
	await gather_all() if not meeting("ann")._sent_away.has("ben") else null
	if not meeting("ann")._sent_away.has("ben"):
		phones.ann.main.together.send_home("ben")
	await all_home()
	await wait(5.0)
	phones.ann.main.clock.skipped += 86400.0
	await go_there("ben")
	await all_agree(["ann", "ben"], "the next day he can come again", 150.0)


func check(good: bool, what: String) -> void:
	super(good, what)
	if not good:
		print("  not so: " + what)
