class_name Shore
extends Node3D
## One landing: a 16 by 16 tile diorama. In its own space +z is out to sea, where the crab waits.
## A layout is drawn in rows from inland to the sea. Digits are ground height in half metres. A letter marks something:
##   ~ water you can't enter   = a walkway over water   ^ blocked ground at the height to its left

const SIZE := 16
const LAYOUTS := {
	"long_sand": [
		"5554433333445555",
		"5544433223344555",
		"4443322222233445",
		"4432222222222344",
		"3322111111112233",
		"2221111111111223",
		"2211111111111122",
		"2111111111111112",
		"1111111111111111",
		"1111111111111111",
		"1111111111111111",
		"1111111111111111",
		"~111111111111111",
		"~~11111111111111",
		"~~~~~~1111111~~~",
		"~~~~~~~~1111~~~~",
	],
	"river_mouth": [
		"5544433~~~334455",
		"5443332~~~233445",
		"4433222~~~222344",
		"4332222~~~222334",
		"3322221~~~122233",
		"3222111~~~112223",
		"2221111~~~111222",
		"2211111===111122",
		"2111111===111112",
		"2111111~~~111111",
		"1111111~~~~11111",
		"111111~~~~~~1111",
		"111111~~~~~~~111",
		"111111~~~~~~~~11",
		"~1111~~~~~~~~~~1",
		"~~~~~~~~~~~~~~~~",
	],
	"washing_cove": [
		"7776655544556777",
		"7766555444455667",
		"6665544333445566",
		"6655443333344556",
		"5554433222334455",
		"5544332222233445",
		"4443322222223344",
		"4433222222222334",
		"3332221111122233",
		"3322211111112223",
		"2222111111111222",
		"2211111111111122",
		"~111111==1111111",
		"~~~~~~~==~~~~~~~",
		"~~~~~~~==~~~~~~~",
		"~~~~~~~==~~~~~~~",
	],
}
## Where you step ashore, where things lie, and who is where. Tiles are [across, towards the sea].
const SPOTS := {
	"long_sand": {
		"entry": [10, 13], "pickups": [[4, 11], [8, 9], [12, 12], [6, 6], [13, 8], [3, 8], [10, 5], [9, 14], [7, 12], [2, 11], [11, 7]],
		"crablets": [11, 10], "secret": [4, 5],
	},
	"river_mouth": {
		"entry": [2, 13], "pickups": [[3, 11], [5, 9], [11, 9], [12, 6], [4, 5], [2, 8], [13, 9], [5, 7], [12, 8]],
		"tree_frog": [11, 11], "hawk_moths": [12, 7], "bartle": [4, 12], "lamp": [5, 11],
	},
	"washing_cove": {"entry": [7, 14], "pickups": [[3, 11], [11, 11], [6, 9], [9, 7], [12, 10], [2, 10], [6, 10]]},
}
const GROUND := {
	"long_sand": [Color("f3deae"), Color("ecd79c"), Color("b9c274")],
	"river_mouth": [Color("cdb98a"), Color("8fae62"), Color("5f9a55")],
	"washing_cove": [Color("ead7ac"), Color("93b866"), Color("7aa85a")],
}
const SIDE := {"long_sand": Color("d9b27c"), "river_mouth": Color("8f6f54"), "washing_cove": Color("a98a68")}

const GLIMMER_AFTER := 9.0  ## Seconds since the last thing was picked up.

static var bare := false  ## Without grass and shells, for tests/fit.gd: those may brush against people.
static var _star_mesh: ArrayMesh
var place := ""
var people := {}
var animals := {}
var pickup_nodes: Array[Node3D] = []
var berg: Iceberg  ## Run aground at the left end, while it is here.
var _look: Look
var _blocked := {}
var _lamp_glow: MeshInstance3D
var _tall: MeshKit  ## Trees and houses, which sink out of the way when they are in front of the player.
var _ring: Node3D
var _contact := Contact.new()


static func tile_height(at_place: String, tile: Vector2i) -> float:
	if tile.x < 0 or tile.y < 0 or tile.x >= SIZE or tile.y >= SIZE:
		return -4.0
	var c: String = LAYOUTS[at_place][tile.y][tile.x]
	if c == "~":
		return -1.0
	return 0.5 if c == "=" else 0.1 + 0.35 * (c.to_int() - 1) + (0.15 if tile.y < 12 else 0.0)


## From the crab's back it is part of the distance, and is drawn once and without shadows.
func set_far(far: bool) -> void:
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		node.layers = 2 if far else 1
		if not node is Contact:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func can_walk(tile: Vector2i) -> bool:
	if berg and Iceberg.has(tile):
		return Iceberg.can_walk(tile)
	if people.has("bartle") and tile == spot("bartle") or animals.has("tree_frog") and tile == spot("tree_frog"):
		return false
	return tile_height(place, tile) > 0.0 and not _blocked.has(tile)


func _keep_off(tiles: Array) -> void:
	for t: Array in tiles:
		_blocked[Vector2i(t[0], t[1])] = true


## Where a small animal goes when somebody's feet are about to land on it.
static func out_of_the_way(spot: Vector3, watcher: Vector3) -> Vector3:
	var gap := Vector2(spot.x - watcher.x, spot.z - watcher.z)
	if absf(spot.y - watcher.y) > 0.5 or gap.length() >= 0.62:
		return spot
	var way := gap.normalized() * 0.62 if gap.length() > 0.01 else Vector2(0.62, 0)
	return Vector3(watcher.x + way.x, spot.y, watcher.z + way.y)


func spot(what: String) -> Vector2i:
	var t: Array = SPOTS[place][what]
	return Vector2i(t[0], t[1])


## Middle of a tile, on the ground, in this landing's space.
func at(tile: Vector2i) -> Vector3:
	if berg and Iceberg.has(tile):
		return Iceberg.at(tile)
	return Vector3(tile.x - 7.5, tile_height(place, tile), tile.y - 7.5)


func build(look: Look, id: String) -> void:
	_look = look
	place = id
	transform = Island.landing(id)
	var m := MeshKit.new(hash(id) % 1000)
	m.glow = -1.75  # Matt ground.
	_ground(m)
	m.glow = 0.0
	_tall = MeshKit.new(hash(id) % 1000 + 1)
	call("_dress_" + id, m)
	_contact.finish()
	add_child(_contact)
	_look.put(m, self)
	_look.put(_tall, self).material_override = _look.tall


func _ground(m: MeshKit) -> void:
	for y in SIZE:
		for x in SIZE:
			var tile := Vector2i(x, y)
			var c: String = LAYOUTS[place][y][x]
			if c == "=":
				var wood := m.vary(Color("b79a76"), 0.03)
				var along := c == "=" and place == "washing_cove"
				for i in 3:
					var o := -0.33 + i * 0.33
					m.box(Vector3(x - 7.5 + (0.0 if along else o), 0.45, y - 7.5 + (o if along else 0.0)), Vector3(0.98 if along else 0.30, 0.09, 0.30 if along else 0.98), wood)
				if (x + y) % 2 == 0:
					m.stick(Vector3(x - 7.5, -2.0, y - 7.5), Vector3(x - 7.5, 0.42, y - 7.5), 0.09, Color("7a5f48"))
				continue
			var h := tile_height(place, tile)
			if h < 0.0:
				continue
			var level := clampi(c.to_int() - 1, 0, 9)
			var colors: Array = GROUND[place]
			var top := m.vary(colors[0].lerp(colors[1], clampf(level * 0.6, 0, 1)).lerp(colors[2], clampf(level * 0.5 - 0.8, 0, 1)).darkened(0.035 * ((x + y) & 1)), 0.015)
			if y >= 12:
				top = top.lerp(Color("cdb287"), 0.35)
			var a := Vector3(x - 8.0, h, y - 8.0)
			var inside := a + Vector3(0.5, -3.0, 0.5)
			m.quad(a, a + Vector3(1, 0, 0), a + Vector3(1, 0, 1), a + Vector3(0, 0, 1), top, inside)
			for d: Array in [[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector2i(0, -1)], [Vector3(1, 0, 0), Vector3(1, 0, 1), Vector2i(1, 0)],
					[Vector3(1, 0, 1), Vector3(0, 0, 1), Vector2i(0, 1)], [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector2i(-1, 0)]]:
				var low := maxf(tile_height(place, tile + d[2]), -1.4)
				var from := h
				var lip := level >= 2
				while from > low + 0.02:
					var to := maxf(from - (0.16 if lip else 0.35), low)
					var face := top.darkened(0.12) if lip else m.vary(SIDE[place], 0.04)
					lip = false
					m.quad(a + d[0] + Vector3(0, from - h, 0), a + d[1] + Vector3(0, from - h, 0), a + d[1] + Vector3(0, to - h, 0), a + d[0] + Vector3(0, to - h, 0), face, inside)
					from = to


func _block(m: MeshKit, x: int, y: int, draw: Callable, size: float) -> void:
	_blocked[Vector2i(x, y)] = true
	var here := at(Vector2i(x, y))
	draw.call(m, here, size)
	_contact.add(Transform3D(Basis.IDENTITY, here), Vector2.ONE * 0.75 * size, 0.6)
	_stands(m, here)


## Everything drawn into `m` since the last call belongs to something standing here.
func _stands(m: MeshKit, here: Vector3) -> void:
	var from := m.anchors.size()
	m.anchors.resize(m.points.size())
	for i in range(from, m.points.size()):
		m.anchors[i] = Vector2(here.x, here.z)


func _scatter(m: MeshKit, count: int, low: int, draw: Callable) -> void:
	if bare:
		return
	for i in count:
		var t := Vector2i(m.rng.randi() % SIZE, m.rng.randi() % 12)
		if LAYOUTS[place][t.y][t.x].to_int() >= low and not _blocked.has(t):
			draw.call(at(t) + Vector3(m.rng.randf_range(-0.4, 0.4), 0, m.rng.randf_range(-0.4, 0.4)))


func _dress_long_sand(m: MeshKit) -> void:
	for p: Array in [[1, 4, 1.25], [14, 5, 1.4], [15, 9, 1.1], [0, 8, 1.2], [13, 3, 1.0]]:
		_block(_tall, p[0], p[1], Scenery.palm, p[2])
	for p: Array in [[14, 11, 1.3], [2, 10, 0.9], [15, 12, 1.0]]:
		_block(m, p[0], p[1], Scenery.rock, p[2])
	_keep_off([[13, 11]])
	var grass := func(p: Vector3) -> void: m.tuft(p, 9, 0.6, Color("9fb069"), Color("ece2a4"), 0.04, 0.7)
	_scatter(m, 60, 2, grass)
	_scatter(m, 14, 1, func(p: Vector3) -> void: m.ball(p + Vector3(0, 0.03, 0), Vector3(0.09, 0.05, 0.07), m.vary(Color("f0b9a0")), 6, 4))
	# A big pale log to look at the sea from.
	for x in range(5, 8):
		_blocked[Vector2i(x, 10)] = true
	m.tube([at(Vector2i(5, 10)) + Vector3(-0.3, 0.25, 0), at(Vector2i(6, 10)) + Vector3(0, 0.32, 0.1), at(Vector2i(7, 10)) + Vector3(0.4, 0.22, -0.1)], [0.26, 0.30, 0.18], Color("d2c3a6"), 9, 9)
	m.tube([at(Vector2i(6, 10)) + Vector3(0.3, 0.5, 0), at(Vector2i(6, 10)) + Vector3(0.7, 1.1, -0.3)], [0.1, 0.03], Color("c6b698"), 6, 3)


func _dress_river_mouth(m: MeshKit) -> void:
	for p: Array in [[0, 6, 1.5], [1, 3, 1.4], [15, 5, 1.5], [14, 3, 1.3], [0, 10, 1.2]]:
		_block(_tall, p[0], p[1], Scenery.broadleaf, p[2])
	for p: Array in [[8, 13, 1.3], [11, 13, 1.5], [9, 10, 1.0], [13, 14, 1.2], [14, 12, 1.1]]:
		_block(_tall, p[0], p[1], Scenery.mangrove, p[2])
	_keep_off([[0, 9], [10, 9], [14, 2], [14, 13]])  # Under low leaves.
	_scatter(m, 34, 2, func(p: Vector3) -> void: Scenery.fern(m, p, m.rng.randf_range(0.6, 1.0)))
	_scatter(m, 30, 1, func(p: Vector3) -> void: m.tuft(p, 7, 0.5, Color("6f9455"), Color("c9d58a"), 0.04))
	# The old river lamp, and everything Bartle has packed.
	_blocked[spot("lamp")] = true
	var lamp := at(spot("lamp"))
	m.tube([lamp, lamp + Vector3(0.05, 1.6, 0), lamp + Vector3(0, 2.7, 0), lamp + Vector3(0.45, 3.0, 0), lamp + Vector3(0.75, 2.75, 0)], [0.10, 0.08, 0.07, 0.05, 0.04], Color("56605f"), 7, 14)
	m.box(lamp + Vector3(0.75, 2.62, 0), Vector3(0.38, 0.06, 0.38), Color("56605f"))
	m.box(lamp + Vector3(0.75, 2.10, 0), Vector3(0.34, 0.06, 0.34), Color("56605f"))
	var bags := [[Vector3(0, 0.22, 0), Vector3(0.7, 0.44, 0.45), Color("8a5a44")], [Vector3(0.02, 0.58, 0), Vector3(0.6, 0.28, 0.4), Color("4f7f86")],
		[Vector3(0, 0.80, 0.02), Vector3(0.42, 0.16, 0.34), Color("e9b44c")], [Vector3(-0.55, 0.16, 0.15), Vector3(0.32, 0.32, 0.3), Color("c9b48a")]]
	_blocked[Vector2i(3, 12)] = true
	for b: Array in bags:
		m.box(at(Vector2i(3, 12)) + b[0], b[1], b[2], Vector3(0, m.rng.randf_range(-0.2, 0.2), 0))
	m.tube([at(Vector2i(3, 12)) + Vector3(0.1, 0.86, 0), at(Vector2i(3, 12)) + Vector3(0.12, 1.25, 0)], [0.02, 0.02], Color("a98a66"), 5, 1)
	m.ball(at(Vector2i(3, 12)) + Vector3(0.12, 1.27, 0), Vector3(0.3, 0.09, 0.3), Color("d9694a"), 10, 5)


func _dress_washing_cove(m: MeshKit) -> void:
	var houses := [[2, 5, 0.35, Color("f2e9d8"), Color("b9573f")], [13, 6, -0.45, Color("e8d2b0"), Color("5f7480")], [14, 2, -0.3, Color("eec7a6"), Color("8c4f42")], [1, 1, 0.3, Color("d9e0dc"), Color("b9573f")]]
	for h: Array in houses:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				_blocked[Vector2i(h[0] + dx, h[1] + dy)] = true
		Scenery.cottage(_tall, at(Vector2i(h[0], h[1])), h[2], h[3], h[4])
		_stands(_tall, at(Vector2i(h[0], h[1])))
	# Washing between two houses. Nobody is ever seen putting it out.
	var a := at(Vector2i(4, 8)) + Vector3(0, 1.8, 0)
	var b := at(Vector2i(8, 8)) + Vector3(0, 2.0, 0)
	for p: Vector3 in [a, b]:
		m.stick(Vector3(p.x, 0, p.z), p, 0.05, Color("8a6a52"))
	_keep_off([[4, 8], [5, 8], [6, 8], [7, 8], [8, 8], [0, 4], [3, 3], [12, 4], [13, 0]])  # The posts, the washing, and under three roofs.
	var line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 0.8 * t * (1.0 - t), 0)
	m.tube([line.call(0.0), line.call(0.33), line.call(0.66), line.call(1.0)], [0.012, 0.012, 0.012, 0.012], Color("f0e8da"), 4, 9)
	var cloths := [[0.08, 0.15, 0.8, Color("f7f1e4")], [0.27, 0.10, 0.5, Color("d9694a")], [0.42, 0.18, 0.9, Color("f7f1e4")], [0.65, 0.10, 0.5, Color("6fa0a8")], [0.82, 0.05, 0.25, Color("e9b44c")]]
	for c: Array in cloths:
		_tall.surf(4, 6, func(u: float, v: float) -> Vector3: return line.call(c[0] + u * c[1]) + Vector3(0, -v * c[2], 0.04 * sin(u * 9.0) * v), c[3], false, false,
				func(_u: float, v: float) -> float: return v * v * 0.10)
	_stands(_tall, Vector3(10000, 0, 0))  # The washing never moves aside.
	Scenery.boat(m, at(Vector2i(13, 12)) + Vector3(0.2, 0.12, 0), 0.7, Color("3d7f8c"))
	_keep_off([[13, 12], [12, 12], [14, 12], [13, 11], [12, 11], [14, 11]])
	Scenery.boat(m, Vector3(-3.4, 0.2, 6.4), 0.2, Color("c9533c"))
	Scenery.boat(m, Vector3(4.2, 0.2, 6.9), -0.5, Color("e8c069"))
	for p: Array in [[4, 11, 0.8], [15, 11, 1.2], [1, 11, 1.0]]:
		_block(m, p[0], p[1], Scenery.rock, p[2])
	_scatter(m, 46, 2, func(p: Vector3) -> void: m.tuft(p, 7, 0.45, Color("6f9a50"), Color("c6db86"), 0.04))
	_scatter(m, 18, 3, func(p: Vector3) -> void: m.daisy(p + Vector3(0, 0.3, 0), 0.12, Color("f4f0e2"), Color("f6d36b"), 7))
	for y in [13, 15]:
		m.stick(Vector3(0.95, 0.4, y - 7.5), Vector3(0.95, 1.1, y - 7.5), 0.07, Color("7a5f48"))
	m.glow = 1.0
	m.ball(Vector3(0.95, 1.22, 7.5), 0.12, Color("ffe2a0"), 8, 6)
	m.glow = 0.0


# --- Things that change ---------------------------------------------------------------------------------------


func show_pickups(spots: Array) -> void:
	for node in pickup_nodes:
		node.queue_free()
	pickup_nodes.clear()
	for i in spots.size():
		var node := Node3D.new()
		add_child(node)
		var t: Array = SPOTS[place].pickups[i % SPOTS[place].pickups.size()]
		node.position = at(Vector2i(t[0], t[1]))
		node.rotation.y = i * 1.7
		_look.put(Scenery.pickup(spots[i].kind.get_slice(":", 0)), node)
		node.visible = not spots[i].taken
		node.add_child(_star())
		pickup_nodes.append(node)


## Things left lying catch the light one after another, so the last few are easy to spot. `idle` is how long it is
## since anything was picked up. Seen through whatever is in front of them, because those are the ones people miss.
func glimmer(time: float, idle: float) -> void:
	for i in pickup_nodes.size():
		var node := pickup_nodes[i]
		var star: MeshInstance3D = node.get_node_or_null("star")
		if star == null:
			continue
		var t := fposmod(time - i * 0.8, 3.6) / 0.85
		star.visible = idle > GLIMMER_AFTER and t < 1.0
		if star.visible:
			star.scale = Vector3.ONE * maxf(0.01, sin(t * PI))


## A four-pointed star that always faces the player.
static func _star() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "star"
	if _star_mesh == null:
		var points := PackedVector3Array()
		for k in 8:
			var a := k * TAU / 8.0
			var b := (k + 1) * TAU / 8.0
			points.append_array([Vector3.ZERO, Vector3(sin(b), cos(b), 0) * (0.52 if k % 2 else 0.08), Vector3(sin(a), cos(a), 0) * (0.08 if k % 2 else 0.52)])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		_star_mesh = ArrayMesh.new()
		_star_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = Color("fff6d2")
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		light.billboard_keep_scale = true
		light.no_depth_test = true
		light.disable_fog = true
		light.render_priority = 5
		_star_mesh.surface_set_material(0, light)
	m.mesh = _star_mesh
	m.position = Vector3(0, 0.42, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m


func pickup_tile(i: int) -> Vector2i:
	var t: Array = SPOTS[place].pickups[i % SPOTS[place].pickups.size()]
	return Vector2i(t[0], t[1])


## The people, animals and marks that depend on what the player has done.
func show_life(sim: Sim) -> void:
	for node: Node3D in people.values() + animals.values():
		node.queue_free()
	people.clear()
	animals.clear()
	if place == "long_sand":
		var line := Node3D.new()
		for i in 5:
			var c := CreatureModels.crablet(_look)
			c.position = Vector3(i * 0.42 - 0.8, 0, 0.1 * sin(i * 2.0))
			line.add_child(c)
		_add_animal("crablets", line)
		if _ring:
			_ring.queue_free()
		_ring = Node3D.new()
		add_child(_ring)
		_ring.position = at(spot("secret"))
		var m := MeshKit.new(6)
		for i in 11:
			var a := i * TAU / 11.0
			m.ball(Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62), Vector3(0.10, 0.08, 0.08), Color("fbf3e6") if i % 2 else Color("f0a890"), 7, 5)
		if "s_teapot" in sim.state.secrets:
			m.ball(Vector3(0, 0.0, 0), Vector3(0.34, 0.03, 0.30), Color("caa873"), 10, 4)
		_look.put(m, _ring)
	if place == "river_mouth":
		_add_animal("tree_frog", CreatureModels.frog(_look))
		animals.tree_frog.scale = Vector3.ONE * 1.5
		var moths := Node3D.new()
		for i in 3:
			moths.add_child(CreatureModels.moth(_look))
		_add_animal("hawk_moths", moths)
		var lit: String = sim.state.choices.get("c_lamp", "")
		if not bartle_is_visiting(sim):
			var bartle := PersonModel.new()
			add_child(bartle)
			bartle.build_bartle(_look)
			bartle.position = at(spot("bartle"))
			bartle.rotation.y = 0.5
			people.bartle = bartle
		if _lamp_glow:
			_lamp_glow.queue_free()
		var glass := MeshKit.new(2)
		glass.glow = 1.0 if lit == "lit" else 0.0
		glass.ball(Vector3.ZERO, Vector3(0.14, 0.22, 0.14), Color("fff0c0") if lit == "lit" else Color("7d8a88"), 9, 7)
		_lamp_glow = _look.put(glass, self, lamp_position())


func _add_animal(id: String, node: Node3D) -> void:
	add_child(node)
	node.position = at(spot(id))
	animals[id] = node


## If the lamp was left dark, Bartle comes to sit on the shell some days instead.
static func bartle_is_visiting(sim: Sim) -> bool:
	return sim.state.choices.get("c_lamp", "") == "dark" and int(sim.state.visit.number) % 3 == 2


func lamp_position() -> Vector3:
	return at(spot("lamp")) + Vector3(0.75, 2.36, 0)


func animate(time: float, dt: float, watcher: Vector3) -> void:
	for id: String in animals:
		var node: Node3D = animals[id]
		match id:
			"crablets":
				for i in node.get_child_count():
					var wave := maxf(0.0, sin(time * 1.6 - i * 0.5))
					var c := node.get_child(i)
					var spot := out_of_the_way(node.position + Vector3(i * 0.42 - 0.8, 0, 0.1 * sin(i * 2.0)), watcher) - node.position
					c.position = c.position.lerp(spot, 1.0 - exp(-dt * 9.0))
					c.position.y = 0.05 * wave
					c.get_node("claw_l").rotation.x = -1.1 * wave
					c.get_node("claw_r").rotation.x = -1.1 * wave
			"tree_frog":
				var near := watcher.distance_to(node.position) < 2.6
				node.get_node("throat").scale = Vector3.ONE * (0.6 if near else 1.0 + 0.9 * maxf(0.0, sin(time * 3.0)))
				if near:
					var d := watcher - node.position
					node.rotation.y = lerp_angle(node.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 3.0))
			"hawk_moths":
				for i in node.get_child_count():
					fly_moth(node.get_child(i), time, i, 0.8, Vector3(0, 1.2, 0))
	for person: PersonModel in people.values():
		person.step(dt, false)
		var d := watcher - person.position
		if d.length() < 3.5:
			person.rotation.y = lerp_angle(person.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 4.0))


static func fly_moth(moth: Node3D, time: float, i: int, radius: float, about: Vector3) -> void:
	var a := time * (1.3 + 0.2 * i) + i * 2.1
	moth.position = about + Vector3(cos(a) * radius, 0.22 * sin(time * 2.3 + i), sin(a) * radius * 0.8)
	moth.rotation.y = -a
	var flap := sin(time * 22.0 + i) * 0.9
	moth.get_node("wing_l").rotation.z = -flap
	moth.get_node("wing_r").rotation.z = flap
