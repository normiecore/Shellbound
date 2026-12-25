extends "res://tests/together_test.gd"
## The guest book: a page for each visit, written by touching it, read and answered by whoever lives there, and what another
## phone or a damaged home may put in it.
##   scripts/test.py guest_book
## Add `-- FOLDER` (and a real display) for pictures.


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	Engine.time_scale = 8.0
	await play([rules, damaged, stands_there, write_one, only_hers, read_and_answer, nonsense, line_down, full_book, comes_again, take_out, never_arrives] if pictures == "" or not OS.has_environment("SHOW") else [stands_there, shown])
	finish("Guest book test")


func fresh() -> Sim:
	var sim := Sim.new(phones.ann.sim.content, 5)
	sim.resume(home_for("ann"), GameClock.time())
	return sim


func pages_of(who: String) -> Array:
	return GuestBook.pages(phones[who].sim)


func book(who := "ann") -> Dictionary:
	for item: Dictionary in phones[who].main.here_sim().state.home.items:
		if item.id == GuestBook.BOOK:
			return item
	return {}


func press_stamp(who: String, stamp: String) -> void:
	var name := GuestBook.stamp_name(stamp)
	var all := buttons(who).filter(func(b: Button) -> bool: return b.get_meta("says", "") == name)
	check(all.size() == 1, "%s can press %s" % [who, name])
	if all.size():
		all[0].pressed.emit()
	await wait(0.6)


# --- The rules ----------------------------------------------------------------------------------------------------


func rules() -> void:
	var sim := fresh()
	check(not sim.state.has("guests") and not GuestBook.has_any(sim), "a home nobody has been to has nothing to keep")
	for list: Array in [GuestBook.stamps(), GuestBook.lines()]:
		var ids := {}
		for one: Array in list:
			ids[one[0]] = true
		check(ids.size() == list.size(), "every picture and line has an id of its own")
	for s: Array in GuestBook.stamps():
		check(Stamps.INKS.has(s[0]), "there is a picture of %s" % s[0])
	var first := GuestBook.begin(sim, "n_fern", "moss", 5.0)
	var main: Node = phones.cat.main  # Friends can be let in from inside the hut.
	var garden: int = main.sim.state.home.items.size()
	main.sim.state.rooms["1"] = {"items": [], "plants": [], "terraces": ["room_hut"], "next_uid": 1, "style": 0}
	Rooms.step_in(main.sim, main.sim.state.rooms["1"])
	main.together.guests.set_out()
	check(main.sim.state.home.items.is_empty(), "the book isn't put in the room")
	Rooms.step_out(main.sim)
	check(main.sim.state.home.items.size() == garden + 1, "but in the garden")
	main.sim.state.home.items.pop_back()
	main.sim.state.rooms.erase("1")
	main.home.refresh()
	GuestBook.write(sim, first, {"n": 9, "s": "shell", "l": ""})
	for i in 300:
		GuestBook.begin(sim, "n_pip", "", 10.0 + i)
	check(GuestBook.pages(sim).size() == GuestBook.MOST_PAGES, "the book is never thicker than that")
	check(GuestBook.pages(sim)[0] == first, "and a page somebody wrote on goes last")
	for i in 60:
		GuestBook.write(sim, GuestBook.begin(sim, "n_pip", "", 500.0), {"n": 100 + i, "s": "crab", "l": ""})
	var here := GuestBook.begin(sim, "n_teal", "", 900.0)
	for i in GuestBook.LATEST - 1:
		GuestBook.write(sim, GuestBook.begin(sim, "n_pip", "", 900.0), {"n": 300 + i, "s": "crab", "l": ""})
	check(GuestBook.pages(sim).has(here) and GuestBook.pages(sim).size() == GuestBook.MOST_PAGES, "whoever has just come keeps a blank page in a full book")
	for i in 200:
		GuestBook.leave(sim, i + 1, "n_pip", "crab", "", 10.0)
	check(GuestBook.left(sim).size() == GuestBook.MOST_LEFT and GuestBook.numbers_for(sim, "n_pip").size() == GuestBook.MOST_ASKED, "nor is what the player left")
	check(not Friends.for_friends(sim.state).has("guests"), "it never goes to a visitor")
	check(not Visits.copy_of(sim).contains("guests"), "nor into the copy for friends")


func damaged() -> void:
	for odd: Variant in [null, 7, "x", [], {"pages": 4}, {"pages": [4, null, {}, {"t": 1.0, "who": 5}], "left": "x"}, {"pages": [{"t": 5.0, "who": "n_fern", "uid": 3, "did": [4, "water"]}, {"t": 6.0, "who": "n_pip", "uid": 3, "stamp": "later_stamp"}], "next_uid": -4}]:
		var state := home_for("ann")
		state.guests = odd
		Mend.home(state, phones.ann.sim.content, GameClock.time())
		var sim := Sim.new(phones.ann.sim.content, 5)
		sim.resume(state, GameClock.time())
		var uids := {}
		for p: Dictionary in GuestBook.pages(sim):
			uids[int(p.uid)] = true
			check(p.did is Array and p.stamp is String, "a page is whole")
		check(uids.size() == GuestBook.pages(sim).size(), "every page has a number of its own")
		GuestBook.begin(sim, "n_fern", "moss", 9.0)
		check(not uids.has(int(GuestBook.pages(sim)[-1].uid)), "and so has the next, after %s" % [odd])


# --- A visit ------------------------------------------------------------------------------------------------------


func stands_there() -> void:
	await gather(["ben", "cat"])
	check(not book().is_empty(), "there is a book in the garden once friends can come")
	check(not book("ben").is_empty(), "and Ben sees it")
	check(pages_of("ann").size() == 2, "both have a page: %d" % pages_of("ann").size())
	check(not phones.ann.sim.is_on(book()), "the book lies shut")
	phones.ann.main.together.guests.set_out()
	check(phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == GuestBook.BOOK).size() == 1, "there is only one")
	await picture("ben", "shut")


func write_one() -> void:
	await tap_thing("ben", int(book("ben").uid))
	await until(func() -> bool: return phones.ben.main.hud.is_open(), "a touch on it asks Ben for a picture")
	await wait(1.0)
	await fits("ben", "the pictures")
	await picture("ben", "stamps")
	await press_stamp("ben", "shell")
	await fits("ben", "the lines")
	await picture("ben", "lines")
	await press("ben", GuestBook.lines()[0][1])
	await until(func() -> bool: return pages_of("ann").any(func(p: Dictionary) -> bool: return p.stamp == "shell"), "his page is in Ann's book")
	check(phones.ann.sim.is_on(book()), "which lies open now")
	check(phones.ann.main.hud.toast_text().contains("Pip"), "and Ann hears who wrote: " + phones.ann.main.hud.toast_text())
	await wait(1.0)
	await picture("ann", "open")
	await friends_page("ben")
	check(button("ben", Friends.say_in("guest_book", "door")) != null, "the page about the visit leads there, too")
	await fits("ben", "the page about the visit")
	await press("ben", Friends.say_in("guest_book", "door"))
	await press_stamp("ben", "crab")
	await press("ben", Friends.say_in("guest_book", "no_words"))
	await until(func() -> bool: return pages_of("ann").any(func(p: Dictionary) -> bool: return p.stamp == "crab" and p.line == ""), "he can change his mind")
	check(pages_of("ann").size() == 2 and GuestBook.left(phones.ben.sim).size() == 1, "and it is still one page")


func only_hers() -> void:
	var about: String = "\"s\":\"crab\""
	check(not GuestBook.has_any(phones.cat.sim), "Cat has none of it")
	check(not away("cat").sim.state.has("guests") and not away("ben").sim.state.has("guests"), "and it isn't in the home that they see")
	check(wire.log.filter(func(t: String) -> bool: return about in t.replace(" ", "")).size() <= 2, "it went to Ann alone")


func read_and_answer() -> void:
	await tap_thing("ann", int(book().uid))
	await until(func() -> bool: return phones.ann.main.crabs.book is GuestPage, "Ann opens the book")
	await wait(1.0)
	await fits("ann", "the book")
	await picture("ann", "pages")
	check(not phones.ann.sim.is_on(book()), "it has been read, so it will lie shut")
	var page: Dictionary = pages_of("ann").filter(func(p: Dictionary) -> bool: return p.stamp == "crab")[0]
	phones.ann.main.crabs.book.show_one(int(page.uid))
	await wait(0.5)
	await fits("ann", "one page")
	await picture("ann", "one")
	await press_stamp("ann", "cup")
	check(page.answer == "cup", "Ann presses a cup beside it")
	await until(func() -> bool: return GuestBook.left(phones.ben.sim)[0].answer == "cup", "and Ben, who is still there, has it")
	check(phones.ben.main.hud.toast_text().contains("Fern"), "and is told: " + phones.ben.main.hud.toast_text())
	check(not GuestBook.has_any(phones.cat.sim), "Cat isn't")
	await picture("ann", "answered")
	phones.ann.main.crabs.close_book()
	await wait(0.5)


## A guest's phone may be somebody's own work.
func nonsense() -> void:
	var before := str(pages_of("cat")) + str(phones.ann.sim.state.guests.pages.map(func(p: Dictionary) -> Array: return [p.stamp, p.answer]))
	for odd: Variant in [{}, {"n": 5}, {"n": -1, "s": "shell"}, {"n": 1e300, "s": "shell"}, {"n": NAN, "s": "shell"}, {"n": "5", "s": "shell"}, {"n": 5, "s": "a word I typed", "l": "another"}, {"n": 5, "s": ["shell"]}, {"n": [], "s": {}}]:
		phones.cat.main.together.party.tell("leaf", odd, "ann")
		phones.ben.main.together.party.tell("pressed", odd, "ann")
	for odd: Variant in [null, 4, "x", {"a": 1}, range(5000), [[], {}, "x", -3, 1e300]]:
		phones.cat.main.together.party.tell("leaves", {"ns": odd}, "ann")
	await wait(4.0)
	check(str(pages_of("cat")) + str(phones.ann.sim.state.guests.pages.map(func(p: Dictionary) -> Array: return [p.stamp, p.answer])) == before, "nonsense changes nothing")
	check(pages_of("ann").size() == 2, "and nobody can have more than their own page")


## What is sent while the line is down gets there when it is back.
func line_down() -> void:
	var parts: GuestPages = phones.ben.main.together.guests
	wire.cut["ben"] = true
	parts.write("wave", "")
	await wait(1.0)
	check(not parts._untold.is_empty() and not pages_of("ann").any(func(p: Dictionary) -> bool: return p.stamp == "wave"), "it hasn't reached Ann")
	wire.cut.clear()
	await until(func() -> bool: return pages_of("ann").any(func(p: Dictionary) -> bool: return p.stamp == "wave"), "it does once they hear each other", 30.0)
	await until(func() -> bool: return parts._untold.is_empty(), "and Ben's phone knows")
	check(pages_of("ann").size() == 2, "on the page he had")
	parts.write("crab", "")
	await until(func() -> bool: return parts._untold.is_empty() and pages_of("ann").any(func(p: Dictionary) -> bool: return p.stamp == "crab"), "and he changes it back")


## A guest whose page has gone out of the book gets another when they write.
func full_book() -> void:
	var guests: GuestPages = phones.ann.main.together.guests
	GuestBook.take_out(phones.ann.sim, guests.page_of("cat"))
	phones.cat.main.together.guests.write("leaf", "")
	await until(func() -> bool: return pages_of("ann").any(func(p: Dictionary) -> bool: return p.stamp == "leaf"), "Cat's page is there")
	check(pages_of("ann").size() == 2, "once")


func never_arrives() -> void:
	var parts: GuestPages = phones.cat.main.together.guests
	parts.write("moon", "")
	await until(func() -> bool: return parts._untold.is_empty(), "one page of Cat's is there")
	wire.cut["cat"] = true
	parts.write("star", "")
	await wait(0.5)
	phones.cat.main.together.go_home()
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME, "Cat goes home", 40.0)
	check(GuestBook.left(phones.cat.sim)[-1].stamp == "moon", "and keeps what Ann's book really says")
	wire.cut.clear()


func comes_again() -> void:
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben goes home", 40.0)
	await wait(2.0)
	var page: Dictionary = pages_of("ann").filter(func(p: Dictionary) -> bool: return p.stamp == "crab")[0]
	phones.ann.main.together.guests.answer(page, "star")
	check(GuestBook.left(phones.ben.sim)[0].answer == "", "Ben can't know yet")
	phones.ben.main.satchel.open()
	await wait(0.8)
	check(phones.ben.main.satchel.shelf().any(func(t: Array) -> bool: return t[0] == "guests"), "his satchel has the pages he left among its books")
	phones.ben.main.hud.close()
	phones.ben.main.together.guests.open_page()
	phones.ben.main.crabs.book.show_mine()
	await wait(0.6)
	await fits("ben", "the pages he left")
	await picture("ben", "mine")
	phones.ben.main.crabs.close_book()
	phones.ben.main.together.visit(phones.ann.main.together.door.code)
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben comes again", 40.0)
	await until(func() -> bool: return GuestBook.left(phones.ben.sim)[0].answer == "star", "and finds what Ann pressed beside his page")


func take_out() -> void:
	var main: Node = phones.ann.main
	main.together.guests.open_page()
	await wait(0.6)
	var had := pages_of("ann").size()
	main.crabs.book.show_one(int(pages_of("ann")[0].uid))
	await wait(0.4)
	await press("ann", Friends.say_in("guest_book", "take_out"))
	check(pages_of("ann").size() == had, "it asks first")
	await fits("ann", "the question")
	await press("ann", Friends.say_in("guest_book", "take_out"))
	check(pages_of("ann").size() == had - 1, "and then the page is gone")
	main.crabs.close_book()


## Only for pictures, with SHOW=1: the book from close by, by day and by night, and a book with some visits in it.
func shown() -> void:
	for p: Phone in phones.values():  # As sharp as on a phone.
		p.view.size = SIZE * 2
		p.view.size_2d_override = SIZE
		p.view.size_2d_override_stretch = true
	var main: Node = phones.ann.main
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	for each: Array in [["n_teal", "bell", ["water"], 9, "", "", ""], ["n_hazel", "tide", ["pot", "sew"], 6, "lantern", 2, "moon"], ["n_pip", "moss", ["parcel", "water"], 4, "wave", 1, "shell"], ["n_teal", "bell", ["build"], 2, "bird", 7, ""], ["n_pip", "moss", ["water", "pot"], 0, "flower", 0, ""]]:
		var page := GuestBook.begin(sim, each[0], each[1], now - float(each[3]) * 86400.0)
		for what: String in each[2]:
			GuestBook.did(sim, page, what)
		if each[4] != "":
			GuestBook.write(sim, page, {"n": 50 + int(each[3]), "s": each[4], "l": GuestBook.lines()[each[5]][0]})
			GuestBook.answer(sim, page, each[6])
	for p: Dictionary in GuestBook.pages(sim).filter(func(p: Dictionary) -> bool: return p.stamp == "" and p.did.is_empty()):
		GuestBook.take_out(sim, p)
	main.home.refresh()
	main.hud.hush()
	main.walker.go(sim.cells(GuestBook.BOOK, Sim.tile_of(book()), 0), true, func() -> void: pass)
	for aside: Array in [["ben", Vector2i(0, 2)], ["cat", Vector2i(1, 1)]]:  # Out of the picture.
		var to: Array[Vector2i] = [phones[aside[0]].main.free_tile_near(aside[1])]
		phones[aside[0]].main.walker.go(to, false)
	for light: String in ["day", "night"]:
		main.light_override = light
		main.view.zoom = 0.3
		await wait(12.0)
		main.hud.hush()
		await picture("ann", "near_" + light)
	main.together.guests.open_page()
	await wait(1.0)
	await fits("ann", "a book with some visits")
	await picture("ann", "book")
	main.crabs.book.show_one(int(GuestBook.pages(sim)[-1].uid))
	await wait(0.5)
	await picture("ann", "page")
	main.crabs.close_book()
	phones.ben.main.together.guests.ask()
	await wait(0.6)
	await picture("ben", "stamps")
	await press_stamp("ben", "flower")
	await picture("ben", "lines")
