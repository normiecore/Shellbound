extends "res://tests/monkey.gd"
## Counts how much Nipper says, and what else is written at the foot of the screen by itself. Somebody plays calmly by touch: follows the line at the top now and then, touches things,
## looks round and sits still in between. Everything he says is written down with the time, and whether he was asked: a
## touch on him or on the line just before it, or on what they are playing with. Not one of the tests. Run with:
##   HOME_KIND=new MINUTES=20 SEED=3 godot --headless --fixed-fps 160 --path game -s res://tests/talk_count.gd
## HOME_KIND and HOME_FILE are as in monkey.gd. SHOW=1 prints every line. The rules he is held to are in nipper_talk_test.gd.

const ASKED := 2.5  ## Seconds after such a touch in which he is answering.

const ANSWERS := 6.0  ## The same for anything else that is said, which may come after a walk there.

var heard := []  ## What Nipper said: [seconds played, asked, seconds on screen, words]
var others := []  ## The same for what nobody in particular said.
var _left := 0.0
var _touched := -INF
var _any := -INF
var _played := 0.0


func play(first: int) -> void:
	var kind := OS.get_environment("HOME_KIND") if OS.has_environment("HOME_KIND") else "new"
	var minutes := float(OS.get_environment("MINUTES")) if OS.has_environment("MINUTES") else 15.0
	seed(first)
	rng.seed = first
	var state := lived_in(OS.get_environment("HOME_FILE")) if OS.has_environment("HOME_FILE") else {} if kind == "new" else Homes.early() if kind == "early" else Homes.full(sim.content, first)
	root.remove_child(main)
	main.save_file.erase()
	if not state.is_empty():
		main.save_file.write(state)
	await start_game()
	process_frame.connect(_hear)
	while _played < minutes * 60.0:
		await act()
		touches += 1
		await wait(rng.randf_range(1.5, 9.0))
	sum_up("%s, seed %d" % [OS.get_environment("HOME_FILE").get_file() if OS.has_environment("HOME_FILE") else kind, first])


func _hear() -> void:
	_played += main.get_process_delta_time()
	var left: float = main.hud._said_left
	if left > maxf(_left, 0.0) + 0.1 and main.hud._who.text == "Nipper":
		heard.append([_played, _played - maxf(_touched, _any if main.mode == main.Mode.PASTIME else -INF) < ASKED, left, main.hud._said.text])
	elif left > maxf(_left, 0.0) + 0.1:
		others.append([_played, _played - _any < ANSWERS or main.walker.is_walking(), left, main.hud._said.text])
	_left = left


func poke(at: Vector2) -> void:
	_any = _played
	await super(at)


func outdoors() -> void:
	var n := rng.randf()
	if main.mode == main.Mode.PASTIME:
		await in_a_pastime()
	elif n < 0.22 and main.hud.goal_text() != "":
		_touched = _played
		await poke_at("the line", main.hud.note.middle())
	elif n < 0.27:
		_touched = _played
		await poke_at("Nipper", on_screen(main.nipper.head()))
	elif n < 0.70:
		await a_thing()
	elif n < 0.85:
		var from := Vector2(rng.randf_range(80, 310), 450)
		await drag(from, from + Vector2(rng.randf_range(-150, 150), 0))
	else:
		await wait(rng.randf_range(5.0, 25.0))


func sum_up(what: String) -> void:
	print("%s, %.0f minutes" % [what, _played / 60.0])
	for part: Array in [["Nipper", heard], ["other words", others]]:
		var own: Array = part[1].filter(func(h: Array) -> bool: return not h[1])
		var shown := 0.0
		for h: Array in own:
			shown += h[2]
		var words := {}
		for h: Array in own:
			words[h[3]] = true
		print("  %s: %d lines, %d unasked (%.1f in ten minutes, %d of them said before, on screen %.1f%% of the time)" % [part[0], part[1].size(), own.size(),
			own.size() / (_played / 600.0), own.size() - words.size(), 100.0 * shown / _played])
	if OS.has_environment("SHOW"):
		var every := heard.map(func(h: Array) -> Array: return h + ["Nipper"]) + others.map(func(h: Array) -> Array: return h + [""])
		every.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for h: Array in every:
			print("  %5.1f %s %6s %s" % [h[0] / 60.0, "asked" if h[1] else "     ", h[4], h[3]])
