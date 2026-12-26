extends "res://tests/faults.gd"
## Several homes on one phone: started again, gone between, brought back from copies, with the game closed anywhere in between.
## Each home has a number that only goes up as it is played, so an older copy in its place, or a mix of two, is seen.
##   scripts/test.py faults_homes        SEED=5 STEPS=200 ONLY=anything_in_any_order scripts/test.py faults_homes

const Phone := preload("res://tests/backup_test.gd")
const DAY := 86400

var cloud := {}
var best := {}  ## Home to the highest number it was ever saved with, and has to have still.
var number := 0


func a_home(id: String) -> Dictionary:
	var s := Homes.early()
	s.save_id = id
	s.crab.name = id
	s.bag.materials.stone = 0
	s.last_seen_utc = GameClock.time() - 60.0
	return s


## The home that is open is played a little, so it can be told from every copy before.
func play() -> void:
	number += 1
	sim.state.bag.materials.stone = number
	sim.dirty = true
	best[str(sim.state.save_id)] = number


func stone(state: Dictionary) -> int:
	return int(state.get("bag", {}).get("materials", {}).get("stone", 0))


## A phone with nothing on it but these homes, the last of them open.
func fresh_phone(ids: Array, with_icloud := false) -> void:
	main.save_file.kept()
	sweep()
	cloud.clear()
	best.clear()
	if main.backup.apple:
		main.backup.apple.free()
		main.backup.apple = null
	main.backup._before = {}
	main.backup._on_purpose = false
	main.backup.copies = HomeCopies.new()
	main.backup._looked = false
	if with_icloud:
		var apple := Phone.Pretend.new()
		apple.cloud = cloud
		main.backup.apple = apple
		main.backup.add_child(apple)
		apple.happened.connect(main.backup._on_apple)
		FileAccess.open(notes(), FileAccess.WRITE).store_string('{"on": true}')
	for id: String in ids:
		if id != ids[0]:
			main.save()
			main.backup.put_by()
		main.save_file.erase()
		main.save_file.write(a_home(id))
		reopen(false)
		play()
		main.save()


func notes() -> String:
	return path.get_basename() + "_backup.json"


func sweep() -> void:
	for folder: String in [path.get_basename() + "_spares", path.get_basename() + "_kept"]:
		for file in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
			DirAccess.remove_absolute(folder + "/" + file)
	for file: String in [path, path + ".last", path + ".new", notes(), notes() + ".new"]:
		DirAccess.remove_absolute(file)


## The game is ended where it stands, and started again from what is on the phone.
func reopen(settle := true) -> void:
	main.save_file.kept()
	main.save_file = SaveFile.new(path)
	main.backup.copies = HomeCopies.new()
	main.backup._before = {}
	main.backup._on_purpose = false
	main.backup._looked = false
	main.swap_home(0.0)
	sim = main.sim
	main._close_for = 0.0
	if settle:
		await process_frame
		await process_frame


## Everything the player can open, and the home that is open: home to the highest number.
func reachable() -> Dictionary:
	var out := {}
	var states := [sim.state]
	for copy: Dictionary in main.backup.homes():
		var state := HomeCopies.open(copy)
		check(str(state.get("save_id", copy.home)) == copy.home and (state.is_empty() or state.crab.name == copy.crab), "a home in the list is the one it says")
		states.append(state)
	for state: Dictionary in states:
		if not state.is_empty():
			var id := str(state.save_id)
			out[id] = maxi(out.get(id, -1), stone(state))
	return out


func none_lost(when: String) -> bool:
	var there := reachable()
	var good := true
	for id: String in best:
		if there.get(id, -1) < best[id]:
			good = false
			check(false, "%s: %s is there as it was at %d, not %d" % [when, id, there.get(id, -1), best[id]])
	return good


func entry(id: String, at_number := -1) -> Dictionary:
	for copy: Dictionary in main.backup.homes():
		if copy.home == id and (at_number < 0 or stone(HomeCopies.open(copy)) == at_number):
			return copy
	return {}


func go_to(copy: Dictionary) -> void:
	main.backup.take(copy)
	sim = main.sim
	main._close_for = 0.0
	main.hud.close()


func a_week_goes_by() -> void:
	for i in 9:
		GameClock._test_start += DAY
		await wait(1.2)
		play()
		main.save()
		main.backup.put_away()
		await wait(0.3)
	GameClock._test_start -= 9 * DAY


# --- One at a time ------------------------------------------------------------------------------------------------


## The phone would not give the home up for a moment, the player began a new one, and by the second save the old one was gone:
## by then it could be read again, so it wasn't put aside.
func case_a_home_that_could_not_be_read_for_a_moment() -> void:
	for how: String in ["new", "older day", "another"]:
		fresh_phone(["Other", "Mine"] if how == "another" else ["Mine"])
		sim.state.last_seen_utc -= 3600.0
		main.save_file.write(sim.state)
		var whole := FileAccess.get_file_as_string(path)
		if how == "older day":
			DirAccess.make_dir_recursive_absolute(path.get_basename() + "_kept")
			var older := SaveFile.decode(whole)
			older.bag.materials.stone = 0
			FileAccess.open(path.get_basename() + "_kept/day_2026-01-01.json", FileAccess.WRITE).store_string(SaveFile.encode(older))
		DirAccess.remove_absolute(path + ".last")
		FileAccess.open(path, FileAccess.WRITE).store_string("locked")
		if how == "older day":  # The game saves as soon as that is open.
			var opened: Dictionary = main.save_file.read()
			FileAccess.open(path, FileAccess.WRITE).store_string(whole)
			main.save_file.write(opened)
			main.save_file.write(opened)
			none_lost(how)
			continue
		main.swap_home(0.0)
		sim = main.sim
		FileAccess.open(path, FileAccess.WRITE).store_string(whole)
		if how == "new":
			main.keeper._begin()
		elif how == "another":
			go_to(entry("Other"))
		for i in 3:
			main.save()
		none_lost(how)
	fresh_phone(["Mine"])


## A home put by while the clock was ahead counted as the newest for good, and what was played after that made room for it.
func case_put_by_while_the_clock_was_ahead() -> void:
	fresh_phone(["Third", "Mine", "Other"])
	var ahead := a_home("Mine")
	ahead.last_seen_utc += 300.0 * DAY
	var copy: Dictionary = main.backup.copies.wrap(ahead, "iPhone")
	copy.writer = "ahead"
	main.backup._put_by(copy)
	go_to(copy)
	for i in 16:
		play()
		main.save()
		sim.state.last_seen_utc += 5.0 * i
		main.save_file.write(sim.state)
		go_to(entry("Other" if i % 2 == 0 else "Third"))
	none_lost("after going between two others")
	check(main.backup.spares().size() <= Backup.SPARES, "and no more are kept than before: %d" % main.backup.spares().size())


## And its row on the page of homes went to how it was then, not to how it was left.
func case_a_home_opens_as_it_was_left_whatever_the_clock_said() -> void:
	fresh_phone(["Mine", "Other"])
	var clock := GameClock._test_start
	go_to(entry("Mine"))
	GameClock._test_start += 200.0 * DAY
	await wait(1.2)
	play()
	go_to(entry("Other"))
	GameClock._test_start = clock + 60.0
	await wait(1.2)
	go_to(main.backup.by_home()[0][0])
	play()
	go_to(entry("Other"))
	var mine: Array = main.backup.by_home().filter(func(days: Array) -> bool: return days[0].home == "Mine")
	check(mine.size() == 1 and stone(HomeCopies.open(mine[0][0])) == best.Mine, "Mine is in the list once, as it was left")
	GameClock._test_start = clock
	await wait(1.2)


## An older day was opened for a look. The home as it really was is not something to clear away after ten more swaps.
func case_an_older_day_opened_for_a_look() -> void:
	fresh_phone(["Other", "Mine"])
	var early: Dictionary = main.backup.copies.wrap(sim.state.duplicate(true), "iPhone")
	early.at -= 3 * DAY
	for i in 5:
		play()
	main.save()
	var real := number
	go_to(early)
	for i in 14:
		main.save()
		sim.state.last_seen_utc += 5.0 * (i + 1)
		var to: Array = main.backup.homes().filter(func(c: Dictionary) -> bool: return c.home != str(sim.state.save_id))
		go_to(to[0])
	check(not entry("Mine", real).is_empty(), "the home as it was before that is still there")


## The game was ended between the notes and the home, so the notes were another home's.
func case_notes_that_belong_to_another_home() -> void:
	fresh_phone(["Mine"], true)
	await wait(1.0)
	var far := HomeCopies.new()
	far.writer = "ipad"
	var theirs := far.wrap(a_home("Theirs"), "iPad")
	theirs.at -= 9 * DAY
	cloud[HomeCopies.key_of(theirs)] = JSON.stringify(theirs)
	main.backup.apple.sync()
	await wait(1.0)
	main.backup.copies.opened(theirs)
	main.backup._notes.home = "Theirs"
	main.backup._write_notes()
	await reopen()
	await wait(1.0)
	await a_week_goes_by()
	check(cloud.values().any(func(t: String) -> bool: return HomeCopies.read(t).home == "Theirs"), "the only copy of the other home is still in iCloud")


## No room for the notes when starting again: the new home went to iCloud under the old one's name, over its copy.
func case_starting_again_with_no_room_for_the_notes() -> void:
	fresh_phone(["Mine"], true)
	await wait(1.0)
	main.backup._changed = true
	main.backup.put_away()
	check(cloud.size() == 1, "there is a copy")
	DirAccess.make_dir_absolute(notes() + ".new")
	main.start_again()
	sim = main.sim
	DirAccess.remove_absolute(notes() + ".new")
	sim.mark_seen("water")
	main.mode = main.Mode.HOME
	await wait(1.0)
	main.backup._changed = true
	main.backup.put_away()
	check(cloud.values().any(func(t: String) -> bool: return HomeCopies.read(t).home == "Mine"), "it is still in iCloud")


## Days of every home on the phone are kept together. One of another home was opened as if it came from the home that was
## open, whose copies in iCloud then counted as its own and were cleared away after a week.
func case_a_kept_day_of_another_home() -> void:
	fresh_phone(["Mine"], true)
	await wait(1.0)
	main.backup._changed = true
	main.backup.put_away()
	var other := a_home("Other")
	other.last_seen_utc -= DAY
	DirAccess.make_dir_recursive_absolute(path.get_basename() + "_kept")
	FileAccess.open(path.get_basename() + "_kept/day_2026-01-01.json", FileAccess.WRITE).store_string(SaveFile.encode(other))
	go_to(entry("Other"))
	check(str(sim.state.save_id) == "Other", "it opens")
	await a_week_goes_by()
	check(cloud.values().any(func(t: String) -> bool: return HomeCopies.read(t).home == "Mine"), "the copy of the first is still in iCloud")


# --- In any order -------------------------------------------------------------------------------------------------


## Plays, starts again, goes between homes and copies, damages a file, fills the phone, moves the clock and ends the game,
## in any order. Every home must still be there afterwards as it was last saved.
func case_anything_in_any_order() -> void:
	var steps := int(OS.get_environment("STEPS")) if OS.has_environment("STEPS") else 60
	var clock := GameClock._test_start
	var dice := RandomNumberGenerator.new()
	dice.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7
	for with_icloud: bool in [false, true]:
		fresh_phone(["One", "Two", "Three"], with_icloud)
		var done := []
		var filed := {}
		for i in steps:
			var what: String = ["play", "play", "play beside", "new", "go", "go", "older", "file", "file back", "end", "end unsaved", "clock", "away", "full", "damage"][dice.randi() % 15]
			done.append(what)
			GameClock._test_start += 3.0  # Copies are told apart by the second.
			var list: Array = main.backup.homes()
			match what:
				"play":
					play()
					main.save()
				"play beside":  # And whatever comes next comes while that is still being written.
					play()
					main.save(true)
				"new":
					play()
					main.start_again()
					sim = main.sim
					sim.mark_seen("water")
					main.set_mode(main.Mode.HOME)
					sim.state.crab.name = "Crab %d" % number
					play()
					main.save()
				"go":
					var last := {}
					for copy: Dictionary in list:
						if copy.home != str(sim.state.save_id) and stone(HomeCopies.open(copy)) == best.get(copy.home, -1):
							last[copy.home] = copy
					if not last.is_empty():
						play()
						go_to(last.values()[dice.randi() % last.size()])
						play()  # From here on it is newer than what was opened.
						main.save()
				"older":
					if not list.is_empty():
						play()
						go_to(list[dice.randi() % list.size()])
						main.save()
				"file":
					if main.backup.copies.writer == "":
						main.backup.copies.writer = HomeCopies.new_name()
					filed = main.backup.copies.wrap(Rooms.whole(sim).duplicate(true), "iPhone")
				"file back":
					if not filed.is_empty():
						play()
						go_to(HomeCopies.read(JSON.stringify(filed)))
						main.save()
				"end":
					main.save()
					await reopen()
				"end unsaved":
					await reopen()
				"clock":
					GameClock._test_start += [-3.0, -1.0, 0.1, 1.0, 1.0, 2.0][dice.randi() % 6] * DAY
					await wait(1.2)
				"away":
					main.backup._changed = true
					main.backup.put_away()
				"full":  # The home can't be written, or the notes can't, while another is opened.
					var blocked: String = [path + ".new", notes() + ".new"][dice.randi() % 2]
					main.save()
					DirAccess.make_dir_absolute(blocked)
					if not list.is_empty():
						go_to(list[dice.randi() % list.size()])
					DirAccess.remove_absolute(blocked)
					main.save()
				"damage":  # The newest of the three files, as a phone that lost its power leaves it.
					main.save()
					main.save()
					FileAccess.open(path, FileAccess.WRITE).store_string(FileAccess.get_file_as_string(path).left(500))
					await reopen()
			main.save_file.kept()
			await wait(0.1)
			main.hud.close()
			if not none_lost("%s, step %d: %s" % ["iCloud" if with_icloud else "no iCloud", i, " > ".join(done.slice(-12))]):
				break
	GameClock._test_start = clock
	await wait(1.0)
