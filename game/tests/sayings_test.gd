extends SceneTree
## The lines heard most often: every version fits its blanks, and none comes back before the others have been said.
## godot --headless --path game -s res://tests/sayings_test.gd

const BLANKS := {"left": "two minutes or so", "thing": "taro", "when": "tomorrow", "place": "Long Sand", "crab": "Biscuit", "made": "bench", "planted": "taro", "some_made": "a bench", "some_planted": "some taro"}

var failures := 0


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	var sim := Sim.new(Content.new())
	for key: String in Sayings.all():
		var part := key.split(" ")
		if part[0] in ["touch", "reply", "caller"]:  # Said without a usual line in front.
			var turns := []
			for i in Sayings.all()[key].size():
				turns.append(Sayings.turn(sim, key))
			check(turns == Sayings.all()[key] and Sayings.turn(sim, key) == turns[0], "%s takes turns" % key)
			continue
		var first: String = {"arrive": func() -> String: return words.arrive[part[1]], "back": func() -> String: return words.nipper.back[part[1]],
			"guide": func() -> String: return words.guide[part[1]].say, "news": func() -> String: return words.nipper.news.hello,
			"gift": func() -> String: return "%s eats the %s.", "rain": func() -> String: return words.rain,
			"line_up": func() -> String: return words.small_crabs.line_up}[part[0]].call()
		var heard := {}
		var usable: Array = Sayings.all()[key].filter(func(l: String) -> bool: return "{left}" not in l or "{left}" in first)  # See Sayings.next.
		for i in usable.size() + 1:
			var line := Sayings.next(sim, key, first)
			check(i > 0 or line == first, "%s starts with the usual line" % key)
			check(not heard.has(line), "%s says each once: %s" % [key, line])
			check("{" not in line.format(BLANKS), "%s knows its blanks: %s" % [key, line])
			check(key != "gift" or line.count("%s") == 2, "%s has room for both: %s" % [key, line])
			check(line.length() <= 125, "%s is short enough: %s" % [key, line])
			check("—" not in line, "no dashes: %s" % line)
			heard[line] = true
		check(Sayings.next(sim, key, first) == first, "%s goes round again" % key)
	print("Sayings test passed" if failures == 0 else "%d problems" % failures)
	quit(int(failures > 0))


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAILED: ", what)
