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
