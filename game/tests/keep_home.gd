extends "res://tests/faults.gd"
## Saves a home as this build leaves it, for the tests of later builds to open. Not a test itself. How to run it: homes/README.md.


func case_keep() -> void:
	await open_home(Homes.full(sim.content))
	while main.hud.is_open():
		main.hud.close()
	await wait(3.0)
	await close_and_open(5.0)
	main.save()
	await wait(1.0)
	var text := FileAccess.get_file_as_string(path)
	check(not SaveFile.decode(text).is_empty(), "what was saved can be read")
	FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(text)
