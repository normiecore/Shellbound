extends "res://tests/month_test.gd"
## Makes a home that has been lived in for a while, by the same rules and habits as month_test.gd, for playing by hand.
##   godot --headless --path game -s res://tests/make_home.gd -- OUT.json DAYS [seed] [night|day]
## Then: HOME_FILE=OUT.json AWAY=22 with tests/by_hand.gd.

const KNOWN := ["nipper", "water", "met", "met_crab", "turned", "sky", "dressed", "packed", "unpacked", "shore", "satchel", "made", "planted", "picked", "nudged", "lifted",
	"turned_one", "helped", "built", "shadow", "hook"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var days := int(args[1])
	var number := int(args[2]) if args.size() > 2 else 1
	var night: bool = args.size() < 4 or args[3] == "night"
	var began := Time.get_unix_time_from_system() - (days + 1) * DAY
	began += fposmod((20.5 if night else 12.5) * H - fposmod(began, DAY), DAY)
	var sim := Sim.new(content, 300 + number)
	sim.start_new(began)
	sim.state.crab.name = "Olive"
	for step: String in KNOWN:
		sim.mark_seen(step)
	sim.care(sim.state.home.plants[0], began)
	var r := RandomNumberGenerator.new()
	r.seed = number
	visit(sim, began, r, night)
	for day in range(1, days + 1):
		var now := began + day * DAY + r.randf_range(-0.7, 0.7) * H
		reopen(sim, now, night)
		visit(sim, now, r, night)
	for list: Array in [["cooked", sim.state.kitchen.recipes_utc.is_empty()], ["ate", sim.state.kitchen.recipes_utc.is_empty()], ["sewed", Wardrobe.items(sim).size() < 4]]:
		if not list[1]:
			sim.mark_seen(list[0])
	sim.state.crab.gifts = days
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(SaveFile.encode(sim.state))
	file.close()
	print("%s: %d things, %d plants, animals %s, terraces %s, crabs %d, secrets %s, dishes %d, wonders %s, choices %s, at %s" % [args[0], sim.state.home.items.size(), sim.state.home.plants.size(),
		sim.state.creatures.keys().map(func(id: String) -> String: return id + ":" + sim.creature_step(id)), sim.state.home.terraces, sim.crabs.out().size(), sim.state.secrets,
		sim.state.kitchen.recipes_utc.size(), sim.state.wonders.keys(), sim.state.choices, sim.state.crab.place])
	quit()
