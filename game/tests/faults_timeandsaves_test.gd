extends "res://tests/faults.gd"
## Faults once found in what is kept from day to day, whatever the clock does and wherever the game is closed.
##   scripts/test.py faults_timeandsaves

const DAY := 86400.0


## A home some months in that was closed a moment ago, so that it opens in the same visit.
func settled(more := {}) -> Dictionary:
	var s := Homes.full(sim.content)
	var now := GameClock.time()
	s.crab.place = "long_sand"
	s.crab.next_place = "river_mouth"
	s.last_seen_utc = now - 60.0
	s.merge(more, true)
	return s


# --- The clock ----------------------------------------------------------------------------------------------------


## After a trip with the clock half a year ahead, no new day was counted until that date came round. Whoever played every day
## learnt nothing new to make in all that time.
func case_new_things_to_make_after_the_clock_was_ahead() -> void:
	await open_home(settled())
	await clock_moves(200.0 * DAY)
	await clock_moves(-200.0 * DAY)
	var days := Patterns.days_played(sim)
	for i in 3:
		await put_away(24.0)
		await wait(1.5)
	check(Patterns.days_played(sim) == days + 3, "three more days have been played, not %d" % (Patterns.days_played(sim) - days))


## A flat phone wakes up decades ago. Everything people had ever told or asked then moved back there for good, and so did the
## day written on a cup that one of them had given back.
func case_what_people_told_keeps_its_date() -> void:
	var now := GameClock.time()
	var moment: String = Folk.moments().keys().filter(func(id: String) -> bool: return Folk.moments()[id].get("gives", {}).has("cup"))[0]
	var cup: String = Folk.moments()[moment].gives.cup
	var told := floorf(now - 40.0 * DAY)
	await open_home(settled({"favours": {"asked": {}, "done": {}, "told": {moment: told}, "visit": 0, "owed": []}}))
	check(not Cups.has(sim, cup), "the cup is still to come")
	await clock_moves(1.1e9 - main.clock.now())
	await clock_moves(now + 100.0 - main.clock.now())
	check(Cups.has(sim, cup) and absf(sim.state.cups_utc[cup] - told) < 2.0, "the cup has the day it was given back on it, not %s" % Time.get_date_string_from_unix_time(int(sim.state.cups_utc.get(cup, 0.0))))


## A phone sets its clock right by part of a second, and a drawing in the sand was gone, as if the crab had walked on.
func case_a_drawing_stays_when_the_clock_is_put_right() -> void:
	await open_home(settled())
	var sand: Pastime = main.pastimes.all.filter(func(p: Pastime) -> bool: return p.id == "sand")[0]
	await until(func() -> bool: return sand.kept().has("stop"), "there is sand to draw in", 20.0)
	sand._keep_line(SandRelief.line_of(PackedVector3Array([Vector3(40, 40, 3), Vector3(60, 60, 3), Vector3(80, 40, 3)])))
	for by: float in [-0.4, -0.7, -3600.0]:
		await clock_moves(by)
		await wait(6.0)
		check(sand.kept().lines.size() == 1, "it is there after the clock went %s seconds" % by)
	await put_away(-1.0 / 3600.0)
	await close_and_open()
	check(sand.kept().lines.size() == 1, "and when the game is opened again")


## A clock put back over midnight made one evening with the giant crab count as two or three.
func case_an_evening_with_the_crab_counts_once() -> void:
	await open_home(settled())
	await clock_moves(DAY - fposmod(main.clock.now(), DAY) + 5.0)
	sim.scratch()
	await wait(2.5)
	var days := Bond.days(sim)
	await clock_moves(-60.0)
	sim.scratch()
	await wait(2.5)
	await clock_moves(60.0)
	sim.scratch()
	await wait(2.5)
	check(Bond.days(sim) == days, "one evening is one day, not %d" % (Bond.days(sim) - days + 1))


# --- What is owned ------------------------------------------------------------------------------------------------


## Somebody who painted a great many pictures and kept them all lost the first ones: the frames were still there, with the
## picture in them that every frame comes with.
func case_every_painting_that_is_kept_stays_painted() -> void:
	var state := settled({"paintings": [], "paintings_made": 0})
	state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "easel")
	state.home.plants = []
	await open_home(state)
	if sim.state.home.items.is_empty():  # Whether it found room in a full garden is up to chance.
		sim.state.bag.stored_items.append({"id": "easel", "from_place": "long_sand", "skin": null})
		sim.place_stored("easel", Vector2i(3, 0), 0, main.clock.now())
		main.home.refresh()
	var easel: Dictionary = {}
	for item: Dictionary in sim.state.home.items:
		if item.id == "easel":
			easel = item
	check(not easel.is_empty(), "there is an easel")
	var craft: Node = main.furniture.sets.craft
	for i in Paintings.MOST + 4:
		await craft._at_easel(int(easel.uid))
		await until(func() -> bool: return craft._easel_t <= 0.0, "a picture is painted")
		await craft._at_easel(int(easel.uid))
	await close_and_open()
	var kept: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "painting" and i.get("look") is Dictionary)
	check(kept.size() == Paintings.MOST + 4, "all %d are in the satchel" % kept.size())
	for painting: Dictionary in kept:
		check(not Paintings.by_id(sim, painting.look.painting).is_empty(), "%s is still what was painted" % painting.look.painting)


## What the gull had left was not told if the game was closed just then, and the home was said to have been damaged.
func case_what_the_gull_left_is_told_next_time() -> void:
	var state := settled()
	state.tales.gull_news = {"took": "finger_lime", "left": "k_key"}
	check(Mend.home(state.duplicate(true), sim.content, GameClock.time()).is_empty(), "there is nothing to mend")
	await open_home(state)
	check(main.nipper._small_news.any(func(line: String) -> bool: return main.words.tales.odd.k_key in line), "Nipper has it to tell")


## The crab only woke up for the player if the phone had kept the game open. Opened afresh, it was simply awake.
func case_the_crab_wakes_when_the_game_is_opened_after_hours() -> void:
	await open_home(settled())
	main.save()
	main.swap_home(main.clock.skipped + 60.0)
	check(main.moods._waking < 0.0, "after a minute it is still awake")
	main.save()
	main.swap_home(main.clock.skipped + 5.0 * 3600.0)
	check(main.moods._waking >= 0.0 and main.crab.asleep > 0.0, "after five hours it is asleep, and wakes")
	await until(func() -> bool: return main.moods._waking < 0.0 and main.crab.asleep <= 0.0, "it has found you", 20.0)
