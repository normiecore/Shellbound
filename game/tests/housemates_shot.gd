extends "res://tests/housemates_test.gd"
## Pictures of animals indoors, for looking at. Not a test. Give it a folder after `--`, and a real display.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 780x1688x24" godot --path game --rendering-driver vulkan
##   --rendering-method mobile --audio-driver Dummy --resolution 390x844 -s res://tests/housemates_shot.gd -- FOLDER


func _init() -> void:
	OS.set_environment("ONLY", OS.get_environment("ONLY") if OS.get_environment("ONLY") else "pictures_of_a_cottage")


func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))
	print(name, ": ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")


func lay(one: Critters.One, id: String) -> void:
	main.housemates._shut_off.clear()
	if one.spot == "nest":
		main.housemates._get_up(one)
	main.housemates._send(one, "cosy", thing(id))


func ready_to_draw() -> void:
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens", 60.0)
	await wait(5.0)
	root.size = Vector2i(780, 1688)


func case_pictures_of_a_cottage() -> void:
	await ready_to_draw()
	await quiet_home([["cottage", 1, 1], ["water_bowl", 0, 5], ["flat_stone", 5, 5]])
	company()
	sim.crabs.data.mine = [sim.crabs.data.mine[0]] if not sim.crabs.data.mine.is_empty() else [Homes.full(main.content).crabs.mine[2].merged({"out": true}, true)]
	Kin.about(sim)[0].age = "young"
	await go_in("cottage")
	main.rooms.dress(int(OS.get_environment("STYLE")))
	main.light_override = OS.get_environment("LIGHT") if OS.get_environment("LIGHT") else "day"
	var r := Content.rect_of(main.rooms.room.level).position
	furnish([["stove", r.x + 1, r.y], ["rug", r.x + 2, r.y + 2], ["armchair", r.x + 3, r.y], ["floor_cushion", r.x, r.y + 3], ["bed", r.x + 4, r.y], ["floor_lamp", r.x, r.y + 1]])
	sim.switch(thing("stove"))
	main.home.refresh()
	main.housemates._next = 0.0
	await until(func() -> bool:
		main.housemates._next = 0.0
		return mates().size() == 2 and not main.housemates.crabs.pals.is_empty(), "all three", 60.0)
	lay(mates()[1], "stove")
	for id: String in OS.get_environment("ON").split(","):
		lay(mates()[0], id)
		main.housemates._cosy_in = 999.0
		await wait(9.0)
		await shoot(id)


func case_picture_of_a_drawn_room() -> void:
	await ready_to_draw()
	await plot()
	company()
	build(square(Vector2i(1, 1), 4, 3))
	for each: Array in [["armchair", 1, 1], ["floor_cushion", 4, 1], ["rug", 2, 2]]:
		sim.state.bag.stored_items.append({"id": each[0], "from_place": "long_sand", "skin": null})
		sim.place_stored(each[0], Vector2i(each[1], each[2]), 0, main.clock.now())
	main.home.refresh()
	stand(Vector2i(4, 3))
	await until(func() -> bool: return is_instance_valid(main.kin.out) and main.kin.out.ones.size() > 0 and main.kin.out.ones[0].seat.get("cosy", false), "somebody lies down", 60.0)
	await wait(5.0)
	await shoot("drawn_room")


func case_picture_of_a_guest() -> void:
	await ready_to_draw()
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	sim.state.kitchen.dishes = {"roast_taro": 2}
	furnish([["dining_table", r.x + 2, r.y + 2, 1], ["dining_chair", r.x + 1, r.y + 2], ["dining_chair", r.x + 3, r.y + 2], ["rug", r.x + 3, r.y]])
	var dining: Node = main.furniture.sets.dining
	for i in 2:
		dining.put(thing("dining_table"), "dish", "roast_taro")
	dining.sit(thing("dining_chair"))
	main.housemates._next = 0.0
	await until(func() -> bool: return mates().any(func(o: Critters.One) -> bool: return o.act == "drink"), "somebody eats", 60.0)
	await wait(1.5)
	await shoot("guest")
