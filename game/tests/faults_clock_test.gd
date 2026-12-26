extends "res://tests/faults.gd"
## Whatever the phone's clock does, once it is right again nothing waits, is lost or happens twice because of it.
##   scripts/test.py faults_clock

const DAY := 86400.0


## A phone sets its clock right by part of a second now and then. An animal on its first look round was then taken to have
## come on an earlier visit, and was gone the next time the garden was drawn. The whale waited for the old date as well.
func case_a_first_guest_stays_when_the_clock_is_put_right() -> void:
	var state := Homes.early()
	state.last_seen_utc = GameClock.time() - 9.0 * 3600.0
	state.creatures = {}
	await open_home(state)
	var here: Array = main.home.animals.keys()
	check(here.size() == 1, "an animal has come to look round")
	var since: float = main.clock.now() - sim.state.visit.started_utc
	await clock_moves(-0.5)
	main.turn_light()
	check(main.home.animals.keys() == here, "it is still there")
	await clock_moves(-3.0 * DAY)
	check(main.clock.now() - sim.state.visit.started_utc >= since, "the visit is as long as it was")


## The same small correction laid what the tide had brought somewhere else on the beach, before the player's eyes.
func case_a_find_stays_put_when_the_clock_is_put_right() -> void:
	var state := Homes.full(sim.content)
	state.crab.place = "long_sand"
	state.crab.next_place = "river_mouth"
	state.last_seen_utc = GameClock.time() - 60.0
	state.tides.merge({"now": "sandcastle", "drawn_utc": GameClock.time() - 3600.0, "done": false}, true)
	await open_home(state)
	await go_ashore()
	var at: Vector2i = main.tides._find_tile
	check(at.x >= 0, "there is a sandcastle")
	for i in 3:
		await clock_moves(-0.3)
		check(main.tides._find_tile == at, "it stays at %s" % at)
	await go_home()


## A home begun while the clock was half a year ahead got no whale and no iceberg until the real date caught up.
func case_a_home_begun_with_the_clock_ahead() -> void:
	await open_home()
	await clock_moves(-200.0 * DAY)
	var age: float = main.clock.now() - sim.state.created_utc
	check(age >= 0.0 and age < 60.0, "it is as old as it was, not %d days" % (age / DAY))


## Places visited while the clock was ahead counted as just left until that date, so the crab ignored any wish to go there.
func case_the_crab_still_listens_after_the_clock_was_ahead() -> void:
	var state := Homes.full(sim.content)
	var now := GameClock.time()
	var next: Array = sim.content.neighbours(state.crab.place)
	state.crab.favourite_area = "none"
	for place: String in sim.content.places:
		state.crab.last_visit_utc[place] = now - 9.0 * DAY
		state.crab.whims[place] = 0.0
	state.crab.last_visit_utc[next[0]] = now - 220.0 * DAY  # The only one from before the clock was changed.
	state.crab.next_place = next[0]
	state.last_seen_utc = now - 60.0
	await open_home(state)
	await clock_moves(-200.0 * DAY)
	check(sim.go_to(next[1], main.clock.now()), "it goes where the player would like")
	for place: String in next:
		check(sim.state.crab.last_visit_utc[place] <= main.clock.now(), "it has been to %s already" % place)


## A home saved by an earlier build with the clock ahead already has such dates in it.
func case_a_home_that_still_has_days_to_come_in_it() -> void:
	var state := Homes.full(sim.content)
	state.created_utc = GameClock.time() + 100.0 * DAY
	state.crab.last_visit_utc.long_sand = GameClock.time() + 90.0 * DAY
	await open_home(state)
	check(sim.state.created_utc <= main.clock.now() and sim.state.crab.last_visit_utc.long_sand <= main.clock.now(), "they are behind us now")


## A flat phone wakes up decades ago. Every date in the tide book went back with it, for good: "Came on 3 December 2026 and
## once more, on 14 November 2001."
func case_the_tide_book_keeps_its_dates() -> void:
	var state := Homes.full(sim.content)
	state.last_seen_utc = GameClock.time() - 60.0
	await open_home(state)
	var tides: Dictionary = sim.state.tides.last_utc.duplicate()
	var begun: float = sim.state.created_utc
	for away: float in [main.clock.now() - 1.003e9, 10.0 * DAY]:
		await clock_moves(-away)
		await clock_moves(away)
		check(sim.state.tides.last_utc == tides, "the days things came are the same")
		check(sim.state.created_utc == begun, "and the day the home was begun")


## A small correction of the clock counted as the caves having sung, so that nobody heard them for that whole stop.
func case_the_caves_still_sing_when_the_clock_is_put_right() -> void:
	var state := Homes.full(sim.content)
	state.crab.place = "sounding_caves"
	state.crab.next_place = sim.content.neighbours("sounding_caves")[0]
	state.wonders.erase("cave_song")
	state.tales.sung_utc = GameClock.time() - 12.0 * DAY
	check(state.home.items.any(func(i: Dictionary) -> bool: return i.id == "shell_chime"), "a chime hangs at home")
	await open_home(state)
	await clock_moves(-0.5)
	await clock_moves(30.0)  # They wait until the player has settled in.
	check(sim.state.wonders.has("cave_song"), "the caves sing")
	var sung: float = sim.state.crab.arrived_utc
	await clock_moves(-0.5)
	check(sim.state.tales.sung_utc == sim.state.crab.arrived_utc and sung > sim.state.crab.arrived_utc, "and once a stop is enough")


## A clock put back over midnight made the same day with a small crab count twice, so it grew sooner than it should.
func case_a_day_gone_back_over_counts_once() -> void:
	await open_home(Homes.full(sim.content))
	var c: Dictionary = sim.crabs.out()[0]
	sim.crabs.be_kind(c, main.clock.now())
	await clock_moves(DAY)
	sim.crabs.be_kind(c, main.clock.now())
	var had := int(c.shared)
	await clock_moves(-DAY)
	sim.crabs.be_kind(c, main.clock.now())
	check(int(c.shared) == had, "nothing is added for the day before")
	await clock_moves(DAY)
	sim.crabs.be_kind(c, main.clock.now())
	check(int(c.shared) == had + 2, "the next day counts as it always did")


## In Newfoundland and the Marquesas the light and the dates were an hour out. The game asks the phone for its zone only
## once, so another one is started for each.
func case_half_hour_zones() -> void:
	for zone: Array in [["America/St_Johns", -3.5], ["Pacific/Marquesas", -9.5], ["America/New_York", -5.0], ["Asia/Kathmandu", 5.75], ["Pacific/Kiritimati", 14.0]]:
		var said := []
		OS.execute("env", ["TZ=" + zone[0], OS.get_executable_path(), "--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/zone.gd"], said)
		check("zone %s" % (zone[1] * 3600.0) in said[0], "%s is %s hours from UTC, and the game says: %s" % [zone[0], zone[1], said[0].strip_edges()])


## The giant crab's days began at midnight in Greenwich: an evening and the next morning in New York counted as one.
func case_the_giant_crab_counts_the_days_where_you_are() -> void:
	var said := []
	OS.execute("env", ["TZ=America/New_York", OS.get_executable_path(), "--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/zone.gd", "--", "days"], said)
	check("days 2" in said[0], "an evening and the next morning are two days, and the game says: %s" % said[0].strip_edges())


## Homes by the rules alone, which is quick. Each lives through a week or two while the phone's clock is put wrong, both ways
## and by anything from a second to years, or wakes up in 1970. An hour after it is right, no wait is longer than it would be.
func case_no_wait_grows_whatever_the_clock_does() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for run in 60:
		var home := Sim.new(sim.content, run + 1)
		var now := GameClock.time() + luck.randf() * 400.0 * DAY
		var off := [0.0, luck.randf_range(-200.0, 400.0) * DAY][run % 2] as float
		home.start_new(now + off)
		for i in 12:
			_an_evening(home, now + off, luck)
			now += luck.randf_range(0.02, 40.0) * 3600.0
			off = [0.0, luck.randf_range(-60.0, 60.0), luck.randf_range(-30.0, 30.0) * 3600.0, luck.randf_range(-40.0, 40.0) * DAY,
					luck.randf_range(-1000.0, 1000.0) * DAY, 1000.0 - now][luck.randi() % 6]
			_goes_on(home, now + off, luck.randf() < 0.5)
		_goes_on(home, now, true)
		for minute in 60:
			home.tick(now + minute * 60.0)
		for line in _too_long(home, now + 3600.0):
			check(false, "home %d: %s" % [run, line])


## A clock put back is no different from one that was never wrong, but for the dates.
func case_a_home_whose_clock_goes_back_lives_as_its_twin_does() -> void:
	for run in 30:
		var lives := []
		for back: float in [0.0, 90.0 * DAY]:
			var luck := RandomNumberGenerator.new()
			luck.seed = run + 1
			var home := Sim.new(sim.content, run + 1)
			var now := GameClock.time() + 200.0 * DAY
			var changes := luck.randi_range(1, 11)
			home.start_new(now)
			for i in 12:
				_an_evening(home, now, luck)
				if i == changes:
					now -= back
					home.tick(now + 1.0)
				now += luck.randf_range(0.1, 40.0) * 3600.0
				_goes_on(home, now, luck.randf() < 0.5)
			var s := home.state
			lives.append([s.crab.place, s.crab.next_place, s.crab.walks, s.visit.number, s.bag, s.creatures.keys(), s.wonders.keys(), s.tides.now, s.tides.letters,
					s.berg.place, s.crabs.meetings, s.crabs.mine.map(func(c: Dictionary) -> String: return "%s %s" % [c.kind, c.shared]),
					s.home.plants.map(func(p: Dictionary) -> String: return "%s %s %s" % [p.id, p.stage, roundi((float(p.gift_ready_utc) if p.gift_ready_utc != null else now) - now)])])
		for i: int in lives[0].size():
			check(str(lives[0][i]) == str(lives[1][i]), "home %d: %s, not %s" % [run, str(lives[1][i]).left(120), str(lives[0][i]).left(120)])


func _goes_on(home: Sim, now: float, opened: bool) -> void:
	if opened or now - home.state.last_seen_utc > 120.0:
		home.resume(SaveFile.decode(SaveFile.encode(home.state)), now)
	else:
		home.tick(now)


## A little of everything that has to be waited for.
func _an_evening(home: Sim, now: float, luck: RandomNumberGenerator) -> void:
	for i in 40:
		home.tick(now + i)
	now += 40.0
	var place: String = home.state.crab.place
	if home.go_ashore(now):
		home.crabs.waiting_at(place, now, "day")
		if not home.crabs.meet(place, now).is_empty():
			home.crabs.bring_home(place, now)
		for i: int in home.state.places[place].spots.size():
			home.take(place, i, now)
		Tides.meet(home, now)
		home.come_home(now)
	for plant: Dictionary in home.state.home.plants:
		home.care(plant, now)
		home.pick(plant, now)
	for id: String in home.state.bag.seeds.keys():
		home.plant_seed(id, Vector2i(luck.randi_range(0, 5), luck.randi_range(0, 5)), now)
	Kitchen.eaten(home, now, "ginger_tea")
	home.go_to(home.content.neighbours(place)[0], now)
	if luck.randf() < 0.3:
		home.ask_to_stay(now)


func _too_long(home: Sim, now: float) -> PackedStringArray:
	var s := home.state
	var hour := 3600.0
	var rules: Dictionary = home.content.rules
	var out := PackedStringArray()
	var waits := [["the crab's stay", s.crab.leaves_utc, (rules.crab_own_stay_hours[1] + rules.crab_stay_adds_hours) * hour], ["the crab's rest", s.crab.rest_until_utc, rules.crab_rest_minutes * 60.0],
			["the home's beginning", s.created_utc, 0.0], ["the visit", s.visit.started_utc, 0.0], ["the last tide", s.tides.drawn_utc, 0.0], ["the meal", s.kitchen.fed_until_utc, Kitchen.FED], ["what the meal adds", s.kitchen.good_utc.drink, Kitchen.FED],
			["the iceberg's stay", s.berg.until_utc, Berg.STAYS], ["the next iceberg", s.berg.next_utc, Berg.EVERY]]
	for plant: Dictionary in s.home.plants:
		waits.append(["growing", plant.stage_ready_utc, home._stage_seconds(plant.id)])
		waits.append(["bearing", plant.gift_ready_utc, home.content.plants[plant.id].bear_hours * hour])
	for place: String in s.places:
		waits.append(["the beach", s.places[place].refills_utc, rules.gathering.beach_back_minutes / 60.0 * hour])
	for place: String in s.crab.last_visit_utc:
		waits.append(["the crab's last visit", s.crab.last_visit_utc[place], 0.0])
	for id: String in s.tides.last_utc:
		waits.append(["a tide met", s.tides.last_utc[id], 0.0])
	for id: String in s.creatures:
		waits.append(["an animal", s.creatures[id].since_utc, 0.0])
	for w: Dictionary in s.crabs.waiting.values():
		waits.append(["a small crab", w.from_utc, 0.0])
	for shot: Dictionary in s.home_snapshots:
		waits.append(["a picture of the home", shot.t, 0.0])
	for w: Array in waits:
		if w[1] != null and float(w[1]) - now > float(w[2]) + 1.0:
			out.append("%s is %.1f hours too long" % [w[0], (float(w[1]) - now - w[2]) / hour])
	return out
