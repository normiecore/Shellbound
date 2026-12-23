extends "res://tests/pastime_kit.gd"
## The cup of sea, played with a thumb: down, up, looked into, tipped back, left alone, and saved.

var cup: Pastime


func play() -> void:
	cup = pastime("cup")
	if wants("tour"):
		await tour()
	if wants("scenes") and pictures != "":
		await scenes(OS.get_environment("WHICH").split(",") if OS.has_environment("WHICH") else PackedStringArray(CupScenes.ALL.keys()))


func tour() -> void:
	light("day")
	await wait(1.0)
	await picture("garden")
	await tap_at(on_screen(cup._cup.global_transform * Vector3(0, 1.5, 0)))
	await until(func() -> bool: return cup.on, "touching the cup begins it")
	await wait(4.0)
	await picture("rod")
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.low > 0.5, "one tap lets it down")
	await picture("half")
	await until(func() -> bool: return cup.low == 1.0, "it reaches the water")
	await wait(3.0)
	await picture("afloat")
	await tap_at(Vector2(200, 400))
	await until(func() -> bool: return cup.stage == cup.SETTING, "one tap draws it up")
	await wait(0.8)
	await picture("setting")
	await until(func() -> bool: return cup.stage == cup.OPEN, "it is stood on the stone")
	await wait(2.0)
	await picture("open")
	await tap_at(Vector2(60, 120))
	check(cup.stage == cup.TIPPING, "a tap outside tips it")
	await wait(1.4)
	await picture("tipping")
	await until(func() -> bool: return cup.stage == cup.ROD, "it hangs empty again")


## One picture of each, with nobody touching it and with a finger in it.
func scenes(which: PackedStringArray) -> void:
	for id in which:
		var about: Array = CupScenes.ALL[id]
		light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else (about[2] as String).split(" ")[-1])
		cup.leave()
		cup.kept().at = "stone"
		cup.kept().scene = id
		cup.kept().told = true
		cup.begin()
		cup.start()
		await quickly(func() -> bool: return cup.scene.time > 3.0, "settling")
		await wait(0.5)
		await picture(id)
		var at := in_cup(Vector3(0.45, 0, 0.35))
		touch(at, true)
		await wait(0.7)
		await picture(id + "_touched")
		touch(at, false)


func in_cup(p: Vector3) -> Vector2:
	return main.view.unproject_position(cup._in.global_transform * p)
