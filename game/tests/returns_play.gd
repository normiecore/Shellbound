extends "res://tests/monkey.gd"
## The same returns as in returns.gd, in the real game and by touch: a home that was lived in for months is opened, somebody
## presses at random for a while, and in the middle of whatever that led to the phone is put away for days, months or a year.
## Then the player must be standing at home with nothing left open, and what they read is written down. Run with:
##   KIND=weekly KEEP=/tmp/homes godot --headless --path game -s res://tests/returns.gd        makes the homes
##   FROM=/tmp/homes SECONDS=200 godot --headless --fixed-fps 160 --path game -s res://tests/returns_play.gd
## PART=1/3 takes every third home, SHOW=1 prints what is said, and SEED, LOG and SLOW are as in monkey.gd.

const DAYS := [3.5, 12.0, 45.0, 200.0, 400.0]
const TOUCHES := 9  ## Before the phone goes away, at the most.
const ROUNDS := 5  ## In one home.


func play(first: int) -> void:
	var stop := Time.get_ticks_msec() + 1000.0 * float(OS.get_environment("SECONDS") if OS.has_environment("SECONDS") else "60")
	var from := OS.get_environment("FROM")
	var homes := Array(DirAccess.get_files_at(from)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	var part := OS.get_environment("PART").split("/") if OS.has_environment("PART") else PackedStringArray(["1", "1"])
	homes = range(homes.size()).filter(func(i: int) -> bool: return i % int(part[1]) == int(part[0]) - 1).map(func(i: int) -> String: return homes[i])
	var n := first
	while Time.get_ticks_msec() < stop:
		await live(from.path_join(homes[(n - first) % homes.size()]), n)
		n += 1


func live(file: String, number: int) -> void:
	seed(number)
	rng.seed = number
	touches = 0
	said.clear()
	_most.clear()
	_same = 0
	playing = "SEED=%d in %s" % [number, file.get_file()]
	if main.get_parent():
		root.remove_child(main)
	main.save_file.erase()
	var state := SaveFile.decode(FileAccess.get_file_as_string(file))
	main.save_file.write(state)
	await start_game(float(state.last_seen_utc) - GameClock.time() + 60.0)
	for i in ROUNDS:
		var before := failures.size()
		for go in rng.randi_range(1, TOUCHES):
			await act()
			touches += 1
			all += 1
		ear.all()  # What goes wrong while pressing is for monkey.gd.
		var was := where()
		var days: float = pick(DAYS) + rng.randf()
		note("away for %.1f days" % days)
		if rng.randf() < 0.8:
			await put_away(24.0 * days)
		else:
			await reopen(24.0 * days)
		main._tick_in = 0.0
		await wait(0.5)
		is_calm(was)
		var lines := await listen(25.0)
		look_over(true)
		if OS.has_environment("SHOW"):
			print("-- %s, left %s, %.0f days, %s:\n   %s\n   note: %s" % [playing, was, days, main.light_now(), "\n   ".join(lines), main.hud.goal_text()])
		await come_back()
		if failures.size() > before:
			print("%s, left while %s. The last touches:\n  %s" % [playing, was, "\n  ".join(said.slice(-12))])
			return
	print("%s: ok" % playing)


## Nothing of what was going on is still about.
func is_calm(was: String) -> void:
	if main.mode != main.Mode.HOME:
		fault("back, but not at home: %s, left while %s" % [where(), was])
	for what: Array in [["a page or panel is open", main.hud.is_open()], ["the satchel is open", main.hud.cloth.open], ["something is in the hand", main.hands.busy()], ["the build tray is open", main.build.on],
			["the view is held close", main.close.has_view()], ["they are in a room", main.rooms.on()], ["they still do something: " + main.person.action, main.person.action != ""], ["a postcard is being made", main.postcards.is_open()]]:
		if what[1]:
			fault("back after days, and %s, left while %s" % [what[0], was])


func listen(seconds: float) -> PackedStringArray:
	var out := PackedStringArray()
	var from: float = main.time()
	while main.time() - from < seconds:
		var line: String = main.hud.toast_text()
		if line != "" and (out.is_empty() or out[-1] != line):
			out.append(line)
			words_are_whole(line)
		await process_frame
	return out
