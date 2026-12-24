extends "res://tests/home_base.gd"
## Pictures of the close view of a cabinet, a shelf in a house and a table, by day, at night and with larger words.
## xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/shelf_shot.gd -- OUT


func play() -> void:
	sim.state.bag.keepsakes = ["s_teapot", "s_sock", "k_key", "k_button", "k_glass_float", "s_hook", "k_sea_glass"]
	put("cabinet", Vector2i(3, 2))
	put("table", Vector2i(1, 4))
	put("keepsake_shelf", Vector2i(5, 2))
	for id: String in ["s_teapot", "k_glass_float", "k_button"]:
		Shelf.put(sim, thing("cabinet"), id, [0, 2, 5][Shelf.shows(thing("cabinet")).size()])
	main.uses.lay(thing("table"), "keepsake", "s_hook")
	for light: String in ["day", "night"]:
		main.light_override = light
		if light == "night":
			Paper.text = 1.45
		for id: String in ["cabinet", "keepsake_shelf", "table"]:
			main.shelf.open(thing(id))
			await until(func() -> bool: return main.hud.cloth.out > 0.95 and main.view.held == 0.0, "%s from close by" % id)
			await wait(1.0)
			await picture("%s_%s" % [id, light])
			main.hud.cloth.open = false
			await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0, "and back")
