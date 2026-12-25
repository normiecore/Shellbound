extends "res://tests/faults.gd"
## Coming back after some days: everybody who has been met is on one page, with nothing on it that hasn't been heard, Nipper
## says where they had got to without a word about how long it was, and a walk to a known place can be cut short sooner.
##   scripts/test.py known


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _half_way(ago: float, walks := 9) -> Dictionary:
	var then := GameClock.time() - ago
	var made := Sim.new(sim.content, 7)
	made.start_new(then - 6.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.full(sim.content).steps_seen
	s.visit = {"started_utc": then - 600.0, "number": 9, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.last_seen_utc = then
	s.crab.merge({"place": "long_sand", "next_place": "river_mouth", "arrived_utc": then, "leaves_utc": then + 72000.0, "walks": walks}, true)
	for place: String in ["long_sand", "river_mouth", "washing_cove"]:
		s.places[place] = {"refills_utc": then + 7200.0, "visits": 2, "spots": []}
	s.people = {"bartle": {"talks": 3}, "nell": {"talks": 2}, "baker": {"talks": 1}}
	Favours.of(made).asked = {"f_line": then - 9000.0}
	return s


func case_only_who_has_been_met() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	check(Known.all(made).is_empty(), "a new home knows nobody")
	made.state = _half_way(0.0)
	var ids := Known.all(made).map(func(o: Dictionary) -> String: return o.id)
	check(ids == ["bartle", "nell", "baker"], "those who have been spoken to, and nobody else: %s" % [ids])
	check(Known.all(made)[0].place == "river_mouth" and Known.all(made)[2].place == "", "with a place for those who keep to one")
	var asks: Array = Known.all(made).filter(func(o: Dictionary) -> bool: return o.asks != "").map(func(o: Dictionary) -> String: return o.id)
	check(asks == [Favours.all().f_line.who], "and who asked for something")
	made.state.places.erase("river_mouth")
	check(Known.all(made)[0].place == "", "a place nobody has been to isn't named")


## Every story in the data, told a chapter at a time: what the page quotes has always been said by then.
func case_nothing_is_given_away() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	for id: String in Named.all():
		var heard := []
		var n := 0.0
		for c: Dictionary in Named.chapters(id):
			n += 1.0
			heard.append_array(c.says.filter(func(l: Variant) -> bool: return l is String))
			Named._kept(made, id).told[c.id] = n
			var one: Dictionary = Known.all(made).filter(func(o: Dictionary) -> bool: return o.id == id)[0]
			check(one.said.size() <= Known.LINES and one.said.all(func(l: String) -> bool: return l in heard), "%s says only what they have said, at '%s'" % [id, c.id])
		made.state.neighbours.erase(id)
	for id: String in Folk.moments():
		var m: Dictionary = Folk.moments()[id]
		made.state.people = {m.who: {"talks": 1}}
		Favours.of(made).told = {id: 5.0}
		for l: String in Known.all(made)[0].said:
			var line := Known.line(made, Known.all(made)[0], l)
			check(line.words != "" and not line.words.begins_with(":") and not line.words.begins_with("~"), "'%s' can be read" % l)
			check(l in m.say or l in Folk.about(m.who).first, "and was said")


func case_after_some_days() -> void:
	await open_home(_half_way(5.0 * 86400.0))
	var where: String = main.known.reminder()
	check(sim.content.place_in(sim.state.crab.place) in where or sim.is_walking(), "he says where they are: " + where)
	check(Favours.all().f_line.line in where, "and what somebody was hoping for")
	await until(func() -> bool: return Favours.all().f_line.line in main.hud.toast_text(), "it is said aloud", 60.0)
	await picture("known_hello")
	check("days" not in where and "away" not in where and "long" not in where.to_lower().replace("long sand", "").replace("along", ""), "and never how long it was")


## Whoever has news comes before a favour that can stay the same for weeks, with where to find them.
func case_somebody_has_news() -> void:
	var s := _half_way(5.0 * 86400.0)
	s.neighbours = {}
	for id: String in ["button", "norris"]:
		s.neighbours[id] = Named.NEW.duplicate(true)
		s.neighbours[id].told = {"met": float(s.last_seen_utc) - (9000.0 if id == "button" else 99000.0)}
	s.places.green_pool = {"refills_utc": 0.0, "visits": 1, "spots": []}
	await open_home(s)
	var where: String = main.known.reminder()
	check("Button has something to tell you, at the Green Pool." in where, "the one heard from last: " + where)
	Named.tell(sim, "button", main.clock.now())
	check("Norris has something to tell you, at the Sounding Caves." in main.known.reminder(), "then the other: " + main.known.reminder())


func case_after_an_evening() -> void:
	await open_home(_half_way(20.0 * 3600.0))
	check(main.known.reminder() == "" and main.known.names() == "", "nobody needs reminding of yesterday")


func case_the_page() -> void:
	await open_home(_half_way(5.0 * 86400.0))
	await wait(1.0)
	main.satchel.open()
	await wait(0.6)
	check(main.hud.cloth.pages.any(func(p: Dictionary) -> bool: return p.id == "book") and main.satchel.shelf()[0][0] == "neighbours", "it is among the books in the satchel")
	await picture("known_satchel")
	main.satchel.open_shelf("neighbours")
	await wait(1.5)
	await picture("known_page")
	var page: NeighbourBook = main.known.page
	page.show_one(Known.all(sim)[0])
	await wait(1.5)
	await picture("known_bartle")
	await press("Back")
	await press("Close")
	await wait(0.3)
	check(not main.hud.is_open(), "and it closes")


func case_a_known_way_is_shorter() -> void:
	for known: bool in [true, false]:
		var s := _half_way(3600.0)
		if not known:
			s.places.erase("river_mouth")
		await open_home(s)
		sim.go_to("river_mouth", main.clock.now())
		sim.state.crab.rest_until_utc = 0.0
		sim.set_off(main.clock.now())
		await wait(CrabButton.WAITS_KNOWN + 1.2)
		check(sim.is_walking() and (main.crab_button._offers() == "skip_walk") == known, "after a moment, a walk %s" % ("back somewhere can be skipped" if known else "to somewhere new can't be yet"))
