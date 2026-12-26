extends "res://tests/meet_anytime_test.gd"
## Presents when somebody puts the phone away, closes the game or loses the line at the worst moment. Everything is counted
## on both phones, in the saved homes.
##   ONLY=inviting,coming_in,ann_comes_home,killed_giving scripts/test.py break_gifts


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	if OS.has_environment("ALL"):
		await play([inviting, coming_in, ann_comes_home, little_one, bowl, home_too_soon, page_kept, twice_answered, killed_giving, host_killed, host_gives_and_dies, half_taken, no_cloud, too_full, late_note, away_unheard])
	else:  # What once went wrong. The rest has always held, and takes longer.
		await play([inviting, coming_in, ann_comes_home, little_one, bowl, home_too_soon, page_kept, late_note, away_unheard])
	finish("Break gifts test")


func t(who: String) -> Together:
	return phones[who].main.together


## Both in Ann's garden.
func side_by_side_again() -> void:
	for who: String in ["ann", "ben"]:
		if wire.asleep.has(who):
			out(who, false)
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME and phones.ben.main.mode in [phones.ben.main.Mode.HOME, phones.ben.main.Mode.VISITING] and not t("ben")._turning, "both are up", 40.0)
	await quiet("ann")
	await quiet("ben")
	if not away("ben").on():
		near("ben").go(pal("ben"))
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben") and away("ben").pal.is_empty(), "both are in Ann's garden", 150.0)
	await wait(2.0)
	await quiet("ann")
	await quiet("ben")


## The same phone and the same file, with the game started afresh.
func reopen(who: String) -> void:
	var p: Phone = phones[who]
	var skipped: float = p.main.clock.skipped
	Landmarks.nodes.clear()  # Both games here share them, and these go with this one.
	p.main.queue_free()
	p.main = null
	wire.drop(who)
	wire.on_way = wire.on_way.filter(func(m: Array) -> bool: return m[1] != who)
	wire.asleep.erase(who)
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
	p.main.hud.close()


## Ends the game without a word, as when the battery goes. What is on the disk is all there is.
func kill(who: String) -> void:
	phones[who].main.save_file._wait()
	phones[who].main.process_mode = Node.PROCESS_MODE_DISABLED
	wire.asleep[who] = true


static func in_present(gift: Variant, id: String) -> int:
	return Presents.lines(gift).filter(func(l: Dictionary) -> bool: return l.id == id).reduce(func(a: int, l: Dictionary) -> int: return a + Presents.many(l), 0)


## How many somebody has: in the satchel, in parcels, and on the way.
func count(state: Dictionary, id: String) -> Dictionary:
	var sum := func(all: Array) -> int: return all.reduce(func(a: int, g: Variant) -> int: return a + in_present(g, id), 0)
	var acts := []
	for p: Dictionary in state.friends.get("away", {}).get("pals", []):
		acts.append_array(p.acts.filter(func(a: Dictionary) -> bool: return a.do == "gift").map(func(a: Dictionary) -> Dictionary: return a.gift))
	return {"bag": int(state.bag.gifts.get(id, 0)), "way": sum.call(state.friends.get("on_way", [])), "note": sum.call(acts),
		"parcels": sum.call(state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").map(func(i: Dictionary) -> Variant: return i.gift))}


func on_disk(id: String) -> Dictionary:
	var out := {}
	for who: String in ["ann", "ben"]:
		phones[who].main.save_file._wait()
		out[who] = count(SaveFile.new(phones[who].path).read(), id)
	return out


func total(of: Dictionary) -> int:
	return of.values().reduce(func(a: int, c: Dictionary) -> int: return a + c.bag + c.way + c.note + c.parcels, 0)


func save_all() -> void:
	for who: String in ["ann", "ben"]:
		phones[who].main.save()


func show(what: String, id := "ginger") -> int:
	var d := on_disk(id)
	print("   %s: %d  %s" % [what, total(d), d])
	return total(d)


# ---


## Ben has helped with a sandcastle and puts his phone away. Ann finishes it, and he is back a few minutes later.
func little_one() -> void:
	await side_by_side_again()
	var ann := t("ann")
	for item: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["bench", "parcel"]):
		phones.ann.sim.state.home.items.erase(item)
	ann.start_building("sandcastle")
	check(not ann.site.is_empty(), "there is room to build")
	if ann.site.is_empty():
		return
	ann._help("ben")
	ann.site.done = int(ann.site.need) - 1
	out("ben")
	await wait(3.0)
	ann._help("me")
	check(ann.site.is_empty() and phones.ann.sim.stored_count("small_sandcastle") == 1, "it is done, and Ann has her little one")
	await until(func() -> bool: return party("ann") == null, "Ben has been gone for a while", 400.0)
	await side_by_side_again()
	await wait(6.0)
	check(phones.ben.sim.stored_count("small_sandcastle") == 1, "Ben has his when he is back: %d" % phones.ben.sim.stored_count("small_sandcastle"))


## The same with something of his in the pot.
func bowl() -> void:
	await side_by_side_again()
	var fire: Dictionary = put("fire_ring")
	if fire.is_empty():
		check(false, "no room for a fire")
		return
	fire.on = true
	phones.ann.main.home.refresh()
	var bowls := func(who: String) -> int: return phones[who].sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	var had := {"ann": bowls.call("ann"), "ben": bowls.call("ben")}
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	t("ben").act({"id": "ginger"})
	await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 1, "Ben's ginger is in the pot")
	await wait(1.0)
	out("ben")
	await until(func() -> bool: return bowls.call("ann") == had.ann + 1, "Ann has her bowl", 60.0)
	await until(func() -> bool: return party("ann") == null, "Ben has been gone for a while", 400.0)
	await side_by_side_again()
	await wait(6.0)
	check(bowls.call("ben") == had.ben + 1, "Ben has his when he is back: %d after %d" % [bowls.call("ben"), had.ben])
	phones.ann.sim.state.home.items.erase(fire)
	phones.ann.main.home.refresh()


## Ben puts something in and has to go. Ann cooks it by herself, and his bowl waits for him.
func home_too_soon() -> void:
	await side_by_side_again()
	var fire: Dictionary = put("fire_ring")
	if fire.is_empty():
		check(false, "no room for a fire")
		return
	fire.on = true
	phones.ann.main.home.refresh()
	var bowls := func(who: String) -> int: return phones[who].sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	var had := {"ann": bowls.call("ann"), "ben": bowls.call("ben")}
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	t("ben").act({"id": "ginger"})
	await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 1, "Ben's ginger is in the pot")
	await until(func() -> bool: return t("ben")._giving.is_empty(), "and he knows")
	t("ben").go_home()
	await until(func() -> bool: return party("ann") == null and phones.ben.main.mode == phones.ben.main.Mode.HOME, "he has gone home", 60.0)
	check(phones.ann.main.cooking.pot.size() == 1, "it is still in the pot")
	phones.ann.main.cooking.start()
	await until(func() -> bool: return bowls.call("ann") == had.ann + 1, "Ann has her bowl", 60.0)
	await side_by_side_again()
	await wait(6.0)
	check(bowls.call("ben") == had.ben + 1, "Ben has his when he is back: %d after %d" % [bowls.call("ben"), had.ben])
	phones.ann.sim.state.home.items.erase(fire)
	phones.ann.main.home.refresh()


## Ben writes in the book while Ann can't be reached, puts his phone away, and iOS closes the game.
func page_kept() -> void:
	await side_by_side_again()
	wire.cut["ann"] = true
	t("ben").guests.write("star" if GuestBook.stamps().any(func(s: Array) -> bool: return s[0] == "star") else GuestBook.stamps()[0][0], GuestBook.lines()[0][0])
	var n: int = t("ben").guests._mine
	await wait(1.0)
	sleep("ben", true)
	kill("ben")
	wire.cut.clear()
	await reopen("ben")
	check(not GuestBook.left_as(phones.ben.sim, n).is_empty(), "Ben's own book says he wrote it")
	await round_of("ben")
	await round_of("ann")
	check(not GuestBook.numbered(phones.ann.sim, n).is_empty(), "and it is in Ann's")


## Ben's present never gets there, because the line goes first, and he has it back. When they meet again he gives another.
## The answer to that one says nothing about the first.
func twice_answered() -> void:
	await side_by_side_again()
	phones.ben.sim.state.bag.gifts["ginger"] = 5
	wire.cut["ben"] = true
	t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
	await wait(1.0)
	out("ben")
	await wait(2.0)
	out("ben", false)
	wire.cut.clear()
	await until(func() -> bool: return not phones.ben.sim.state.friends.has("on_way"), "he has it back", 60.0)
	check(ben_ginger() == 5, "all of it: %d" % ben_ginger())
	await side_by_side_again()
	save_all()
	var before := show("before")
	t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
	await until(func() -> bool: return t("ben")._giving.is_empty(), "the next is there")
	await wait(3.0)
	save_all()
	check(ben_ginger() == 4, "one has gone, not two: %d" % ben_ginger())
	check(show("after") == before, "nothing is lost")


func ben_ginger() -> int:
	return int(phones.ben.sim.state.bag.gifts.get("ginger", 0))


## Ben's game ends at each moment while he gives something.
func killed_giving() -> void:
	for moment: String in ["before it is heard", "after it is there", "after the answer"]:
		await side_by_side_again()
		phones.ben.sim.state.bag.gifts["ginger"] = 5
		save_all()
		var before := show("before")
		wire.lag = 0.6
		t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger", "many": 2} if false else {"kind": "bundle", "id": "bundle", "holds": [{"kind": "gift", "id": "ginger", "many": 2}]})
		var ann_had := int(count(phones.ann.sim.state, "ginger").parcels)
		match moment:
			"before it is heard":
				phones.ben.main.save()
				wire.on_way = wire.on_way.filter(func(m: Array) -> bool: return m[1] != "ann")
			"after it is there": await until(func() -> bool: return int(count(phones.ann.sim.state, "ginger").parcels) > ann_had, "Ann has it")
			_: await until(func() -> bool: return t("ben")._giving.is_empty(), "Ben knows")
		kill("ben")
		wire.lag = 0.1
		show("closed " + moment)
		await reopen("ben")
		await wait(3.0)
		save_all()
		var after := show("opened again")
		check(after >= before, "nothing is lost when Ben's game ends %s: %d, was %d" % [moment, after, before])
		check(after == before or moment == "after it is there", "or doubled when it ends %s: %d, was %d" % [moment, after, before])


## Ann's game ends as soon as she has it, or before.
func host_killed() -> void:
	for moment: String in ["before", "after"]:
		await side_by_side_again()
		phones.ben.sim.state.bag.gifts["ginger"] = 5
		save_all()
		var before := show("before")
		wire.lag = 0.6
		var ann_had := int(count(phones.ann.sim.state, "ginger").parcels)
		t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
		if moment == "after":
			await until(func() -> bool: return int(count(phones.ann.sim.state, "ginger").parcels) > ann_had, "Ann has it")
		kill("ann")
		wire.lag = 0.1
		await reopen("ann")
		await until(func() -> bool: return t("ben")._giving.is_empty(), "Ben knows", 90.0)
		await wait(3.0)
		save_all()
		var after := show("Ann closed " + moment)
		check(after == before, "nothing is lost or doubled when Ann's game ends %s it is there: %d, was %d" % [moment, after, before])


## Ann gives Ben something and one of the two games ends.
func host_gives_and_dies() -> void:
	for who: String in ["ann", "ben"]:
		await side_by_side_again()
		phones.ann.sim.state.bag.gifts["ginger"] = 5
		save_all()
		var before := show("before")
		wire.lag = 0.6
		var had := int(count(phones.ben.sim.state, "ginger").parcels)
		t("ann").giving.give_to("ben", {"kind": "gift", "id": "ginger"})
		await until(func() -> bool: return int(count(phones.ben.sim.state, "ginger").parcels) > had, "Ben has it")
		await until(func() -> bool: return t("ann")._giving.is_empty(), "Ann knows")
		kill(who)
		wire.lag = 0.1
		await reopen(who)
		await wait(3.0)
		save_all()
		check(show(who + " closed") == before, "nothing is lost or doubled when " + who + "'s game ends then")


## Ann takes some of what is in a parcel, and the game ends. And again with the page still open.
func half_taken() -> void:
	await side_by_side_again()
	phones.ben.sim.state.bag.gifts["ginger"] = 5
	phones.ben.sim.state.bag.gifts["taro"] = 5
	save_all()
	var g := show("before")
	var r := show("before", "taro")
	t("ben").giving.give_to("ann", {"kind": "bundle", "id": "bundle", "holds": [{"kind": "gift", "id": "ginger", "many": 3}, {"kind": "gift", "id": "taro", "many": 2}]})
	await until(func() -> bool: return t("ben")._giving.is_empty(), "it is there")
	var parcel: Dictionary = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel")[-1]
	var page: GiftPage = t("ann").giving.page
	t("ann").giving.unwrap(parcel)
	page._tick(page._tiles[0])
	page._take()
	kill("ann")
	check(show("half", "taro") == r and show("half") == g, "half of it is in her satchel and half in the parcel")
	await reopen("ann")
	parcel = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel")[-1]
	page = t("ann").giving.page
	t("ann").giving.unwrap(parcel)
	check(page.is_up(), "the rest can be looked at")
	kill("ann")
	await reopen("ann")
	save_all()
	check(show("again", "taro") == r and show("again") == g, "and all of it is still there")


## Something left in the kept copy while iCloud is down, and then Ann comes home and iCloud answers again.
func no_cloud() -> void:
	await side_by_side_again()
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty() and party("ben") == null, "Ann is out", 400.0)
	await quiet("ben")
	await round_of("ben")
	phones.ben.sim.state.bag.gifts["ginger"] = 5
	save_all()
	var before := show("before")
	shelf.down = true
	near("ben").leave_gift({"kind": "gift", "id": "ginger"}, -1)
	check(not Visits.can_leave_gift(pal("ben")), "it is by her door, as far as Ben knows")
	await wait(8.0)
	kill("ben")
	check(show("closed without a signal") == before, "and is kept")
	await reopen("ben")
	await wait(12.0)
	shelf.down = false
	await round_of("ben")
	shelf.down = true
	await side_by_side_again()
	t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
	await until(func() -> bool: return t("ben")._giving.is_empty(), "he gives her another by hand")
	print("   by hand: ", on_disk("ginger"))
	shelf.down = false
	await round_of("ben")
	await round_of("ann")
	await round_of("ben")
	save_all()
	check(pal("ben").acts.filter(func(a: Dictionary) -> bool: return a.do == "gift").is_empty(), "the first has been found")
	check(show("signal again") == before, "each is there once")


## Ann's garden has no room for one more.
func too_full() -> void:
	await side_by_side_again()
	var ann: Sim = phones.ann.sim
	var items: Array = ann.state.home.items
	while items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size() < Friends.MOST_PARCELS:
		if Friends.leave_parcel(ann, {"kind": "gift", "id": "taro"}, Vector2i(3, 3), "=Pip", 0.0).is_empty():
			break
	phones.ben.sim.state.bag.gifts["ginger"] = 5
	save_all()
	var before := show("before")
	t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
	await until(func() -> bool: return t("ben")._giving.is_empty(), "there is an answer")
	print("   Ben reads: ", toast("ben"))
	check(int(phones.ben.sim.state.bag.gifts.ginger) == 5, "he keeps it")
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty() and party("ben") == null, "Ann is out", 400.0)
	await quiet("ben")
	near("ben").leave_gift({"kind": "gift", "id": "ginger"}, -1)
	await until(func() -> bool: return int(pal("ben").sent) == int(pal("ben").n), "one by the door", 60.0)
	out("ann", false)
	await round_of("ann")
	await round_of("ann")
	save_all()
	check(show("full") == before, "it waits by the door")
	for i: Dictionary in items.filter(func(i: Dictionary) -> bool: return i.id == "parcel" and in_present(i.gift, "taro") > 0).slice(0, 3):
		items.erase(i)
	before = show("some room")
	await round_of("ann")
	await round_of("ben")
	save_all()
	check(int(on_disk("ginger").ben.note) == 0 and show("found") == before, "and comes in when there is room")


## Ben's note gets to the door just after Ann has looked there, and just before they see each other.
func late_note() -> void:
	await side_by_side_again()
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty() and party("ben") == null, "Ann is out", 400.0)
	await quiet("ben")
	await round_of("ben")
	phones.ben.sim.state.bag.gifts["ginger"] = 5
	save_all()
	var had := int(on_disk("ginger").ann.parcels)
	out("ann", false)
	await until(func() -> bool: return party("ben") != null, "they have found each other", 150.0)
	await until(func() -> bool: return not near("ann")._busy, "Ann has looked by the door", 60.0)
	wire.lag = 5.0  # Her home is slow to come.
	near("ben").leave_gift({"kind": "gift", "id": "ginger"}, -1)
	near("ben").tell_soon()
	await until(func() -> bool: return int(pal("ben").sent) == int(pal("ben").n), "his note is at the door", 60.0)
	check(not away("ben").pal.is_empty(), "before her home is here")
	wire.lag = 0.1
	await until(func() -> bool: return away("ben").pal.is_empty(), "now it is", 60.0)
	await until(func() -> bool: return int(count(phones.ann.sim.state, "ginger").parcels) == had + 1, "what he left stands there", 40.0)


## Ben's phone goes into his pocket for a minute, and the word that he is away never comes. Ann lets go of him, while he
## counts on his place, and a present is on its way from one to the other.
func away_unheard() -> void:
	for from: String in ["ben", "ann"]:
		for dropped: bool in [false, true]:
			await side_by_side_again()
			for who: String in ["ann", "ben"]:
				phones[who].sim.state.bag.gifts["ginger"] = 5
			save_all()
			var before := in_hand()
			wire.cut["ben"] = true
			if from == "ben":
				t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
				await wait(0.5)
			if dropped:
				wire.drop("ben")
			sleep("ben", true)
			if from == "ann":  # What she sends lies waiting on his phone until he wakes.
				wire.cut.clear()
				t("ann").giving.give_to("ben", {"kind": "gift", "id": "ginger"})
				wire.cut["ben"] = true
			await wait(60.0)
			wire.cut.clear()
			check("ben" not in names_of("ann"), "Ann has let go of him")
			t("ben")._slept_at = phones.ben.main.clock.now() - 60.0  # The clock on the wall is slower than the game in these tests.
			sleep("ben", false)
			await side_by_side_again()
			await until(func() -> bool: return t("ann")._giving.is_empty() and t("ben")._giving.is_empty(), "nothing is on its way any more", 60.0)
			await wait(4.0)
			save_all()
			check(in_hand() == before, "from %s, %s: nothing is lost or doubled" % [from, "dropped" if dropped else "silent"])


## What is in satchels, in parcels and on its way. Notes at a door aren't counted: these two are together.
func in_hand() -> int:
	return on_disk("ginger").values().reduce(func(n: int, c: Dictionary) -> int: return n + c.bag + c.way + c.parcels, 0)
