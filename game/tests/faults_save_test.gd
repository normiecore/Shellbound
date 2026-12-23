extends "res://tests/faults.gd"
## Homes are never lost, and only change for another when the player asks.
##   scripts/test.py faults_save


## The home being left used to save itself on its way out, over the one about to be opened, if anything had just changed.
func case_start_again_just_after_a_change() -> void:
	await open_home(Homes.early())
	sim.scratch()
	main.start_again()
	check(main.mode == main.Mode.WAKING and sim.state.steps_seen.is_empty(), "starting again starts again")
	check(main.save_file.read().save_id == sim.state.save_id, "and the new home is the one that is saved")


func case_open_another_home_just_after_a_change() -> void:
	await open_home(Homes.early())
	var other := Homes.early()
	other.save_id = "another"
	sim.scratch()
	main.save_file.write(other)
	sim.scratch()
	main.swap_home(0.0)
	check(sim.state.save_id == "another", "the home that was put in the file is the one that opens")


# --- The file ----------------------------------------------------------------------------------------------------


func _put(file: String, text: String) -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clean(at: String) -> void:
	for file: String in [at, at + ".new", at + ".last"]:
		if DirAccess.dir_exists_absolute(file) or FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	for folder: String in [at.get_basename() + "_kept", at.get_basename() + "_spares"]:
		for name in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
			DirAccess.remove_absolute(folder + "/" + name)


## A home as it was `ago` seconds before now, with a name to know it by.
func _home(id: String, ago := 0.0) -> Dictionary:
	var h := Homes.early()
	h.merge({"save_id": id, "last_seen_utc": GameClock.time() - ago}, true)
	return h


## A home whose owner has met Nipper, so nobody has anything to say on opening it.
func _settled() -> Dictionary:
	var h := Homes.early()
	h.steps_seen.append_array(["nipper", "packed", "sky", "dressed"])
	h.crab.name = "Biscuit"
	return h


## The phone can stop the game after any step of a save. Whatever is on it then, a home opens and it is one of the two.
func case_ended_in_the_middle_of_a_save() -> void:
	var at := "user://faults_files.json"
	var old := SaveFile.encode(_home("old", 5.0))
	var new := SaveFile.encode(_home("new"))
	for cut: int in [0, 1, 200, new.length() / 2, new.length() - 1]:
		_clean(at)
		_put(at, old)
		_put(at + ".new", new.left(cut))
		check(SaveFile.new(at).read().save_id == "old", "ended after %d letters, the last good home opens" % cut)
		_clean(at)
		_put(at + ".last", old)
		_put(at, new.left(cut))
		check(SaveFile.new(at).read().save_id == "old", "a file of %d letters is passed over for the one before" % cut)
	_clean(at)
	_put(at + ".last", old)
	_put(at + ".new", new)
	var file := SaveFile.new(at)
	check(file.read().save_id == "new", "ended between the two steps of taking the old one's place, the new one opens")
	check(file.write(_home("newer")) and SaveFile.new(at).read().save_id == "newer", "and it can be saved over")
	_clean(at)


## A home that could not be read used to be saved over with a new one, twice, and was gone.
func case_a_file_that_cannot_be_read_is_never_thrown_away() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	_put(at, "not a home")
	_put(at + ".last", "nor this")
	var file := SaveFile.new(at)
	check(file.read().is_empty() and file.went == SaveFile.Went.UNREAD, "neither can be read")
	for i in 3:
		check(file.write(_home("begun")), "a new home is saved")
	check(file.kept().any(func(f: String) -> bool: return FileAccess.get_file_as_string(f) == "not a home"), "what could not be read is still there")
	_put(at, SaveFile.encode(_home("tomorrow")).replace("\"save_version\": 1", "\"save_version\": 2"))
	DirAccess.remove_absolute(at + ".last")
	check(file.read().is_empty() and file.went == SaveFile.Went.NEWER, "a home from a later version is not opened")
	check(file.write(_home("begun")) and file.kept().any(func(f: String) -> bool: return "tomorrow" in FileAccess.get_file_as_string(f)), "nor lost")
	_clean(at)


func case_a_copy_of_each_of_the_last_days() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var file := SaveFile.new(at)
	file.build = "20261223.1"
	for day in 12:
		for save in 3:
			file.write(_home("%d" % day, (12 - day) * Homes.DAY - save))
	var names := file.kept().map(func(f: String) -> String: return f.get_file())
	check(names.filter(func(n: String) -> bool: return n.begins_with("day_")).size() == SaveFile.DAYS and names.size() == SaveFile.DAYS, "the last %d days are kept: %s" % [SaveFile.DAYS, names])
	file = SaveFile.new(at)
	file.build = "20261224.1"
	file.write(_home("updated", Homes.DAY))
	check(file.kept().any(func(f: String) -> bool: return f.get_file().begins_with("before_") and SaveFile.decode(FileAccess.get_file_as_string(f)).save_id == "11"), "and the home from before a new build")
	_put(at, "")
	_put(at + ".last", "")
	check(not file.read().is_empty() and file.went == SaveFile.Went.BACK, "when both files are gone, an older day opens")
	_clean(at)


## The kept days give way one at a time, so that a phone with no room left goes on saving for as long as it can.
func case_kept_days_make_room() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var file := SaveFile.new(at)
	for day in 6:
		file.write(_home("%d" % day, (6 - day) * Homes.DAY))
	DirAccess.make_dir_absolute(at + ".new")
	for i in 9:
		check(not file.write(_home("full")), "there is no room")
	check(file.kept().size() == 2 and "\"4\"" in FileAccess.get_file_as_string(file.kept()[0]), "the last two days stay: %s" % [file.kept()])
	check(file.read().save_id == "5", "and so does the home")
	_clean(at)


# --- What the player sees ----------------------------------------------------------------------------------------


func case_a_home_that_cannot_be_read_just_now() -> void:
	await open_home(Homes.early())
	main.save()
	var whole := FileAccess.get_file_as_string(path)
	_clean(path)
	_put(path, "locked")
	main.swap_home(0.0)
	sim = main.sim
	await until(func() -> bool: return button(main.words.saving.try_again) != null, "the player is told")
	for i in 4:
		main.save()
	check(FileAccess.get_file_as_string(path) == "locked", "nothing is written over it meanwhile")
	await tap_at(Vector2(195, 200))
	await wait(2.0)
	check(button(main.words.saving.try_again) != null, "and it stays until there is an answer")
	_put(path, whole)
	await press(main.words.saving.try_again)
	await wait(2.0)
	sim = main.sim
	check(main.mode == main.Mode.HOME and sim.state.crab.place == Homes.early().crab.place, "once it can be read it opens")
	_clean(path)
	_put(path, "locked")
	main.swap_home(0.0)
	sim = main.sim
	await until(func() -> bool: return button(main.words.saving.new_for_now) != null, "the player is told again")
	await press(main.words.saving.new_for_now)
	check(main.mode == main.Mode.WAKING and main.save_file.read().save_id == sim.state.save_id, "a new home begins, and is saved")
	check(main.save_file.kept().any(func(f: String) -> bool: return FileAccess.get_file_as_string(f) == "locked"), "with the old one put aside")
	_clean(path)


func case_a_full_phone() -> void:
	await open_home(_settled())
	main.save_file.kept()  # Which waits for the last one to be written.
	DirAccess.make_dir_absolute(path + ".new")  # Nothing can be written there now.
	sim.scratch()
	await until(func() -> bool: return main.hud.is_open() and on_panel().begins_with(main.words.saving.no_room.left(30)), "the player hears that the phone is full")
	await press(main.words.saving.all_right)
	await wait(20.0)
	check(not main.hud.is_open(), "once, not over and over")
	check(main.save_file.read().save_id == sim.state.save_id, "the last good save is still there")
	DirAccess.remove_absolute(path + ".new")
	await until(func() -> bool: return not sim.dirty, "it saves by itself once there is room")
	check(int(main.save_file.read().crab.scratches) == int(sim.state.crab.scratches), "with everything since")


func case_the_home_before_starting_again_can_be_opened() -> void:
	await open_home(_settled())
	main.start_again()
	sim = main.sim
	check(main.mode == main.Mode.WAKING, "a new home begins")
	main.open_settings()
	await press("Homes")
	var there := buttons().filter(func(b: Button) -> bool: return b.text.begins_with("Biscuit"))
	check(there.size() == 2, "the old one, and as it was yesterday, are in Settings, under Homes: %s" % [buttons().map(func(b: Button) -> String: return b.text)])
	if there.size():
		await press(there[0].text)
		await press(main.words.backup.open_it)
		sim = main.sim
		check(main.mode == main.Mode.HOME and sim.state.crab.name == "Biscuit", "and opens from there")
	_clean(path)


# --- Damaged pieces ----------------------------------------------------------------------------------------------


func case_sound_homes_are_left_as_they_are() -> void:
	for h: Dictionary in [Homes.new_home(sim.content), Homes.early(), Homes.full(sim.content)]:
		var was := SaveFile.encode(h)
		var said := Mend.home(h, sim.content, GameClock.time())
		check(said.is_empty() and SaveFile.encode(h) == was, "nothing to mend: %s" % said)


## One wrong piece anywhere could stop the home from opening, for good. ALL=1 tries every piece, which takes minutes.
func case_any_piece_can_be_missing_from_the_game() -> void:
	await open_home(Homes.full(sim.content))
	main.save()
	var whole := FileAccess.get_file_as_string(path)
	var places := []
	_pieces(JSON.parse_string(whole), [], places)
	places.shuffle()
	for where: Array in places if OS.has_environment("ALL") else places.slice(0, 12):
		var home: Dictionary = JSON.parse_string(whole)
		var part: Variant = home
		for step: Variant in where.slice(0, -1):
			part = part[step]
		if part is Array:
			part.remove_at(where[-1])
		else:
			part.erase(where[-1])
		_put(path, JSON.stringify(home))
		main.swap_home(0.0)
		sim = main.sim
		main.hud.close()
		main.keeper.holding = false
		await wait(1.0)
		check(main.mode in [main.Mode.HOME, main.Mode.WAKING], "without %s the home opens" % [where])
		for line in ear.all():
			failures.append("without %s: %s" % [where, line.left(400)])
	_clean(path)


func case_any_piece_can_be_wrong() -> void:
	var whole := SaveFile.encode(Homes.full(sim.content))
	var places := []
	_pieces(JSON.parse_string(whole), [], places)
	places.shuffle()
	var tried := places.size() if OS.has_environment("ALL") else 60
	for where: Array in places.slice(0, tried):
		for wrong: Variant in ["gone", null, "x", -1, {}, []]:
			var home: Dictionary = JSON.parse_string(whole)
			var part: Variant = home
			for step: Variant in where.slice(0, -1):
				part = part[step]
			if wrong is String and wrong == "gone":
				if part is Array:
					part.remove_at(where[-1])
				else:
					part.erase(where[-1])
			else:
				part[where[-1]] = wrong
			var state := SaveFile.decode(JSON.stringify(home))
			if state.is_empty():
				continue
			var now := GameClock.time()
			var trial := Sim.new(sim.content, 7)
			Mend.home(state, sim.content, now)
			trial.resume(state, now)
			trial.tick(now + 60.0)
			trial.tick(now + 30.0 * Homes.DAY)
			for line in ear.all():
				failures.append("with %s as %s: %s" % [where, wrong, line.left(400)])


## Every place in the home where something is kept. Of a long list, the first two. Parts that core/mend.gd hasn't heard of
## are left to ALL=1, so that adding one doesn't fail this by chance.
func _pieces(part: Variant, where: Array, out: Array) -> void:
	if where.size() == 1 and where[0] not in Mend.ALWAYS and not Mend.SINCE.has(where[0]) and not OS.has_environment("ALL"):
		return
	var keys: Array = part.keys() if part is Dictionary else (range(mini(2, part.size())) if part is Array else [])
	for key: Variant in keys:
		out.append(where + [key])
		_pieces(part[key], where + [key], out)
