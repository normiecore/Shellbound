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
