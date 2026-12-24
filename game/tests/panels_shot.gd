extends "res://tests/places.gd"
## A picture of every panel, with the notch and the home bar of an iPhone: panels_satchel, panels_make, panels_guide,
## panels_settings, panels_more, panels_build, panels_walls, panels_choice, panels_name, panels_card, panels_mind, panels_book, panels_home.
## Run through scripts/places.py. A "_night" at the end is for the light, as in shot.gd.


func _set_up(main: Node, shot: String) -> void:
	var parts := shot.split("_")
	if parts[0] != "panels":
		await super(main, shot)
		return
	await super(main, "home_night" if "night" in parts else "home_day")
	half_way(main)
	main.home.refresh()
	main.hud.notch = Vector2(62, 34)
	main.hud._layout()
	var sim: Sim = main.sim
	sim.state.bag.materials = {"driftwood": 9, "stone": 11, "fibre": 9}
	sim.state.bag.seeds = {"sea_spinach": 2, "grass_tree": 1, "taro": 1, "moonflower": 3, "banana": 1}
	sim.state.bag.gifts = {"pigface": 3, "sea_spinach": 2}
	sim.state.tides.last_utc[Tides.all().keys()[0]] = main.clock.now()
	for step: String in ["ground_drawn", "met_crab"]:
		sim.mark_seen(step)
	await create_timer(1.5).timeout
	main.hud.hush()
	match parts[1]:
		"satchel": main.satchel.open()
		"make": main.satchel.open("making")
		"sew": main.satchel.open("sewing")
		"guide": main._touch_note("line")
		"settings": main.open_settings()
		"more":
			main.open_settings()
			for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
				if b.text == "More":
					b.pressed.emit()
					break
		"testing": main.open_testing()
		"build", "walls":
			main.build.open()
			if parts[1] == "walls":
				main.build.show_tab(1)
		"choice": main.hud.open_choice("Would you like to look round the boathouse?", [["Go in", main.hud.close], ["Not now", main.hud.close]])
		"name": main.ask_name(func() -> void: pass)
		"card": main.cards.open("grass_tree")
		"mind": main.hopes.open_page()
		"book": main.crabs.open_book("kinds")
