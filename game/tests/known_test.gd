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
	check("Button the possum has something to tell you, at the Green Pool." in where, "the one heard from last: " + where)
	Named.tell(sim, "button", main.clock.now())
	check("Norris the penguin has something to tell you, at the Sounding Caves." in main.known.reminder(), "then the other: " + main.known.reminder())


## Norris goes home to his box in the evening, if there is one in the garden, and he can always be found where he is said to be.
func case_norris_is_where_he_is_said_to_be() -> void:
	var made := Sim.new(sim.content, 7)
	var now := GameClock.time()
	made.start_new(now - 9.0 * 86400.0)
	made.state.last_seen_utc = now
	made.state.places.sounding_caves = {"refills_utc": 0.0, "visits": 1, "spots": []}
	made.state.neighbours.norris = Named.NEW.duplicate(true)
	made.state.neighbours.norris.told = {"met": now - 5.0 * 86400.0}
	made.state.creatures.penguin = {"step": "settled", "since_utc": now, "home_uid": null}
	for box: bool in [true, false]:
		if box:
			made.state.home.items.append({"id": "burrow_box", "uid": 91, "tile": [1, 1], "turn": 0})
		else:
			made.state.home.items.pop_back()
		for light: String in ["day", "dusk", "night"]:
			made.by_dusk = light == "dusk"
			made.by_night = light == "night"
			made.state.crab.place = "sounding_caves"
			var news: Array = Tasks.open(made, main.words).filter(func(t: Dictionary) -> bool: return t.id == "news_norris")
			var at := "home" if box and light != "day" else "sounding_caves"
			check(news.size() == 1 and news[0].place == at, "with%s a box, by %s: %s" % ["" if box else "out", light, news])
			check(Tasks.Norris.here(made, "sounding_caves", light).has("norris") == (at != "home"), "and there he is")


## The phone was put away with the game open, and an animal has come nearer meanwhile. It used to be told twice in a row.
func case_news_is_told_once() -> void:
	var s := _half_way(3600.0)
	s.creatures.gull = {"step": "passing", "since_utc": float(s.last_seen_utc) - 5.0 * 86400.0, "home_uid": null}
	s.home.terraces = ["terrace_1", "terrace_2"]
	await open_home(s)
	await wait(2.0)
	var line: String = main.words.creatures_home.gull[sim.content.rules.creature_steps[sim.content.rules.creature_steps.find(sim.creature_step("gull")) + 1]]
	var heard := []
	await put_away(9.0 * 24.0)
	main._tick_in = 0.0
	for i in 160 * 12:
		await process_frame
		var said: String = main.hud.toast_text()
		if line in said and (heard.is_empty() or heard[-1] != said):
			heard.append(said)
	check(heard.size() == 1, "once: %s" % [heard])


func case_after_a_very_long_time() -> void:
	var s := _half_way(30.0 * 86400.0)
	s.steps_seen.append("neighbours")
	await open_home(s)
	check(main.known.names() != "", "where to look for names is said again")
	await open_home(_half_way(5.0 * 86400.0).merged({"steps_seen": s.steps_seen}, true))
	check(main.known.names() == "", "but not after a few days")


## Doris goes under the hill as soon as she has said what she would like, and says the next thing only once some of it is dug.
func case_whoever_has_gone_ahead_is_listed_there() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	for place: String in ["long_sand", "burrows"]:
		made.state.places[place] = {"refills_utc": 0.0, "visits": 1, "spots": []}
	var listed := func() -> String: return Known.all(made).filter(func(o: Dictionary) -> bool: return o.id == "doris")[0].place
	var told := {}
	for c: Dictionary in Named.chapters("doris"):
		if c.id == "digs":
			break
		if c.id == "wants":
			made.state.neighbours = {"doris": Named.NEW.duplicate(true).merged({"told": told.duplicate()}, true)}
			check(listed.call() == "long_sand", "Doris is at Long Sand to begin with")
		told[c.id] = made.state.last_seen_utc - 9.0 * 86400.0
	made.state.neighbours.doris.told = told
	check(listed.call() == "burrows", "and under the hill once she has said what she would like: " + listed.call())


## She has never set foot on the beach the ice lies at, so looking for her there would be no use.
func case_news_from_the_ice() -> void:
	var s := _half_way(5.0 * 86400.0)
	s.neighbours = {"ingrid": Named.NEW.duplicate(true)}
	s.neighbours.ingrid.told = {"met": float(s.last_seen_utc) - 9000.0}
	s.options = {"text": 1.45}
	await open_home(s)
	Berg.arrive(sim, main.clock.now(), "")
	var where: String = main.known.reminder()
	check("Ingrid the penguin has something to tell you, out on the ice at " in where, "he says so: " + where)
	await until(func() -> bool: return main.hud.toast_text() != "", "he says hello", 60.0)
	main.hud.say(where, 20.0)
	await wait(1.0)
	await picture("known_ice")


## A little one that has had its drink today still has a line on the page, and so has everything under it.
func case_in_mind_when_all_is_done_for_today() -> void:
	await open_home(_half_way(5.0 * 86400.0))
	Kin.of(sim).came = true
	var c := Kin._new(sim, "quokka", "alone", main.clock.now(), {"age": "little", "met": true, "who": "little_one"})
	c.name = "Pocket"
	c.made = {"bowl": {}, "nest": {}}
	c.cared = 1
	c.want = "water"
	c.pleased = true
	var open := Tasks.open(sim, main.words)
	var mine: Array = open.filter(func(t: Dictionary) -> bool: return t.id == "kin_%d" % int(c.uid))
	check(mine.size() == 1 and Tasks.next_step(mine[0]).is_empty(), "nothing more can be done for it today")
	main.hopes.open_page()
	await wait(1.0)
	var page: HopePage = main.hopes.page
	var lines := page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.get_meta("says", ""))
	check(open.all(func(t: Dictionary) -> bool: return t.title in lines), "everything in mind has a line: %s" % [lines])
	var small := page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == main.words.mind.for_today)
	check(small, "and it says that is all for today")
	page._unrolled = mine[0].id
	page._lay(false)
	await wait(0.5)
	await picture("mind_for_today")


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
