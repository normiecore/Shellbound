extends "res://tests/meet_anytime_test.gd"
## Phones that are put away, or lines that break, at the one moment of a visit where it used to go wrong. Pretend phones,
## with visits at any time switched on.
##   scripts/test.py interrupted


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([link_later, turn_cut, twice_answered])
	finish("Interrupted visits test")


## Both have a name and visits, and Ann has sent a message.
func invited() -> void:
	if shared() != "":
		return
	await let_visit("ann", "Fern")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return shared() != "", "the message is ready", 40.0)
	await press("ann", "Close")
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await quiet("ben")


## A phone that has had the game in the background since this morning, and a touch on the invitation.
func link_later() -> void:
	await invited()
	await wait(2.0)
	sleep("ben", true)
	phones.ben.main.clock.skipped += 600.0
	phones.ann.main.clock.skipped += 600.0
	await wait(1.0)
	sleep("ben", false)
	open_by("ben", "teacuptide://visit/" + Visits.find_code(shared()))
	await until(func() -> bool: return button("ben", "Say yes") != null, "the question comes", 10.0)
	await wait(4.0)
	check(button("ben", "Say yes") != null, "and is still there: \"%s\" link \"%s\"" % [toast("ben"), phones.ben.main.backup.link])
	if button("ben", "Say yes"):
		await press("ben", "Say yes")
		await until(func() -> bool: return button("ben", "Visit") != null, "he is in", 40.0)
		await press("ben", "Later")
		await round_of("ben")
		await round_of("ann")
		await quiet("ann")


## Ben is in the kept copy of Ann's home, and she is out.
func apart() -> void:
	if not wire.asleep.has("ann"):
		out("ann")
	var ben: Node = phones.ben.main
	await until(func() -> bool: return party("ben") == null and not ben.together._turning, "Ben is by himself", 90.0)
	if ben.mode != ben.Mode.VISITING:
		await until(func() -> bool: return ben.mode == ben.Mode.HOME, "Ben is home")
		await quiet("ben")
		near("ben").go(pal("ben"))
		await until(func() -> bool: return ben.mode == ben.Mode.VISITING, "Ben is at Ann's", 60.0)
	await quiet("ben")
	check(not away("ben").pal.is_empty(), "in the kept copy")


func see_each_other() -> bool:
	return "ben" in names_of("ann") and "ann" in names_of("ben") and away("ben").on() and away("ben").pal.is_empty()


## Her crab has walked on since, so the page is turned. She goes again at that moment.
func turn_cut() -> void:
	for when: String in ["before", "after", "sent home"]:
		await apart()
		var ben: Node = phones.ben.main
		move_crab()
		out("ann", false)
		await until(func() -> bool: return ben.together._turning, "the page turns", 90.0)
		if when != "before":
			await until(func() -> bool: return away("ben").pal.is_empty(), "and her home is up")
		party("ben").lost("ann", "sent" if when == "sent home" else "left")
		out("ann")
		if when == "sent home":
			await until(func() -> bool: return ben.mode == ben.Mode.HOME and not away("ben").on(), "Ben is walked home", 30.0)
			continue
		await wait(6.0)
		check(party("ben") == null and not away("ben").pal.is_empty(), when + ": Ben is in the copy again: party %s, pal %s, turning %s" % [party("ben"), away("ben").pal.keys(), ben.together._turning])
		if away("ben").pal.is_empty():
			return
		out("ann", false)
		await until(see_each_other, when + ": and the next time they see each other", 120.0)


func move_crab() -> void:
	var crab: Dictionary = phones.ann.sim.state.crab
	crab.place = "tide_pools" if crab.place != "tide_pools" and "tide_pools" in Island.ORDER else Island.ORDER[(Island.ORDER.find(crab.place) + 1) % Island.ORDER.size()]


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
	t("ben").giving.give_to("ann", {"kind": "gift", "id": "ginger"})
	await until(func() -> bool: return t("ben")._giving.is_empty(), "the next is there")
	await wait(3.0)
	check(ben_ginger() == 4, "one has gone, not two: %d" % ben_ginger())


func ben_ginger() -> int:
	return int(phones.ben.sim.state.bag.gifts.get("ginger", 0))
