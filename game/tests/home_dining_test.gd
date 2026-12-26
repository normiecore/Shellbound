extends "res://tests/home_base.gd"
## Lays a table, sits up to it and eats, by touch alone, and takes mended plates off the tray to eat from.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_dining_test.gd

const TABLE := Vector3(0, 0.68, 0)


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["bare", "meal", "chairs", "own_ware", "satchel", "guests", "undo", "saved"]:
		sim.state.home.items = []
		sim.state.kitchen.dishes = {"roast_taro": 2, "taro_loaf": 1}
		sim.state.bag.stored_items = []
		sim.state.bag.keepsakes = []
		main.home.refresh()
		await call(part)


func dining() -> Node:
	return main.furniture.sets.dining


func dishes() -> int:
	return Holds.count(thing("dining_table"))


func sit_and_eat() -> void:
	await until(func() -> bool: return not main.hud.cloth.act.is_empty(), "there is a button to press")
	check(main.hud.cloth.act.get("says", "") == "Sit and eat", "it says what it does")
	await tap_act()


## With nothing cooked it says where food comes from.
func bare() -> void:
	sim.state.kitchen.dishes = {}
	put("dining_table", Vector2i(2, 2))
	await tap_thing("dining_table", TABLE)
	await until(func() -> bool: return "cooked" in main.hud.toast_text(), "it says there is nothing cooked")


func meal() -> void:
	put("dining_table", Vector2i(2, 2))
	put("dining_chair", Vector2i(3, 3))
	await picture("table")
	await tap_thing("dining_table", TABLE)
	await until(func() -> bool: return main.hud.cloth.open, "the dishes are laid out")
	await tap_on_cloth("dish", "roast_taro")
	await until(func() -> bool: return dishes() == 1, "one is on the table")
	check(not Meals.dish_at(thing("dining_table"), 1).is_empty(), "before the chair")
	check(int(thing("dining_chair").turn) == 2, "which has turned to it")
	await tap_on_cloth("dish", "taro_loaf")
	await until(func() -> bool: return dishes() == 2, "and another")
	await wait(0.6)
	await picture("laid")
	await sit_and_eat()
	await until(func() -> bool: return main.person.eating > 0.0, "they sit down and eat", 30.0)
	check(main.person.action == "sit", "sitting up to the table")
	check(Kitchen.is_fed(sim, main.clock.now()), "and it does them good")
	await wait(0.8)
	await picture("eating")
	await until(func() -> bool: return dishes() == 1, "the empty bowl clears itself away", 30.0)
	check(Kitchen.bowls(sim, "roast_taro") == 1, "one dish was eaten and no more")
	check(sim.seen("used:dining_chair"), "the chair has been used")
	sim.put_away(thing("dining_table"))
	main.home.refresh()
	check(Kitchen.bowls(sim, "taro_loaf") == 1, "what wasn't eaten goes back to the satchel")


## A stool will do, and with nothing to sit on it is eaten standing.
func chairs() -> void:
	put("dining_table", Vector2i(2, 2))
	await tap_thing("dining_table", TABLE)
	await tap_on_cloth("dish", "roast_taro")
	await sit_and_eat()
	await until(func() -> bool: return main.person.eating > 0.0, "it can be eaten standing", 30.0)
	check("chair" in main.hud.toast_text(), "and it says a chair would help")
	await until(func() -> bool: return main.person.eating == 0.0 and dishes() == 0, "eaten")
	put("log_stool", Vector2i(2, 1))
	await tap_thing("log_stool", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.person.action == "sit", "they sit on a stool")
	main.uses.touch(thing("dining_table"), on_screen(main.home.things[int(thing("dining_table").uid)].global_transform * Vector3(0.47, 0.70, 0.235)))  # tap_thing() would tap them first, which gets them up.
	await tap_on_cloth("dish", "roast_taro")
	check(not Meals.dish_at(thing("dining_table"), 2).is_empty(), "the dish comes to where they sit")
	check(main.person.action == "sit", "without getting up")
	await sit_and_eat()
	await until(func() -> bool: return main.person.eating > 0.0, "and they eat")
	await until(func() -> bool: return dishes() == 0, "to the end", 30.0)


## Two plates mended at the tray and a bowl off the wheel.
func own_ware() -> void:
	Calm.part(sim, "mending").merge({"plates": ["crab_tree", "whale_moon"], "open": false}, true)
	Calm.part(sim, "mending").erase("taken")
	put("mending_tray", Vector2i(0, 4))
	put("dish_cupboard", Vector2i(4, 1))
	put("dining_table", Vector2i(1, 2))
	put("dining_chair", Vector2i(1, 3))
	put("dining_chair", Vector2i(2, 3))
	sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("bowl"), "glaze": "pigface"})})
	await tap_thing("dish_cupboard", Vector3(0, 0.3, 0.2))
	await until(func() -> bool: return main.hud.cloth.open, "what could go in is laid out")
	check(main.hud.cloth.things.size() == 3, "two plates and a bowl: %s" % [main.hud.cloth.things.map(func(t: Dictionary) -> String: return t.name)])
	await wait(1.0)
	await picture("cupboard_cloth")
	await tap_on_cloth("mended", "plate:whale_moon:1")
	await tap_on_cloth("mended", "plate:crab_tree:0")
	await tap_on_cloth("thing", "clay_bowl")
	await until(func() -> bool: return Holds.count(thing("dish_cupboard")) == 3, "all three are in it")
	check(Plates.at_tray(sim).is_empty() and sim.state.bag.keepsakes.is_empty() and sim.state.bag.stored_items.is_empty(), "and nowhere else")
	await wait(1.0)
	await picture("cupboard")
	await tap_thing("dining_table", TABLE)
	await tap_on_cloth("dish", "roast_taro")
	await tap_on_cloth("dish", "taro_loaf")
	await until(func() -> bool: return dishes() == 2, "both are served")
	check(Meals.out_of(sim, thing("dish_cupboard")).size() == 2, "on things of their own")
	for dish: Variant in Holds.on(thing("dining_table")):
		if dish != null:
			check(Meals.ware_of(sim, dish).id == ("clay_bowl" if dish.id == "roast_taro" else "plate:whale_moon:1"), "%s is served in the right thing" % dish.id)
	await wait(1.0)
	await picture("own_laid")
	await sit_and_eat()
	await until(func() -> bool: return main.person.eating > 0.0, "they sit down to it", 30.0)
	await wait(0.8)
	await picture("own_eating")
	await until(func() -> bool: return dishes() == 1, "the bowl goes back", 30.0)
	check(Meals.out_of(sim, thing("dish_cupboard")).size() == 1, "to the cupboard")
	# Taken out again, a plate is a find like any other.
	await until(func() -> bool: return not main.hud.cloth.open, "the tray is gone")
	main.furniture.touch(thing("dish_cupboard"), main.view.unproject_position(main.home.things[int(thing("dish_cupboard").uid)].global_transform * (dining().slots_of("dish_cupboard")[1] + Vector3(0, 0.12, 0))))
	await touch_button("take")
	await until(func() -> bool: return "plate:crab_tree:0" in sim.state.bag.keepsakes, "it can be taken out", 30.0)
	sim.put_away(thing("dish_cupboard"))
	main.home.refresh()
	check(sim.stored_count("clay_bowl") == 1 and "plate:whale_moon:1" in sim.state.bag.keepsakes, "what is in it comes along to the satchel")
	check(dishes() == 1, "and the loaf is still on the table, on a plain plate")
	# A rack takes them as well.
	put("plate_rack", Vector2i(4, 4))
	check(main.furniture.given(thing("plate_rack"), "keepsake", "plate:crab_tree:0") and Shelf.shows(thing("plate_rack")).size() == 1, "one stands in the rack")
	await wait(1.0)
	await picture("rack")
	Calm.part(sim, "mending").merge({"plates": [], "taken": []}, true)


## Eating out of the satchel uses a table that is near.
func satchel() -> void:
	put("dining_table", Vector2i(2, 2))
	put("dining_chair", Vector2i(2, 3))
	main.walker.enter(Vector2i(4, 4), main.home.tile_middle, main.open_at_home)
	main.cooking.eat("roast_taro")
	check(dishes() == 1, "it is put on the table")
	await until(func() -> bool: return main.person.eating > 0.0 and main.person.action == "sit", "and eaten there", 30.0)
	main.walker.go([Vector2i(5, 5)] as Array[Vector2i], false, func() -> void: pass)
	await until(func() -> bool: return main.person.eating == 0.0, "whoever gets up has finished", 4.0)
	await until(func() -> bool: return dishes() == 0, "and it is cleared away", 30.0)


func guests() -> void:
	put("dining_table", Vector2i(2, 2), 1)
	put("dining_chair", Vector2i(1, 2))
	check(dining().put(thing("dining_table"), "dish", "roast_taro"), "a dish is laid")
	var places: Array = dining().guest_places()
	check(places.size() == 1 and places[0].seat == int(thing("dining_chair").uid) and places[0].tile == Vector2i(1, 2), "a guest is told where: %s" % [places])
	check(main.home.way_out(thing("dining_chair")).z.dot(Vector3(1, 0, 0)) > 0.99, "and the chair looks at the table")
	check(dining().guest_ate(places[0].table, places[0].place) and dining().guest_places().is_empty(), "it can be eaten once")
	await until(func() -> bool: return dishes() == 0, "and is cleared away", 30.0)


## A cupboard that is put away and brought back has everything in it once.
func undo() -> void:
	var cupboard := put("dish_cupboard", Vector2i(2, 2))
	sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("bowl")})})
	sim.state.bag.keepsakes = ["plate:wave:4"]
	check(Holds.put(sim, cupboard, "thing", "clay_bowl", 0.0) == 0 and Holds.put(sim, cupboard, "keepsake", "plate:wave:4", 0.0) == 1, "both go in")
	var full := cupboard.duplicate(true)
	var before := MakeSpace._small_things(sim)
	sim.put_away(cupboard)
	var held := MakeSpace._since(before, MakeSpace._small_things(sim))
	check(sim.stored_count("clay_bowl") == 1 and "plate:wave:4" in sim.state.bag.keepsakes, "both come out")
	var back := sim.place_stored("dish_cupboard", Vector2i(2, 2), 0, 0.0)
	MakeSpace._fill_again(sim, back, {"full": full, "held": held})
	check(Holds.count(back) == 2 and sim.stored_count("clay_bowl") == 0 and sim.state.bag.keepsakes.is_empty(), "and in again, once")


func saved() -> void:
	var table := put("dining_table", Vector2i(2, 2))
	Holds.put(sim, table, "dish", "roast_taro", 0.0, 3)
	Holds.put(sim, table, "dish", "taro_loaf", 0.0, 0)
	Meals.mark(sim, table, 0, 1)
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	var kept: Dictionary = again.home.items[0]
	check(Holds.count(kept) == 2, "a laid table is saved as it was")
	check(Meals.sweep(sim) and Holds.count(table) == 1, "what was half eaten is cleared away")
	sim.put_away(table)
	check(Kitchen.bowls(sim, "taro_loaf") == 0 and Kitchen.bowls(sim, "roast_taro") == 2, "and never comes back as food")
