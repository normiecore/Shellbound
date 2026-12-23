extends "res://tests/faults.gd"
## Whatever the phone's clock does, once it is right again nothing waits, is lost or happens twice because of it.
##   scripts/test.py faults_clock

const DAY := 86400.0


## Moves the phone's clock while the game is open, and lets the game notice.
func clock_moves(by: float) -> void:
	main.clock.skipped += by
	await wait(2.5)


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
	check(sim.nudge(next[1], main.clock.now()).listened, "it goes where the player would like")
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
