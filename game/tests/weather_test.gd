extends "res://tests/stories_test.gd"
## The weather: how often each kind comes, and one shower from its first cloud to the rainbow, with nothing that jumps.
## godot --headless --path game -s res://tests/weather_test.gd


var weather: Weather
var said: Array[String] = []


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://weather_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	weather = main.weather
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	shares()
	first_day()
	forecast()
	(load("res://tests/shot.gd") as GDScript).furnish(main)
	main.home.refresh()
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	weather.changed.connect(func(kind: String) -> void: said.append(kind))
	shower()
	less_movement()
	drifting()
	small()
	Weather.want = ""
	for f in failures:
		printerr("FAILED: " + f)
	print("Weather test passed" if failures.is_empty() else "Weather test failed")
	quit(0 if failures.is_empty() else 1)


## Every place through twenty months of hours, so that chance evens out.
func shares() -> void:
	var count := {}
	var hours := 0
	for place: String in Island.ORDER:
		for hour in 24 * 600:
			var kind := Weather.kind_at(490000 + hour, place)
			count[kind] = count.get(kind, 0) + 1
			hours += 1
			if kind == "mist":
				check(posmod(490000 + hour, 24) not in range(8, 20), "mist keeps to mornings and nights")
	for want: Array in [["clear", 60.0], ["cloudy", 15.0], ["breeze", 10.0], ["mist", 8.0], ["shower", 7.0]]:
		var share: float = 100.0 * count.get(want[0], 0) / hours
		check(absf(share - want[1]) < 2.5, "%s in about %d hours of a hundred, not %.1f" % [want[0], want[1], share])
	check(Weather.kind_at(490123, "long_sand") == Weather.kind_at(490123, "long_sand"), "the same hour is the same for everybody")


func first_day() -> void:
	check(weather.kind == "clear" and not weather.is_raining(), "a new home starts clear")
	for minutes in range(0, 23 * 60, 30):
		check(weather.next_kind(minutes) == "clear", "it stays clear for the first day")


## What is told for later is what then comes.
func forecast() -> void:
	sim.state.created_utc -= 9.0 * 86400.0
	sim.state.crab.leaves_utc = main.clock.now() + 9.0 * 86400.0
	weather.begin()
	var place: String = sim.state.crab.place
	for minutes: float in [65.0, 180.0, 700.0, 2000.0]:
		check(weather.next_kind(minutes) == Weather.kind_at(Weather.hour_at(main.clock.now() + minutes * 60.0), place), "the weather %d minutes on is known" % minutes)
	check(weather.next_kind(0.0) == weather.kind, "the weather now is the weather now")
	sim.state.crab.leaves_utc = main.clock.now() + 60.0
	var later: float = 60.0 + sim.walk_seconds() + 7200.0
	check(weather.next_kind(later / 60.0) == Weather.kind_at(Weather.hour_at(main.clock.now() + later), sim.state.crab.next_place), "it is told for where the crab will be")
	sim.state.crab.leaves_utc = main.clock.now() + 9.0 * 86400.0


func shower() -> void:
	Weather.want = "shower"
	weather.begin()
	Weather.want = ""
	weather._hour = Weather.hour_at(main.clock.now())
	check(weather.kind == "shower" and weather.rain == 0.0, "a shower begins with clouds, not with rain")
	weather._bow_due = true
	main.light_override = "day"
	for plant: Dictionary in sim.state.home.plants:
		plant.cared_this_stage = false
		plant.stage = 0
	var thirsty: int = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return sim.can_care(p)).size()
	check(thirsty > 0, "something in the garden can be watered")
	var steepest := 0.0
	var seconds := 0.0
	var rained := 0.0
	var bow := false
	var before := [weather.rain, weather.cover, weather.wind, weather.mist, weather.wet]
	while (weather.kind != "clear" or weather.wet > 0.0) and seconds < 1500.0:
		weather.step(0.1)
		seconds += 0.1
		rained += 0.1 if weather.is_raining() else 0.0
		bow = bow or weather._bow_t >= 0.0
		var now := [weather.rain, weather.cover, weather.wind, weather.mist, weather.wet]
		for i in now.size():
			steepest = maxf(steepest, absf(now[i] - before[i]) / 0.1)
		before = now
	check(steepest <= 1.0 / 40.0, "nothing changes in less than 40 seconds")
	check(rained > 170.0 and rained < 460.0, "a shower lasts some minutes, not %d s" % rained)
	check(weather.kind == "clear" and weather.wet == 0.0, "then it clears, and the ground dries")
	check(bow, "a rainbow follows it")
	check(",".join(said) == "shower,clear", "it tells when it changes: %s" % [said])
	check(sim.state.home.plants.filter(func(p: Dictionary) -> bool: return sim.can_care(p)).size() == 0, "the garden has been watered")
	check(weather._expected(main.clock.now(), weather._place) != "shower", "it does not come twice in an hour")


func less_movement() -> void:
	sim.state.options = {"still": true}
	Weather.want = "breeze"
	weather.begin()
	for i in 600:
		weather.step(0.1)
	check(weather.wind == 1.0, "no gusts for players who want less movement")
	sim.state.options = {}
	for i in 600:
		weather.step(0.1)
	check(weather.wind > 1.2 and weather.wind < 1.85, "a breeze moves the leaves")


## In dry weather too, what drifts in the air is seen, and the ground under it is read once and not on every frame.
func drifting() -> void:
	Weather.want = "clear"
	weather.begin()
	for i in 200:
		weather.step(0.1)
	check(weather._air != null and weather._air.visible and weather._air_on == 1.0, "something drifts in the air")
	check(weather._ground_next >= Weather.GRID.x * Weather.GRID.y, "the ground under it is known")
	var read := weather._ground_picture.get_rid()
	weather._ground.fill(7)
	for i in 5:
		weather.step(0.1)
	check(weather._ground_picture.get_rid() == read and weather._ground[0] == 7, "and isn't read again")


## Never more than three drawings and 6,000 triangles.
func small() -> void:
	var sizes := {"rain": Weather.rain_mesh(), "mist": Weather.mist_mesh(), "bow": Weather.rainbow_mesh()}
	for what: String in Weather.DRIFTS:
		sizes[what] = Weather.drift_mesh(what)
	for what: String in sizes:
		var many: int = sizes[what].surface_get_array_len(0) / 3
		check(many <= 6000, "%s is %d triangles" % [what, many])
