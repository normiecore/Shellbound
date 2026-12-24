extends "res://tests/pastime_kit.gd"
## The old shell on Grass Shoulder, played with a thumb: three weathervanes to turn, the front door, who knocks at it, and
## the lamp to take home.

var vanes: Pastime
var hill: Shore


func play() -> void:
	vanes = pastime("vanes")
	light("dusk" if wants("dusk") and not only.is_empty() else "day")
	sim.state.secrets.append("s_old_shell")
	sim.state.choices.c_garden = "wild"
	await stand_on("grass_shoulder")
	hill = main.shore
	hill.show_life(sim)
	await wait(1.0)
	main.hud.hush()
	if wants("vanes"):
		await the_vanes()


func the_vanes() -> void:
	main.walker.enter(Vector2i(8, 10), hill.at, hill.can_walk)
	main.view.reframe("vanes")
	await wait(3.0)
	await picture("before")
	for i in [1, 0, 2]:
		await tap_at(on_screen(hill.to_global(vanes.top(i) + Vector3(0, 0.2, 0))))
		await until(func() -> bool: return vanes.on, "a touch on vane %d goes to it" % (i + 1), 20.0)
		await wait(2.0)
		await picture("vane_%d" % (i + 1))
		var tries := 0
		while not vanes.is_right(i) and tries < 40:
			tries += 1
			await stroke([Vector2(110, 430), Vector2(270, 436)], 0.5)
			await wait(1.2)
		check(vanes.is_right(i), "vane %d agrees" % (i + 1))
		print("vane %d took %d strokes" % [i + 1, tries])
		await wait(1.0)
		await picture("right_%d" % (i + 1))
		await until(func() -> bool: return not vanes.on, "and lets them go", 10.0)
		await wait(1.0)
	for k in 6:
		await wait(0.8)
		await picture("gust_%d" % k)
	await until(func() -> bool: return vanes.is_open() and not vanes._busy, "the door shows", 20.0)
	await wait(1.0)
	await picture("open")
	check(sim.seen("shell_open"), "and is kept")
