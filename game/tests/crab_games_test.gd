extends SceneTree
## What small crabs play together, on open grass and without drawing: every game begins, comes to an end, leaves everyone on
## a tile of their own, and those who come close to each other do not go through each other. Also sending one somewhere, and
## the small things that days together leave on a shell.
##   godot --headless --path game -s res://tests/crab_games_test.gd [GAME]

const SIZE := 9
const CLOSE := ["noses", "berry", "heap", "climb", "dance", "hats"]  ## Games where they stand still near each other.
var failures := 0
var group: SmallCrabs
var now := {"person": Vector3(4, 0, 4), "tile": Vector2i(4, 4), "ahead": {}, "walking": false, "action": "", "seated": false, "light": "day",
	"crab_moving": false, "drowsy": false, "music": false, "taken": {}, "roam": true}
var time := 0.0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var args := OS.get_cmdline_user_args()
	var look := Look.new()
	root.add_child(look)
	var camera := Camera3D.new()
	look.stage.add_child(camera)
	camera.look_at_from_position(Vector3(4, 7, 14), Vector3(4, 0, 4))
	var sim := Sim.new(Content.new(), 5)
	sim.start_new(1_798_000_000.0)
	group = SmallCrabs.new()
	root.add_child(group)
	group.build(look, sim.crabs, func(t: Vector2i) -> Vector3: return Vector3(t.x, 0, t.y), _open, _find)
	group.games = CrabGames.new(group)
	_fill()
	_step()
	for game: String in ["tag", "follow", "hats", "climb", "heap", "dance", "noses", "berry"]:
		if args.is_empty() or args[0] == game:
			for i in 3:
				_play(game)
	_send()
	_leave()
	_shut_off()
	_keepsakes(sim)
	print("Crab games test passed" if failures == 0 else "Crab games test failed")
	quit(mini(failures, 1))


func _open(t: Vector2i) -> bool:
	return Rect2i(0, 0, SIZE, SIZE).has_point(t)


func _find(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	var out: Array[Vector2i] = []
	while not queue.is_empty():
		var here: Vector2i = queue.pop_front()
		if ends.has(here):
			while here != from:
				out.push_front(here)
				here = came[here]
			return out
		for d in SmallCrabs.BESIDE:
			if _open(here + d) and not came.has(here + d) and not avoid.has(here + d) and here + d != now.tile:
				came[here + d] = here
				queue.append(here + d)
	return out


func _fill() -> void:
	for p: SmallCrabs.Pal in group.pals.duplicate():
		group.remove(p)
	var i := 0
	for kind: String in ["biscuit", "berry", "garden", "teacup", "reed", "moss"]:
		var age: String = ["little", "grown", "grand"][i % 3]
		group.add({"uid": i + 1, "kind": kind, "age": age, "shell": ["", "", "smooth"][i % 3], "glaze": 0, "shared": 5}, Vector2i(2 + i % 3 * 2, 2 + i / 3 * 3))
		i += 1


func _step() -> void:
	time += 0.05
	group.step(time, 0.05, now)


func _play(game: String) -> void:
	_fill()
	for p in group.pals:
		p.wait = 5.0
	check(group.games.begin(game), "%s begins" % game)
	var with := group.games.players.duplicate()
	var worst := 0.0
	var n := 0
	while group.games.game == game and n < 1300:
		n += 1
		_step()
		for p in group.pals:
			check(p.tile != now.tile, "%s: nobody stands on the player" % game)
		if game in CLOSE and n % 24 == 0 and not (game == "hats" and group.games._part < 2 or group.games._part_for < 1.0):
			for a: SmallCrabs.Pal in with:
				for b: SmallCrabs.Pal in with:
					if a != b and CrabGames._there(a) and CrabGames._there(b):
						var deep := _through(a, b)
						if deep > worst:
							worst = deep
							if deep > 0.03:
								printerr("  %s after %.1f s: %s %s in %s %s by %.2f, %.2f apart" % [game, n * 0.05, a.c.age, a.pose, b.c.age, b.pose, deep, a.node.position.distance_to(b.node.position)])
	check(worst <= 0.03, "%s: nobody goes through anybody, by %.2f" % [game, worst])
	check(n < 1300, "%s comes to an end" % game)
	for i in 80:
		_step()
	for p in group.pals:
		check(p.rides == null and not p.held or p.rides != null and p.ride_for != INF, "%s: everyone is let go" % game)
	for a: SmallCrabs.Pal in with:
		for b: SmallCrabs.Pal in with:
			check(a == b or a.tile != b.tile or a.rides != null or b.rides != null or not CrabGames._there(a) or not CrabGames._there(b), "%s: a tile for each" % game)


## How big the place is where one goes through another.
func _through(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> float:
	var solid := TriangleMesh.new()
	solid.create_from_faces(_faces(b))
	var tri := _faces(a)
	var box := AABB()
	var any := false
	for i in range(0, tri.size(), 3):
		var hit := solid.intersect_segment(tri[i], tri[i + 1])
		if not hit.is_empty():
			box = box.expand(hit.position) if any else AABB(hit.position, Vector3.ZERO)
			any = true
	return box.size.length()


func _faces(p: SmallCrabs.Pal) -> PackedVector3Array:
	var points := p.whole.points()
	var to := p.node.transform * p.whole.transform
	var out := PackedVector3Array()
	for i: int in p.whole.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]:
		out.append(to * points[i])
	return out


func _send() -> void:
	_fill()
	var p := group.pals[0]
	var got := []
	var way: Array[Vector2i] = [p.tile + Vector2i(0, -1), p.tile + Vector2i(0, -2), p.tile + Vector2i(0, -3)]  # The last is off the grass.
	check(group.send(p, way, func(who: SmallCrabs.Pal) -> void: got.append([who, who.tile])), "it sets off")
	for i in 100:
		_step()
	check(got == [[p, way[-1]]], "it gets there and says so, once: %s %s" % [got.size(), p.tile])


## One that is patted is out of the game, and the rest go on or stop.
func _leave() -> void:
	_fill()
	check(group.games.begin("climb"), "a ride begins")
	var rider: SmallCrabs.Pal = group.games.players[1]
	for i in 300:
		_step()
		if rider.rides:
			break
	check(rider.rides != null, "it is up there")
	group.games.leave(rider)
	for i in 40:
		_step()
	check(rider.rides == null and not rider.held and rider.node.position.y < 0.05 and group.games.game == "", "it gets down when it is wanted")


## Somebody comes to stand in the only way during a game of tag. It ends, and friends are told of no walk that nobody can take.
func _shut_off() -> void:
	_fill()
	for p in group.pals:
		p.wait = 5.0
	check(group.games.begin("tag"), "tag begins")
	var told := []
	group.went = func(p: SmallCrabs.Pal, to: Vector2i, _next: Dictionary) -> void:
		if to != p.tile:
			told.append(to)
	var find := group._find
	group._find = func(_from: Vector2i, _ends: Dictionary, _avoid: Dictionary) -> Array[Vector2i]: return [] as Array[Vector2i]
	for i in 60:
		_step()
	check(group.games.game == "", "tag ends when nobody can be reached")
	check(told.is_empty(), "friends don't see anybody leave: %s" % [told])
	group._find = find
	group.went = Callable()


func _keepsakes(sim: Sim) -> void:
	var c := {"uid": 3, "kind": "berry", "shared": 9}
	sim.crabs._find_keepsake(c)
	check(c.keeps.size() == 3 and sim.crabs.found.is_empty(), "one from an older home has what it should have, and nothing is said: %s" % [c.keeps])
	c.shared = 200
	sim.crabs._find_keepsake(c)
	check(c.keeps.size() == 4 and sim.crabs.found.uid == 3, "it finds one more: %s" % [c.keeps])
	var each := {}
	for k: String in c.keeps:
		each[k] = SmallCrabModels.KEEPS.has(k)
	check(each.size() == 4 and false not in each.values(), "all different, and all can be shown")
