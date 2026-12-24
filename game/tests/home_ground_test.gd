extends "res://tests/home_base.gd"
## Joins fences, walls and paths, walks through a gate, turns tiles, rakes sand and has a picnic, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_ground_test.gd


func at(tile: Vector2i, ground := false) -> Dictionary:
	return sim.item_at(tile, ground)


func shape(tile: Vector2i, ground := false) -> String:
	return main.home.drawn(at(tile, ground)).get_slice("~", 1) if "~" in main.home.drawn(at(tile, ground)) else "alone"


## Which sides of a tile the piece on it reaches, seen from above, worked out from what is really drawn there.
func reaches(tile: Vector2i, ground := false) -> Array:
	var node: Node3D = main.home.things[int(at(tile, ground).uid)]
	var box: AABB = Transform3D(node.basis.orthonormalized(), Vector3.ZERO) * (node.get_child(0) as MeshInstance3D).mesh.get_aabb()
	return [box.position.z < -0.47, box.end.x > 0.47, box.end.z > 0.47, box.position.x < -0.47]


func stand(tile: Vector2i) -> void:
	main.walker.enter(tile, main.home.tile_middle, main.open_at_home)


func clear() -> void:
	sim.state.home.items = []
	main.home.refresh()


func play() -> void:
	joined()
	await by_hand()
	await gate()
	await mosaic()
	await sand()
	await picnic()
	await flags()
	reopen()
	# Built from the satchel beside another, it goes together in the shape it will have.
	clear()
	put("picket_fence", Vector2i(0, 0))
	await make_by_hand("picket_fence")


func joined() -> void:
	for kind: String in Joins.KINDS:
		clear()
		var ground := sim.content.is_ground(kind)
		put(kind, Vector2i(2, 2), 1)
		check(shape(Vector2i(2, 2), ground) == "alone" and is_equal_approx(main.home.rest_of(at(Vector2i(2, 2), ground)).basis.get_euler().y, -PI * 0.5), "one %s alone keeps its turn" % kind)
		# All sixteen ways to have neighbours, whatever turn anything was given.
		for mask in 16:
			for turn: int in [0, 1, 3]:
				clear()
				put(kind, Vector2i(2, 2), turn)
				for i in 4:
					if mask & 1 << i:
						put(kind, Vector2i(2, 2) + Joins.ALONG[i], (i + turn) % 4)
				if mask == 0:
					continue
				var got := reaches(Vector2i(2, 2), ground)
				if kind != "path":  # The end of a path may be a stone near the edge.
					for i in 4:
						check(got[i] == bool(mask & 1 << i) or not bool(mask & 1 << i) and mask in [1, 2, 4, 8], "%s joins what is there: %s for %d, turned %d" % [kind, got, mask, turn])
				var want: String = ["", "end", "", "tee", "cross"][[mask & 1, mask >> 1 & 1, mask >> 2 & 1, mask >> 3 & 1].count(1)]
				check(shape(Vector2i(2, 2), ground) == want if want != "" else shape(Vector2i(2, 2), ground) == ("straight" if mask in [5, 10] else "corner"), "%s with neighbours %d is a %s" % [kind, mask, shape(Vector2i(2, 2), ground)])
				var facing := (main.home.way_out(at(Vector2i(2, 2), ground)) * Vector3(0, 0, 1)).round() as Vector3
				for i in 4:
					check(Vector2i(int(facing.x), int(facing.z)) != Joins.ALONG[i] or not mask & 1 << i, "nobody sits on a %s with their legs in the next one (%d, %d)" % [kind, mask, turn])
	clear()
	put("fence", Vector2i(1, 1))
	put("low_wall", Vector2i(2, 1))
	check(shape(Vector2i(1, 1)) == "alone", "a fence does not join a wall")
	clear()
	put("fence", Vector2i(3, 0))
	if "terrace_2" in sim.state.home.terraces:
		put("fence", Vector2i(3, -1))
		check(shape(Vector2i(3, 0)) == "alone", "nor a fence on another level")
	for kind: String in Joins.FENCES:
		clear()
		put(kind, Vector2i(2, 1))
		var it := put("gate", Vector2i(2, 2), 0)
		put(kind, Vector2i(2, 3))
		put(kind, Vector2i(3, 3))
		check(absf(absf(main.home.rest_of(it).basis.get_euler().y) - PI * 0.5) < 0.01, "a gate stands in line with the %s" % kind)
		check(shape(Vector2i(2, 1)) == "end" and shape(Vector2i(2, 3)) == "corner", "and the %s joins the gate" % kind)


## Lifting a piece out of a run, and setting it down again.
func by_hand() -> void:
	clear()
	for x in 3:
		put("fence", Vector2i(1 + x, 2))
	stand(Vector2i(2, 4))
	await wait(1.0)
	await recentre()
	var middle := at(Vector2i(2, 2))
	var from := on_screen(main.home.things[int(middle.uid)].global_transform * Vector3(0, 0.3, 0))
	check(int(main.hands.thing_at(from).get("uid", -1)) == int(middle.uid), "the middle piece can be touched")
	touch(from, true)
	await until(func() -> bool: return main.hands.busy(), "it comes loose")
	check(shape(Vector2i(1, 2)) == "alone" and shape(Vector2i(3, 2)) == "alone", "the others close up when it is lifted")
	await wait(0.3)
	touch(from, false)
	await wait(1.0)
	check(shape(Vector2i(1, 2)) == "end" and shape(Vector2i(2, 2)) == "straight", "and join again when it is back")
	main.hands.turn(middle)
	await wait(0.5)
	check(shape(Vector2i(2, 2)) == "straight" and reaches(Vector2i(2, 2))[1], "turning a piece of a run leaves the run whole")


func gate() -> void:
	clear()
	for x in 6:
		put("gate" if x == 3 else "fence", Vector2i(x, 2))
	stand(Vector2i(3, 5))
	check(main.walker.find_path(Vector2i(3, 5), {Vector2i(3, 0): true}).is_empty(), "a shut gate is shut")
	await tap_thing("gate", Vector3(0, 0.45, 0))
	await until(func() -> bool: return main.open_at_home(Vector2i(3, 2)), "a touch opens the gate")
	await wait(1.0)
	var leaf: Node3D = main.home.part_of(int(thing("gate").uid), "left")
	check(absf(leaf.rotation.y) > 1.3, "it stands open")
	check(absf(leaf.rotation.y + 1.45 * float(HomeSet.own(thing("gate"), "open"))) < 0.05, "and is where the home says it is")
	main.walker.go([Vector2i(3, 0)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == Vector2i(3, 0) and not main.walker.is_walking(), "and is walked through")
	check(main.open_at_home(Vector2i(3, 2)), "it stays open behind you")
	await tap_thing("gate", Vector3(-0.35, 0.5, 0))
	await until(func() -> bool: return not main.open_at_home(Vector2i(3, 2)), "another touch shuts it")
	await wait(1.0)
	var it := thing("gate")
	main.furniture.sets.ground.keep(it, "open", 1)
	main.furniture.put_away(it)
	sim.put_away(it)
	main.home.refresh()
	check(sim.state.bag.stored_items[-1].get("look") == null, "an open gate goes into the satchel shut")


func mosaic() -> void:
	clear()
	for x in 2:
		put("mosaic", Vector2i(2 + x, 2))
	stand(Vector2i(2, 5))
	await recentre()
	var spot := func() -> Vector2: return on_screen(main.home.global_transform * main.home.tile_middle(Vector2i(2, 2)))
	await bring(spot)
	await tap_at(spot.call())
	await until(func() -> bool: return main.walker.tile == Vector2i(2, 2) and not main.walker.is_walking(), "from far off, a tile is walked to")
	check(int(at(Vector2i(2, 2), true).turn) == 0, "and is not turned")
	stand(Vector2i(2, 3))
	await wait(0.5)
	for i in 5:
		await tap_at(spot.call())
		await wait(0.5)
		check(int(at(Vector2i(2, 2), true).turn) == (i + 1) % 4, "touch %d from beside it turns it" % (i + 1))
		check(main.walker.tile == Vector2i(2, 3), "and nobody walks off")
	var node: Node3D = main.home.things[int(at(Vector2i(2, 2), true).uid)]
	check(absf(wrapf(node.rotation.y + PI * 0.5, -PI, PI)) < 0.02, "it lies the way it was turned")


func sand() -> void:
	clear()
	put("sand_garden", Vector2i(2, 2))
	stand(Vector2i(2, 5))
	var seen := {}
	for i in 4:
		var was: String = main.home.drawn(thing("sand_garden"))
		seen[was] = true
		await tap_thing("sand_garden", Vector3(0, 0.08, 0))
		await until(func() -> bool: return main.home.drawn(thing("sand_garden")) != was, "raking changes the sand")
		await wait(0.5)
	check(seen.size() == 4 and main.home.drawn(thing("sand_garden")) == "sand_garden", "four patterns, and round again: %s" % [seen.keys()])
	# Taken up in the middle of it.
	await tap_thing("sand_garden", Vector3(0, 0.08, 0))
	await until(func() -> bool: return main.person.action == "stir", "raking again")
	var it := thing("sand_garden")
	main.furniture.put_away(it)
	sim.put_away(it)
	main.home.refresh()
	await wait(2.0)
	check(main.person.action == "", "with the garden gone the hands are free")


func picnic() -> void:
	clear()
	put("picnic_blanket", Vector2i(2, 2))
	stand(Vector2i(5, 4))  # Out of the way of the taps.
	await recentre()
	for tile: Vector2i in [Vector2i(3, 3), Vector2i(2, 3)]:
		var spot := func() -> Vector2: return on_screen(main.home.global_transform * (main.home.tile_middle(tile) + Vector3(0, 0, 0.2)))
		await bring(spot)
		await tap_at(spot.call())
		await until(func() -> bool: return main.person.action == "floor" and main.walker.tile == tile, "sitting on the blanket at %s" % tile)
		await wait(0.6)
	Kitchen.give_bowl(sim, "berry_cakes")
	Kitchen.give_bowl(sim, "berry_cakes")
	var had := Kitchen.bowls(sim, "berry_cakes")
	check(main.furniture.given(thing("picnic_blanket"), "dish", "berry_cakes"), "the blanket takes a dish")
	check(Kitchen.bowls(sim, "berry_cakes") == had - 1 and HomeSet.own(thing("picnic_blanket"), "dishes") == ["berry_cakes"], "and it leaves the satchel")
	check(main.home.things[int(thing("picnic_blanket").uid)].get_child_count() == 2, "it can be seen there")
	check(not main.furniture.given(thing("picnic_blanket"), "gift", "pigface"), "flowers are not lunch")
	stand(Vector2i(5, 4))
	await recentre()
	var bowl := func() -> Vector2: return on_screen(main.home.things[int(thing("picnic_blanket").uid)].global_transform * (preload("res://look/models/home/ground.gd").DISHES[0] + Vector3(0, 0.05, 0)))
	await bring(bowl)
	sim.state.kitchen.fed_until_utc = null
	await tap_at(bowl.call())
	await until(func() -> bool: return HomeSet.own(thing("picnic_blanket"), "dishes") == [] and Kitchen.is_fed(sim, main.clock.now()), "a touch on the bowl eats it", 40.0)
	check(Kitchen.bowls(sim, "berry_cakes") == had - 1, "one bowl eaten, once")
	await wait(1.0)
	var it := thing("picnic_blanket")
	main.furniture.given(it, "dish", "berry_cakes")
	main.furniture.put_away(it)
	sim.put_away(it)
	main.home.refresh()
	check(Kitchen.bowls(sim, "berry_cakes") == had - 1 and sim.state.bag.stored_items[-1].get("look") == null, "what lay on it goes back in the satchel")
	await wait(1.0)


func flags() -> void:
	clear()
	put("bunting", Vector2i(1, 2))
	stand(Vector2i(2, 4))
	check(main.open_at_home(Vector2i(2, 2)) and not main.open_at_home(Vector2i(1, 2)), "you walk under the middle of the flags and not through the posts")
	await tap_thing("bunting", Vector3(-0.75, 1.85, 0))
	var part: Node3D = main.home.part_of(int(thing("bunting").uid), "flags")
	await until(func() -> bool: return absf(part.rotation.x) > 0.2, "they flutter")
	await until(func() -> bool: return part.rotation.x == 0.0, "and settle")


func reopen() -> void:
	clear()
	var it := put("gate", Vector2i(2, 2))
	main.furniture.sets.ground.keep(it, "open", -1)
	var garden := put("sand_garden", Vector2i(3, 0))
	main.furniture.sets.ground.keep(garden, "sand", 2)
	var again := Sim.new(sim.content, 1)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), main.clock.now())
	var back := again.item_at(Vector2i(2, 2))
	check(again.goes_under(back, Vector2i(2, 2)), "an open gate is open after closing the game")
	check(FurnitureModels.drawn(again.item_at(Vector2i(3, 0)), again, "") == "sand_garden~spiral", "and the sand is as it was left")
