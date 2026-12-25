extends SceneTree
## The time of year: that every light, weather and animal is still there on every day of it, and that nothing jumps.
## godot --headless --path game -s res://tests/season_test.gd

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok and what not in failures:
		failures.append(what)


func _initialize() -> void:
	every_day()
	whole_year()
	animals()
	wrong_clock()
	for f in failures:
		printerr("FAILED: " + f)
	print("Season test passed" if failures.is_empty() else "Season test failed")
	quit(0 if failures.is_empty() else 1)


func every_day() -> void:
	for d in 366:
		var at := Season.NEW_YEAR + d * 86400.0
		var hours := {}
		var was := -0.001
		for i in 24 * 12:
			var by := Season.light_hour(i / 12.0, at)
			check(by >= was and by < 24.0, "the light only goes forward through a day")
			check(by - was < 0.4, "the light never jumps in five minutes")
			was = by
			var light := GameClock.light_at(by)
			hours[light] = hours.get(light, 0.0) + 1.0 / 12.0
		for light: String in ["dawn", "day", "dusk", "night"]:
			check(hours.get(light, 0.0) >= 2.4, "%s has its hours on every day" % light)
		check(absf(Season.warmth(at) - Season.warmth(at + 86400.0)) < 0.02, "nobody sees the year move in a day")
	for d in range(0, 366, 5):
		check(GameClock.light_at(Season.light_hour(17.5, Season.NEW_YEAR + d * 86400.0)) == "dusk", "whoever comes at dusk is there from five")
	check(GameClock.light_at(Season.light_hour(20.8, Season.NEW_YEAR + 20.0 * 86400.0)) == "dusk", "it is still light on a summer evening")
	check(GameClock.light_at(Season.light_hour(19.0, Season.NEW_YEAR + 200.0 * 86400.0)) == "night", "it is dark early on a winter evening")


func whole_year() -> void:
	var summer := {}
	var winter := {}
	var storms := [0, 0]
	for i in 24 * 60:
		for place: String in Island.ORDER:
			for half in 2:
				var hour := int(Season.NEW_YEAR / 3600.0) + (24 * 355 if half == 0 else 24 * 172) + i
				var kind := Weather.kind_at(hour, place)
				var count: Dictionary = [summer, winter][half]
				count[kind] = count.get(kind, 0) + 1
				storms[half] += int(kind == "shower" and Weather.is_storm(hour, place))
	for kind: String in Weather.KINDS:
		check(summer.get(kind, 0) > 40 and winter.get(kind, 0) > 40, "%s comes in summer and in winter" % kind)
	check(winter.shower > summer.shower * 2, "it rains more in winter")
	check(storms[0] == 0 and storms[1] > 20, "storms belong to winter: %s" % [storms])
	check(Season.within(Season.NEW_YEAR + 238.0 * 86400.0, Season.WHALES) == 1.0 and Season.within(Season.NEW_YEAR + 20.0 * 86400.0, Season.WHALES) == 0.0, "whales go by from June to November")


## A season never keeps anybody away.
func animals() -> void:
	var many := 0
	for a: Dictionary in Wildlife.all().values():
		many += int(a.has("peak"))
		var best := 0.0
		for d in range(0, 365, 5):
			var by := Season.favours(Season.NEW_YEAR + d * 86400.0, a)
			check(by >= 0.5 and by <= 2.0, "%s can be met all year" % a.id)
			best = maxf(best, by)
		check(best == (2.0 if a.has("peak") else 1.0), "%s has its best weeks" % a.id)
	check(many >= 10, "some animals follow the year")


func wrong_clock() -> void:
	for at: float in [0.0, -9.0e9, 4.0e9, 1.0e12]:
		check(Season.day(at) >= 0.0 and Season.day(at) < 366.0 and absf(Season.green(at)) <= 1.0, "any date has a season")
