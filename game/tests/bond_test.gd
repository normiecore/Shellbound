extends SceneTree
## How the giant crab gets to know somebody: the rules, then up on the claw and down again in the real game.

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func shells(sim: Sim) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Bond.SHELL)


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	rules()
	await played()
	print("all good" if fails == 0 else "%d failed" % fails)
	quit(fails)


func rules() -> void:
	var day := 86400.0
	var t0 := 1782000000.0
	var sim := Sim.new(content, 7)
	sim.start_new(t0)
	sim.tick(t0)
	check("a new home starts from nothing", Bond.days(sim) == 0)
	for i in 20:
		sim.scratch()
		sim.tick(t0 + i)
	check("a day counts once, however much is done", Bond.days(sim) == 1)
	sim.tick(t0 + 40.0 * day)
	check("days away take nothing off", Bond.days(sim) == 1)
	check("nothing is left before it knows you", Bond.new_visit(sim, t0 + 40.0 * day).is_empty())
	for i in range(1, 6):
		sim.scratch()
		sim.tick(t0 + (40 + i) * day)
	check("different days add up", Bond.days(sim) == 6)
	sim.go_ashore(t0 + 45.0 * day)
	sim.come_home(t0 + 45.0 * day)
	var now := t0 + 46.0 * day
	var left := Bond.new_visit(sim, now)
	check("then it leaves a seed that isn't growing here", left.brought.kind == "seed" and content.plants[left.brought.id].area == content.places[sim.state.crab.place].area and not sim.state.home.plants.any(func(p: Dictionary) -> bool: return p.id == left.brought.id))
	check("one waits, and never piles up", Bond.new_visit(sim, now + 30.0 * day).is_empty() and shells(sim).size() == 1)
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 60)
	check("all of it is kept in a save", Bond.days(again) == 6 and shells(again).size() == 1 and shells(again)[0].brought.id == left.brought.id)
	var had := int(sim.state.bag.seeds.get(left.brought.id, 0))
	var got := Bond.take(sim, left)
	check("taking it puts it in the satchel", got.id == left.brought.id and int(sim.state.bag.seeds[got.id]) == had + 1 and shells(sim).is_empty())
	check("the next is a few days later", Bond.new_visit(sim, now + day).is_empty() and not Bond.new_visit(sim, now + 4.0 * day).is_empty())
	sim.put_away(shells(sim)[0])
	check("picking it up takes what is in it, and the shell isn't stored", shells(sim).is_empty() and sim.stored_count(Bond.SHELL) == 0)
	for id: String in content.plants:
		sim.state.bag.seeds[id] = 1
	sim.state.bag.materials = {"driftwood": 9, "stone": 1, "fibre": 5}
	left = Bond.new_visit(sim, now + 9.0 * day)
	check("with every seed had, it is what there is least of", left.brought == {"kind": "material", "id": "stone", "n": 3})
	left.brought = {"kind": "seed", "id": "nonsense", "n": 1}
	check("a damaged one just goes", Bond.take(sim, left).is_empty() and shells(sim).is_empty())
	var old := Sim.new(content, 7)
	old.start_new(t0)
	old.state.erase("bond")
	old.state.crab.scratches = 30
	old.state.events = []
	for i in 12:
		old.state.events.append({"t": t0 + i * day, "type": "place", "id": "long_sand"})
	old.resume(SaveFile.decode(SaveFile.encode(old.state)), t0 + 12.0 * day)
	check("an older home gets its days", Bond.days(old) >= 12)


func played() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://bond_test.json")
	var sim := Sim.new(content, 7)
	var now := Time.get_unix_time_from_system()
	sim.start_new(now - 20.0 * 86400.0)
	for step: String in ["water", "turned", "shore", "made", "planted", "picked", "nudged", "sky", "nipper"]:
		sim.mark_seen(step)
	sim.state.crab.name = "Barnaby"
	sim.state.crab.gifts = 3
	sim.state.bond = {"days": 12, "last": -1, "sum": 3, "left_utc": null}
	main.save_file.write(sim.state)
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	Engine.time_scale = 4.0
	await create_timer(3.0).timeout
	check("it left something for this visit", shells(main.sim).size() == 1)
	if not shells(main.sim).is_empty():
		main.bond.take(shells(main.sim)[0])
		for i in 600:
			if shells(main.sim).is_empty():
				break
			await process_frame
	check("walking to it and touching it takes it", shells(main.sim).is_empty())
	await create_timer(8.0).timeout
	if main.hud.is_open():
		main.hud.close()
	main.set_mode(main.Mode.HOME)
	main.scratch()
	await create_timer(2.0).timeout
	check("after a scratch it holds out its claw", main.hud.is_open() and main.crab.offer > 0.9)
	main.bond.go_up()
	await create_timer(12.0).timeout
	check("up above the garden: %s" % [main.person.global_position], main.bond.up and main.person.global_position.y > 9.5)
	main.bond.come_down()
	await create_timer(8.0).timeout
	check("and set down at home", main.mode == main.Mode.HOME and not main.bond.up and main.person.global_position.y < 14.0 and main.crab.offer < 0.05 and main.view.shot == "home")
	main.scratch()
	await create_timer(2.0).timeout
	check("asked once a visit", not main.hud.is_open())
	main.bond.go_up()
	await create_timer(9.0).timeout
	main._come_back(Time.get_unix_time_from_system() + 5.0 * 3600.0)
	await create_timer(3.0).timeout
	check("coming back hours later finds them safely at home", not main.bond.up and main.crab.lift == 0.0 and main.view.shot != "lift" and main.person.global_position.y < 14.0)
	Engine.time_scale = 1.0
