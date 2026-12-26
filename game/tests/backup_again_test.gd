extends "res://tests/backup_test.gd"
## Copies of a home in iCloud on the days that don't go smoothly: iCloud answers late, the home can't be read, the clock was
## wrong, or the phone is put away in the middle of a question. The pretend phones are those of backup_test.gd.
##   godot --headless --path game -s res://tests/backup_again_test.gd


func rules() -> void:
	pass


func phones() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await one_name()
	await late()
	await taken_up_again()
	await quiet_hours()
	await clock_ahead()
	await wishes()
	await from_a_room()


## A home as somebody left it `ago` seconds since, after days of play.
func _left(ago: float, crab := "Pebble") -> Dictionary:
	var state := _home(int(GameClock.time() - ago), crab)
	state.steps_seen.append("nipper")
	state.created_utc = state.last_seen_utc - 9.0 * DAY
	return state


func _put_down(phone: String, state: Dictionary, notes := {"on": true}) -> void:
	_sweep("%s/%s_kept" % [folder, phone])
	DirAccess.remove_absolute("%s/%s.json.last" % [folder, phone])
	if state.is_empty():
		DirAccess.remove_absolute("%s/%s.json" % [folder, phone])
	else:
		_file(phone, SaveFile.encode(state))
	FileAccess.open("%s/%s_backup.json" % [folder, phone], FileAccess.WRITE).store_string(JSON.stringify(notes))


func _lock(phone: String) -> void:
	_sweep("%s/%s_kept" % [folder, phone])
	DirAccess.remove_absolute("%s/%s.json.last" % [folder, phone])
	_file(phone, "locked")


## A copy that another phone put in iCloud.
func _elsewhere(state: Dictionary, writer := "") -> Dictionary:
	var other := _copies()
	if writer != "":
		other.writer = writer
	var copy := other.wrap(state, "iPhone")
	cloud[HomeCopies.key_of(copy)] = JSON.stringify(copy)
	return copy


## Put away, and taken up again ten minutes later.
func _back(main: Node) -> void:
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	main.sim.state.last_seen_utc -= 600.0
	main._tick_in = 0.0
	await _wait(1.0)


func _has(main: Node, text: String) -> bool:
	return _buttons(main).any(func(b: Button) -> bool: return b.text == text)


func _in_cloud(crab: String) -> bool:
	return cloud.values().any(func(t: String) -> bool: return HomeCopies.read(t).crab == crab)


## An older day had to be opened, and the game is then taken up again and again without being closed.
func one_name() -> void:
	cloud.clear()
	_put_down("nine", _left(2.0 * DAY))
	var nine := await _open("nine")
	await _wait(1.0)
	nine.sim.dirty = true
	await _put_away(nine)
	var writer: String = nine.backup.copies.writer
	await _close(nine)
	for name: String in ["nine.json", "nine.json.last"]:
		FileAccess.open(folder + "/" + name, FileAccess.WRITE).store_string("{")
	nine = await _open("nine")
	await _until(func() -> bool: return _has(nine, nine.words.saving.all_right), "the player hears that this is an earlier day")
	await _back(nine)
	check(_has(nine, nine.words.saving.all_right), "and still does after putting the phone away without an answer")
	await _press(nine, nine.words.saving.all_right)
	await _wait(1.0)
	check(not _has(nine, nine.words.saving.all_right), "once it is answered, that is all")
	var after: String = nine.backup.copies.writer
	for i in 4:
		nine.hud.close()
		nine.sim.dirty = true
		await _back(nine)
	check(after != writer and nine.backup.copies.writer == after and cloud.size() == 2, "the older day has one new name, however often the game is taken up: %d copies" % cloud.size())
	await _close(nine)


## The whole phone was put back to an earlier day, and iCloud takes its time.
func late() -> void:
	for ago: float in [1.0 * DAY, 120.0]:
		for next_time: bool in ([false, true] if ago > 3600.0 else [false]):
			cloud.clear()
			var old := _left(3.0 * DAY)
			_put_down("ten", old, {"on": true, "writer": "aaaaaaaaaa", "known": {"aaaaaaaaaa": HomeCopies.played_at(old)}, "last_kept": HomeCopies.played_at(old)})
			_elsewhere(_left(ago, "Newest"), "aaaaaaaaaa")
			var ten := await _open("ten", true, false)
			await _wait(1.0)
			ten.sim.dirty = true
			await _put_away(ten)
			if next_time:
				await _close(ten)
				ten = await _open("ten")
			else:
				ten.backup.apple.line = true
				ten.backup.apple.sync()
			await _until(func() -> bool: return _has(ten, "The one from the iPhone"), "a newer copy that arrives late is asked about (%d s old, next time: %s)" % [ago, next_time])
			check(_in_cloud("Newest"), "and is still whole")
			await _press(ten, "The one from the iPhone")
			check(ten.sim.state.crab.name == "Newest", "and opens")
			await _close(ten)
	# The copy arrives late, but it is the one this phone put there itself.
	cloud.clear()
	var home := _left(3600.0)
	_put_down("ten", home, {"on": true, "writer": "bbbbbbbbbb", "known": {"bbbbbbbbbb": HomeCopies.played_at(home)}})
	_elsewhere(home, "bbbbbbbbbb")
	var same := await _open("ten", true, false)
	await _wait(1.0)
	same.sim.dirty = true
	await _put_away(same)
	same.backup.apple.line = true
	same.backup.apple.sync()
	await _wait(3.0)
	check(not same.hud.is_open(), "a late copy that is this phone's own is no question")
	await _close(same)
	same = await _open("ten")
	await _wait(3.0)
	check(not same.hud.is_open() and cloud.size() == 2, "nor the next time")
	await _close(same)


## A question is on the screen when the phone is put away for a while.
func taken_up_again() -> void:
	# The home can't be read, and the player begins a new one after coming back.
	cloud.clear()
	_put_down("eleven", _left(3600.0))
	var m := await _open("eleven")
	await _wait(1.0)
	m.sim.dirty = true
	await _put_away(m)
	var writer: String = m.backup.copies.writer
	await _close(m)
	_lock("eleven")
	m = await _open("eleven")
	await _until(func() -> bool: return m.hud.is_open(), "the lost home is offered")
	await _press(m, m.words.backup.later)
	await _back(m)
	await _press(m, m.words.saving.new_for_now)
	m.sim.state.crab.name = "Olive"
	m.sim.mark_seen("water")
	m.sim.dirty = true
	await _put_away(m)
	check(m.backup.copies.writer != writer and _in_cloud("Pebble") and _in_cloud("Olive"), "a new home for now has a name of its own, and the lost one keeps its copy")
	await _close(m)

	# It still can't be read after "Try again".
	cloud.clear()
	_put_down("eleven", {})
	_elsewhere(_left(3600.0), "cccccccccc")
	_put_down("eleven", {}, {"on": true, "writer": "cccccccccc"})
	_lock("eleven")
	m = await _open("eleven")
	await _until(func() -> bool: return _has(m, m.words.backup.later), "the lost home is offered")
	await _press(m, m.words.backup.later)
	m.backup._before.quiet_until = 0
	m.backup._write_notes()
	await _press(m, m.words.saving.try_again)
	await _until(func() -> bool: return _has(m, "Pebble's home"), "and again after Try again")
	await _close(m)

	# A new install.
	for how: String in ["start_new", "later"]:
		cloud.clear()
		_elsewhere(_left(3600.0))
		_put_down("eleven", {})
		m = await _open("eleven")
		await _until(func() -> bool: return m.hud.is_open(), "the old home is offered on a new phone")
		await _back(m)
		await _press(m, m.words.backup[how])
		await _wait(4.0)
		check(not m.hud.is_open(), "%s is an answer after coming back, too" % how)
		await _close(m)

	# A copy that is damaged inside.
	cloud.clear()
	var copy := _elsewhere(_left(60.0))
	copy.save = "9:zzzz"
	cloud[cloud.keys()[0]] = JSON.stringify(copy)
	_put_down("eleven", _left(3600.0))
	m = await _open("eleven")
	await _until(func() -> bool: return m.hud.is_open(), "a copy is asked about")
	await _press(m, "The one from the iPhone")
	await _close(m, -7200.0)
	m = await _open("eleven")
	await _wait(3.0)
	check(not m.hud.is_open(), "once it turns out not to open, it isn't asked about again")
	await _close(m)

	# Started again, and copies turned on after that.
	cloud.clear()
	_elsewhere(_left(200.0 * DAY, "Longago").merged({"save_id": "third"}, true))
	_put_down("eleven", _left(3600.0), {"on": false})
	m = await _open("eleven")
	await _wait(1.0)
	m.start_again()
	await _wait(3.0)
	m.backup.switch()
	await _wait(3.0)
	check(not m.hud.is_open(), "a home from long ago is not newer than one begun just now")
	await _close(m)


## Another phone's home becomes newer while "Decide later" still holds.
func quiet_hours() -> void:
	cloud.clear()
	_put_down("twelve", _left(7200.0), {"on": true, "quiet_until": GameClock.time() + 3600.0})
	_elsewhere(_left(3600.0, "Evening"))
	var m := await _open("twelve")
	await _wait(3.0)
	check(not m.hud.is_open(), "later is still later")
	m.sim.dirty = true
	await _put_away(m)
	m.backup._notes.quiet_until = 0
	m.backup._write_notes()
	await _close(m)
	m = await _open("twelve")
	await _until(func() -> bool: return _has(m, "The one from the iPhone"), "what came meanwhile is asked about afterwards")
	await _close(m)


## The phone's clock was a day ahead for a while.
func clock_ahead() -> void:
	cloud.clear()
	_put_down("thirteen", _left(3600.0))
	var m := await _open("thirteen")
	await _wait(1.0)
	var first: float = GameClock._test_start
	GameClock._test_start += DAY
	await _wait(2.0)
	m.sim.dirty = true
	await _put_away(m)
	var writer: String = m.backup.copies.writer
	await _close(m)
	GameClock._test_start = first
	m = await _open("thirteen")
	await _wait(2.0)
	m.sim.dirty = true
	await _put_away(m)
	await _close(m)
	m = await _open("thirteen")
	await _wait(3.0)
	check(cloud.size() == 2 and not m.hud.is_open() and m.backup.copies.writer == writer, "a clock that was ahead makes no question of this phone's own home")
	await _close(m)


## What was chosen in Settings, and names the player doesn't want to see, go along to another home.
func wishes() -> void:
	cloud.clear()
	_put_down("fourteen", _left(3600.0))
	var m := await _open("fourteen")
	await _wait(1.0)
	m.sim.state.options = {"sound": false}
	Friends.hide(m.sim, "=Nobody")
	var other := _left(DAY, "Olive")
	other.options = {"sound": true, "text": 1.2}
	m.backup.take(_copies().wrap(other, "iPhone"))
	await _wait(0.5)
	check(m.sim.state.crab.name == "Olive" and not m.sound.on, "the sound stays off in another home")
	check(is_equal_approx(m.sim.state.options.text, 1.2), "which keeps its own wishes where nothing was chosen here")
	check(m.sim.state.friends.hidden == ["=Nobody"], "a reported name stays out of sight there")
	m.start_again()
	await _wait(0.5)
	check(m.sim.state.friends.hidden == ["=Nobody"], "and in a home begun again")
	await _close(m)


## Ten minutes away while the player stands in a hut, and another phone has played on. The question comes in the hut, and the
## home that makes way keeps what stands in the hut and in the garden.
func from_a_room() -> void:
	cloud.clear()
	var mine := _left(3600.0)
	mine.home.items = [{"uid": 801, "id": "hut", "tile": [1, 1], "turn": 0, "from_place": "long_sand", "skin": null}, {"uid": 802, "id": "bench", "tile": [4, 4], "turn": 0, "from_place": "long_sand", "skin": null}]
	mine.home.plants = []
	mine.home.next_uid = 900
	_put_down("twelve", mine)
	var m := await _open("twelve")
	await _wait(1.0)
	m.stories.go_in(m.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "hut")[0])
	await _until(func() -> bool: return m.rooms.on() and m.mode == m.Mode.HOME, "into the hut")
	m.sim.state.home.items.append({"uid": 1, "id": "rug", "tile": [1, 1], "turn": 0, "from_place": "long_sand", "skin": null})
	m.sim.dirty = true
	await _put_away(m)
	_elsewhere(_left(-630.0, "Newest"))
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m.clock.skipped += 660.0
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait(1.0)
	check(m.rooms.on(), "ten minutes later they are still in the hut")
	await _until(func() -> bool: return _has(m, "Newest's home") or _has(m, "The one from the iPhone"), "the home from the other phone is offered")
	await _press(m, "The one from the iPhone" if _has(m, "The one from the iPhone") else "Newest's home")
	await _until(func() -> bool: return m.sim.state.crab.name == "Newest" and not m.rooms.on(), "it opens, in the garden")
	var spares: String = m.backup._spare_folder()
	var put_by := []
	for file in DirAccess.get_files_at(spares):
		put_by.append(HomeCopies.open(HomeCopies.read(FileAccess.get_file_as_string(spares + "/" + file))))
	put_by = put_by.filter(func(h: Dictionary) -> bool: return not h.is_empty() and h.crab.name == "Pebble")
	check(put_by.size() == 1, "the other home is put by once: %d" % put_by.size())
	for h: Dictionary in put_by:
		check(h.home.items.any(func(i: Dictionary) -> bool: return i.id == "hut") and h.home.items.any(func(i: Dictionary) -> bool: return i.id == "bench"), "with its garden")
		check(h.rooms.values().any(func(r: Dictionary) -> bool: return r.items.any(func(i: Dictionary) -> bool: return i.id == "rug")), "and what stood in the hut")
	await _close(m)
