extends "res://tests/faults.gd"
## Small crabs at home keep out of each other: nobody stands in the same place as anybody else, nobody walks through
## anybody, and two who must share a place share it by one sitting on the other's shell.


## How far apart the middles of two crabs that stand must be, by their size. Nearer than this one is in the other. Claws may brush, as in a row of them trying on hats.
static func apart(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> float:
	return minf(0.64, (CrabGames.SIDE[a.c.age] + CrabGames.SIDE[b.c.age]) * 0.8)


static func ground(p: SmallCrabs.Pal) -> bool:
	return p.rides == null and not p.held and p.hop.is_empty() and p.node.visible


## Everybody else at home: [name, where, how near is too near].
func others() -> Array:
	var out := [["person", main.person.position, 0.40]]
	var nipper: Dictionary = main.nipper.place()
	if not nipper.is_empty() and main.nipper._hop >= 1.0:
		out.append(["nipper", nipper.at, 0.60])
	for id: String in main.home.animals:
		var node: Node3D = main.home.animals[id]
		if node.visible and node is Crablets:  # Each where it is. The line itself is where they are going.
			for who: String in Crablets.WHO:
				if node.one(who).visible:
					out.append([id, main.home.to_local(node.one(who).global_position), 0.30])
		elif node.visible:
			out.append([id, main.home.to_local(node.global_position), 0.35])
	return out


## Watches them for so many seconds of the game, and says for how long any two were in each other.
func watch(seconds: float, what: String) -> float:
	var group: SmallCrabs = main.crabs.at_home
	var bad := 0.0
	var seen := {}
	var met := {}
	var n := 0
	var rides := 0
	var t := 0.0
	while t < seconds:
		await process_frame
		var dt := root.get_process_delta_time()
		t += dt
		n += 1
		var around := others()
		for i in group.pals.size():
			var a := group.pals[i]
			rides += int(a.rides != null)
			for who: Array in around:
				var off: Vector3 = who[1] - a.node.position
				if ground(a) and absf(off.y) < 0.4 and Vector2(off.x, off.z).length() < who[2]:
					var worst: Array = met.get(who[0], [9.0, "", 0.0])
					if Vector2(off.x, off.z).length() < worst[0]:
						worst = [Vector2(off.x, off.z).length(), "%s at %s '%s' path %d perch %s" % [a.c.kind, a.tile, a.pose, a.path.size(), not a.perch.is_empty()], worst[2]]
					worst[2] += dt
					met[who[0]] = worst
			for j in range(i + 1, group.pals.size()):
				var b := group.pals[j]
				if not ground(a) or not ground(b):
					continue
				var gap := a.node.position.distance_to(b.node.position)
				if gap < apart(a, b):
					bad += dt
					var key := "%s+%s" % [a.c.kind, b.c.kind]
					var worst: Array = seen.get(key, [9.0, "", 0.0])
					if gap < worst[0]:
						worst = [gap, "%s '%s' path %d perch %s | %s '%s' path %d perch %s, game %s" % [a.tile, a.pose, a.path.size(), not a.perch.is_empty(), b.tile, b.pose, b.path.size(), not b.perch.is_empty(), group.games.game], worst[2]]
					worst[2] += dt
					seen[key] = worst
	for key: String in seen:
		if seen[key][2] > 0.15 or OS.has_environment("TELL"):
			print("  %s: %s for %.1f s, nearest %.2f: %s" % [what, key, seen[key][2], seen[key][0], seen[key][1]])
	for who: String in met:
		print("  %s: %s stood in a crab for %.1f s, nearest %.2f: %s" % [what, who, met[who][2], met[who][0], met[who][1]])
		if who in ["nipper", "person", "crablets"]:
			bad += met[who][2]
	print("  %s: %.1f of %.0f seconds in each other, somebody up on a shell %d%% of the time" % [what, bad, t, 100 * rides / maxi(n, 1)])
	return bad


## Nipper used to stand in small crabs, as he did not look where they were.
func case_nipper_and_a_sleeping_crab() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.slice(0, 6)
	s.home.plants = []
	await open_home(s)
	var group: SmallCrabs = main.crabs.at_home
	var p := group.pals[0]
	p.path.clear()
	p.perch = {}
	p.tile = group.free_near(Vector2i(2, 2), p)
	p.node.position = main.home.tile_middle(p.tile)
	group.set_pose(p, "nap", 60.0)
	check(not main.nipper._open(p.tile), "he doesn't go where one sleeps")
	main.nipper._place(p.tile)
	await wait(2.0)
	check(p.tile != main.nipper._tile and p.node.position.distance_to(main.nipper.body.position) > 0.6, "and if he lands there, it moves over")


## A home can open with the player on a crab's tile. It used to be pushed into its neighbour and stay there for seconds.
func case_the_player_on_its_tile() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.slice(0, 6)
	s.home.plants = []
	await open_home(s)
	var group: SmallCrabs = main.crabs.at_home
	var p := group.pals[0]
	p.path.clear()
	p.perch = {}
	p.hop = {}
	p.tile = main.walker.tile
	p.node.position = main.home.tile_middle(p.tile)
	group.set_pose(p, "peer", 60.0)
	await wait(1.5)
	check(p.tile != main.walker.tile and p.node.position.distance_to(main.person.position) > 0.6, "it makes room for the player at once")


## Two put on one tile, as an interrupted game or a hand could leave them, end up one on the other and then apart.
func case_two_on_one_tile() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.slice(0, 6)
	s.home.plants = []
	s.crabs.mine = s.crabs.mine.slice(0, 2)
	s.crabs.mine[0].merge({"kind": "biscuit", "age": "grown", "out": true}, true)
	s.crabs.mine[1].merge({"kind": "berry", "age": "little", "out": true}, true)
	await open_home(s)
	var group: SmallCrabs = main.crabs.at_home
	var tile := group.free_near(Vector2i(2, 2), group.pals[0])
	for p in group.pals:
		p.path.clear()
		p.perch = {}
		p.hop = {}
		p.tile = tile
		p.node.position = main.home.tile_middle(tile)
		group.set_pose(p, "", 60.0)
	await wait(1.5)
	check(group.pals[1].rides == group.pals[0], "the little one is up on the shell of the big one")
	await until(func() -> bool: return group.pals[1].rides == null and group.pals[1].hop.is_empty(), "it gets down again", 30.0)
	check(group.pals[0].tile != group.pals[1].tile, "on a tile of its own")


func case_a_full_garden() -> void:
	await open_home(Homes.full(Content.new()))
	check(await watch(400.0, "full garden") < 1.0, "they keep out of each other in a full garden")


func case_an_open_garden() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.slice(0, 6)
	s.home.plants = s.home.plants.slice(0, 4)
	await open_home(s)
	check(await watch(400.0, "open garden") < 1.0, "they keep out of each other in an open garden")


func case_a_small_garden() -> void:
	var s := Homes.full(Content.new())
	s.home.terraces = ["low"] if "low" in s.home.terraces else s.home.terraces.slice(0, 1)
	var sim2 := Sim.new(Content.new(), 7)
	sim2.state = s
	s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return sim2.terrace_of(Sim.tile_of(i)) != "")
	s.home.plants = s.home.plants.filter(func(i: Dictionary) -> bool: return sim2.terrace_of(Sim.tile_of(i)) != "")
	await open_home(s)
	check(await watch(400.0, "small garden") < 1.0, "they keep out of each other in a small garden")
