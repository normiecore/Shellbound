class_name Shore
extends Node3D
## One landing: a 16 by 16 tile diorama. In its own space +z is out to sea, where the crab waits.
## A layout is drawn in rows from inland to the sea. Digits, then letters, are ground height in steps of 0.35 m. Also:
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
	"grass_shoulder": [
		"9987766555555556",
		"988766555bbbbb56",
		"887665555bbbbb56",
		"877655555bbbbb56",
		"776655455bbbbb55",
		"776554445bbbbb55",
		"7655444455595555",
		"6554433445575555",
		"5544333344555555",
		"4443322334455554",
		"3332222233444443",
		"1222112223333332",
		"111111112222322~",
		"~1111111111221~~",
		"~~1111111~11~~~~",
		"~~~~1111~~~~~~~~",
	],
	"sounding_caves": [
		"9999999999999999",
		"9992222222222999",
		"992222~~~~222299",
		"992222~~~~~22299",
		"99222~~~~~222299",
		"992222~~~2222299",
		"9922222222222299",
		"9932222922222399",
		"7732222222222377",
		"65322212~2222356",
		"4322211~~~222234",
		"1222111~~1222223",
		"1111111~11111122",
		"~11111~~~111111~",
		"~~1111~~~~1111~~",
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
	# Reached on foot from River Mouth, whose first row carries straight on from the last one here.
	"green_pool": [
		"9999998888999999",
		"9999888888889999",
		"9988~~~~~~~88999",
		"987~~~~~~~~~7899",
		"876~~~~~~~~~~678",
		"76~~~~~~~~~~~567",
		"65~~~~~~~~~~~456",
		"54~~~~~~~~~~~345",
		"443~~~~~~~~~~345",
		"4432~~~~~~~~2334",
		"44322~~~~~~22334",
		"443222~~~~222344",
		"5433222===222344",
		"5443332~~~233445",
		"5544333~~~334455",
		"5544433~~~334455",
	],
}
## Places further in, walked to from a landing. They share its grid: their tiles are the rows above its first one.
const INLAND := {"river_mouth": "green_pool"}
const OUTER := {"green_pool": "river_mouth"}
const ORIGIN := {"green_pool": Vector2i(0, -SIZE)}
const POOL_AT := 0.30  ## Height of the pool's water.
const FALL := Vector3(0, 5.4, -22.4)  ## Where the water comes over.
const BOUGH := Vector3(2.6, 4.45, -15.6)  ## The branch over the pool, where the flying fox hangs.
## Where you step ashore, where things lie, and who is where. Tiles are [across, towards the sea].
const SPOTS := {
	"long_sand": {
		"entry": [10, 13], "pickups": [[4, 11], [8, 9], [12, 12], [6, 6], [13, 8], [3, 8], [10, 5], [9, 14], [7, 12], [2, 11], [11, 7]],
		"crablets": [11, 10], "secret": [4, 5], "nell": [5, 9],
	},
	"river_mouth": {
		"entry": [2, 13], "pickups": [[3, 11], [5, 9], [11, 9], [12, 6], [4, 5], [2, 8], [13, 9], [5, 7], [12, 8]],
		"tree_frog": [11, 11], "hawk_moths": [12, 7], "bartle": [4, 12], "lamp": [5, 11], "path": [5, 1],
	},
	"green_pool": {
		"entry": [5, 15], "pickups": [[3, 10], [12, 12], [1, 8], [13, 11], [10, 13]], "secret": [2, 8],
		"water_dragon": [11, 9], "flying_fox": [10, 8], "pool_frogs": [5, 10],
	},
	"grass_shoulder": {
		"entry": [6, 13], "pickups": [[3, 12], [8, 11], [4, 9], [12, 10], [6, 7], [2, 9], [10, 12], [9, 8], [13, 8]],
		"secret": [11, 8], "honeyeater": [3, 6], "bench": [11, 2],
	},
	"sounding_caves": {
		"entry": [11, 13], "pickups": [[4, 12], [12, 10], [8, 7], [11, 7], [3, 4], [12, 4], [3, 10], [13, 12], [10, 9]],
		"ines": [12, 9], "stone_1": [9, 6], "stone_2": [11, 5], "stone_3": [11, 2], "marks": [13, 3], "boulder": [4, 8], "penguin": [2, 11],
	},
	"washing_cove": {
		"entry": [7, 14], "pickups": [[3, 11], [11, 11], [6, 9], [9, 7], [12, 10], [2, 10], [6, 10]],
		"nell": [10, 9], "nest": [13, 12], "gull": [8, 13], "socks": [6, 8],
	},
}
const GROUND := {
	"long_sand": [Color("f3deae"), Color("ecd79c"), Color("b9c274")],
	"river_mouth": [Color("cdb98a"), Color("8fae62"), Color("5f9a55")],
	"grass_shoulder": [Color("dcb487"), Color("b5a968"), Color("a3a564")],
	"sounding_caves": [Color("cf9a6c"), Color("b98058"), Color("a86c4a")],
	"washing_cove": [Color("ead7ac"), Color("93b866"), Color("7aa85a")],
	"green_pool": [Color("a09a68"), Color("6d9a55"), Color("55874f")],
}
const SIDE := {"long_sand": Color("d9b27c"), "river_mouth": Color("8f6f54"), "washing_cove": Color("a98a68"), "green_pool": Color("6a5a48"),
	"grass_shoulder": Color("c07c52"), "sounding_caves": Color("a8623f")}

const SECRETS := {"long_sand": "s_teapot", "green_pool": "s_steps", "grass_shoulder": "s_old_shell"}  ## What a touch at the spot called "secret" finds.
## A lamp hook on a dead tree standing in the water, level with the garden of a crab at rest there.
const HOOK := Vector3(5.2, 11.75, 20.6)

const GLIMMER_AFTER := 9.0  ## Seconds since the last thing was picked up.

static var bare := false  ## Without grass and shells, for tests/fit.gd: those may brush against people.
static var _star_mesh: ArrayMesh
var place := ""
var people := {}
var animals := {}
var _lying: Node3D  ## Holds them, so that they are drawn as one.
var pickup_nodes: Array[Node3D] = []
var berg: Iceberg  ## Run aground at the left end, while it is here.
var _look: Look
var _blocked := {}
var _lamp_glow: MeshInstance3D
var _tall: MeshKit  ## Trees and houses, which sink out of the way when they are in front of the player.
var _trees: MeshInstance3D
var _more_trees: MeshInstance3D  ## Those from world/dress.
var _small: MeshInstance3D  ## Shells, grass and flowers. Not drawn from the crab's back, where they are less than a pixel.
var _ring: Node3D
var _contact := Contact.new()
var inland: Shore  ## The place further in, if there is one.
var _origin := Vector2i.ZERO
var _fern: Node3D
var _hung: Node3D  ## The lamp on the hook, once somebody has hung one there again.
var _pool: ShaderMaterial
var _rain: MultiMeshInstance3D
var _flies: MultiMeshInstance3D
var _rain_left := 0.0
var _push := 0.0
var kinds := {}  ## What stands on a tile, for whoever touches it: a key of steps.look_at in words.json.
var extras := {}  ## Named parts that Headland and Cove put here and change: nodes, and small numbers.


static func tile_height(at_place: String, tile: Vector2i) -> float:
	if tile.y < 0 and INLAND.has(at_place):
		return tile_height(INLAND[at_place], tile)
	if tile.y >= 0 and OUTER.has(at_place):
		return tile_height(OUTER[at_place], tile)
	tile -= ORIGIN.get(at_place, Vector2i.ZERO)
	if tile.x < 0 or tile.y < 0 or tile.x >= SIZE or tile.y >= SIZE:
		return -4.0
	var c: String = LAYOUTS[at_place][tile.y][tile.x]
	if c == "~":
		return -1.0
	return 0.5 if c == "=" else 0.1 + 0.35 * (level_of(c) - 1) + (0.15 if tile.y < 12 or OUTER.has(at_place) else 0.0)


static func level_of(c: String) -> int:
	return c.hex_to_int() if c.is_valid_hex_number() else 0


## From the crab's back it is part of the distance, and is drawn once and without shadows. What lies further in changes
## along with it. It must never change while somebody walks about, or the light on the ground jumps between two steps.
func set_far(far: bool) -> void:
	for part in parts():
		if part._small:
			part._small.visible = not far
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		node.layers = 2 if far else 1
		if not node is Contact and not node.has_meta("no_shadow"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func can_walk(tile: Vector2i) -> bool:
	if berg and Iceberg.has(tile):
		return Iceberg.can_walk(tile)
	if tile.y < 0 and inland:
		return inland.can_walk(tile)
	for who: String in people:
		if tile == spot(who):
			return false
	if animals.has("tree_frog") and tile == spot("tree_frog") or animals.has("penguin") and tile == spot("penguin"):
		return false
	return tile_height(place, tile) > 0.0 and not _blocked.has(tile)


func _keep_off(tiles: Array) -> void:
	for t: Array in tiles:
		_blocked[Vector2i(t[0], t[1]) + _origin] = true


## Where a small animal goes when somebody's feet are about to land on it.
static func out_of_the_way(spot: Vector3, watcher: Vector3) -> Vector3:
	var gap := Vector2(spot.x - watcher.x, spot.z - watcher.z)
	if absf(spot.y - watcher.y) > 0.5 or gap.length() >= 0.62:
		return spot
	var way := gap.normalized() * 0.62 if gap.length() > 0.01 else Vector2(0.62, 0)
	return Vector3(watcher.x + way.x, spot.y, watcher.z + way.y)


func spot(what: String) -> Vector2i:
	var t: Array = SPOTS[place][what]
	return Vector2i(t[0], t[1]) + _origin


## The tile the player steps ashore on belongs to the landing, so that is this place, then what lies further in.
func parts() -> Array[Shore]:
	return [self, inland] if inland else [self]


## Middle of a tile, on the ground, in this landing's space.
func at(tile: Vector2i) -> Vector3:
	if berg and Iceberg.has(tile):
		return Iceberg.at(tile)
	return Vector3(tile.x - 7.5, tile_height(place, tile), tile.y - 7.5)


func build(look: Look, id: String) -> void:
	_look = look
	place = id
	_origin = ORIGIN.get(id, Vector2i.ZERO)
	if not OUTER.has(id):  # Further in, it is a child of its landing.
		transform = Island.landing(id)
	var m := MeshKit.new(hash(id) % 1000)
	m.glow = -1.75  # Matt ground.
	_ground(m)
	m.glow = 0.0
	_tall = MeshKit.new(hash(id) % 1000 + 1)
	call("_dress_" + id, m)
	_dress_more(id)
	_contact.finish()
	add_child(_contact)
	_look.put(m, self)
	_trees = _look.put(_tall, self)
	_trees.material_override = _look.tall
	if INLAND.has(id):
		inland = Shore.new()
		add_child(inland)
		inland.build(look, INLAND[id])


## Each place's own plants, stones and small things are put down in world/dress/PLACE.gd: static func dress(shore, nature).
func _dress_more(id: String) -> void:
	var path := "res://world/dress/%s.gd" % id
	if not ResourceLoader.exists(path):
		return
	var nature := Nature.new(self, hash(id) % 1000 + 7)
	load(path).dress(self, nature)
	var nodes := nature.finish(_look)
	for node: MeshInstance3D in nodes:
		if node:
			add_child(node)
	_more_trees = nodes[Nature.SINKS]
	_small = nodes[Nature.SMALL]


## Whether a point is over the tiles, and not on the land around them.
func inside(x: float, z: float) -> bool:
	return tile_height(place, tile_under(x, z)) > -4.0


static func tile_under(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x + 8.0), floori(z + 8.0))


## Height of whatever ground is at a point in this landing's space: a tile, or the land around. Below 0 is water.
func floor_at(x: float, z: float) -> float:
	if inside(x, z):
		return tile_height(place, tile_under(x, z))
	var w := Island.landing(place) * Vector3(x, 0, z)
	return Island.ground(w.x, w.z)


func is_blocked(at_: Vector3) -> bool:
	return _blocked.has(tile_under(at_.x, at_.z))


## Nobody walks on this tile any more.
func block(tile: Vector2i) -> void:
	_blocked[tile] = true


## A soft dark patch where something meets the ground.
func shade(where: Transform3D, half: Vector2, dark: float) -> void:
	_contact.add(where, half, dark)


func _ground(m: MeshKit) -> void:
	for y in SIZE:
		for x in SIZE:
			var tile := Vector2i(x, y) + _origin
			var c: String = LAYOUTS[place][y][x]
			if c == "=" and place == "green_pool":  # Stepping stones over the outflow.
				var stone := Vector3(x - 7.5, 0.30, tile.y - 7.5)
				m.ball(stone, Vector3(0.44, 0.21, 0.40), m.vary(Color("8b9384"), 0.03), 12, 7, 0.05)
				continue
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
			var level := clampi(level_of(c) - 1, 0, 9)
			var colors: Array = GROUND[place]
			var top := m.vary(colors[0].lerp(colors[1], clampf(level * 0.6, 0, 1)).lerp(colors[2], clampf(level * 0.5 - 0.8, 0, 1)).darkened(0.035 * ((x + y) & 1)), 0.015)
			if y >= 12 and place != "green_pool":
				top = top.lerp(Color("cdb287"), 0.35)
			top = Headland.ground(place, Vector2i(x, y), top)
			var a := Vector3(x - 8.0, h, tile.y - 8.0)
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
	_blocked[Vector2i(x, y) + _origin] = true
	kinds[Vector2i(x, y) + _origin] = String(draw.get_method()) if draw.is_standard() else "rock"
	var here := at(Vector2i(x, y) + _origin)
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
		if level_of(LAYOUTS[place][t.y][t.x]) >= low and not _blocked.has(t + _origin):
			draw.call(at(t + _origin) + Vector3(m.rng.randf_range(-0.4, 0.4), 0, m.rng.randf_range(-0.4, 0.4)))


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
	for p: Array in [[5, 4], [5, 3], [4, 2], [5, 1], [5, 0]]:  # Flat stones, leading up beside the river.
		_flag(m, at(Vector2i(p[0], p[1])))
	_hook_tree(m)


func _flag(m: MeshKit, p: Vector3) -> void:
	m.ball(p + Vector3(m.rng.randf_range(-0.12, 0.12), -0.032, m.rng.randf_range(-0.12, 0.12)), Vector3(0.36, 0.05, 0.30), m.vary(Color("b4b3a2"), 0.03), 10, 4, 0.05)


## Dead, bare and very tall, in the water beside where the crab rests. One long limb reaches out towards its back.
func _hook_tree(m: MeshKit) -> void:
	var c := Color("a89a88")
	var foot := Vector3(6.2, -1.6, 12.6)
	m.tube([foot, foot + Vector3(0.3, 5.0, 0.2), foot + Vector3(-0.1, 10.0, 0.6), foot + Vector3(0.4, 14.6, 0.2), foot + Vector3(0.1, 17.6, 0.7)], [0.62, 0.42, 0.34, 0.22, 0.07], c, 9, 20)
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		m.tube([foot + Vector3(0, 2.4, 0), foot + Vector3(cos(a) * 1.0, 1.0, sin(a) * 1.0), foot + Vector3(cos(a) * 1.7, -0.6, sin(a) * 1.7)], [0.26, 0.2, 0.12], c.darkened(0.12), 6, 5)
	var end := HOOK + Vector3(0, 0.42, 0)
	m.tube([foot + Vector3(0, 11.0, 0.5), foot + Vector3(-0.5, 13.2, 3.2), end + Vector3(0.1, 0.5, -1.8), end], [0.24, 0.17, 0.11, 0.06], c, 7, 14)
	for t: Array in [[8.4, Vector3(2.6, 1.9, -1.2)], [12.6, Vector3(2.0, 1.8, 0.8)], [14.4, Vector3(-1.4, 1.5, -1.1)], [10.0, Vector3(-1.8, 1.0, -1.6)]]:
		var from: Vector3 = foot + Vector3(0.1, t[0], 0.4)
		m.tube([from, from + t[1] * Vector3(0.6, 0.35, 0.6), from + t[1]], [0.14, 0.09, 0.03], c, 6, 6)
	var iron := Color("4b3f3a")
	m.tube([end + Vector3(0, 0.02, 0), end + Vector3(0, -0.20, 0), end + Vector3(0, -0.34, 0.10), end + Vector3(0, -0.28, 0.22), end + Vector3(0, -0.16, 0.22)], [0.035, 0.035, 0.035, 0.035, 0.02], iron, 6, 14)
	m.ball(end, Vector3(0.10, 0.06, 0.10), iron, 8, 5)


# --- The Green Pool --------------------------------------------------------------------------------------------


func _dress_green_pool(m: MeshKit) -> void:
	var o := Vector3(0, 0, _origin.y)
	# Rock at the back, in steps, with the water coming over the middle.
	for r: Array in [[-2.6, 2.4, -6.6, 2.0, 2.9, 1.5], [2.5, 2.3, -6.7, 1.9, 2.8, 1.5], [0.0, 2.6, -7.6, 1.8, 2.75, 1.3], [-5.0, 2.2, -6.9, 2.0, 3.3, 1.9], [5.2, 2.0, -7.0, 2.2, 3.5, 1.9],
			[-7.2, 2.4, -7.8, 1.9, 2.8, 2.0], [7.6, 2.4, -7.9, 2.0, 2.9, 2.0], [-3.6, 4.0, -9.4, 2.8, 2.6, 2.2], [3.4, 4.2, -9.6, 2.8, 2.7, 2.2], [0.1, 3.6, -9.6, 2.4, 1.9, 2.0]]:
		var p := Vector3(r[0], r[1], r[2]) + o
		var top: float = r[1] + r[4]
		_tall.ball(p, Vector3(r[3], r[4], r[5]), func(_u: float, _v: float, q: Vector3) -> Color:
			var rock := Color("6d7268").lerp(Color("4e564f"), 0.5 + 0.5 * sin(q.y * 4.2 + sin(q.x * 2.0)))
			return rock.lerp(Color("5f8f45"), smoothstep(top - 1.1, top - 0.3, q.y + 0.25 * sin(q.x * 5.0 + q.z * 3.0))), 16, 11, 0.09)
		_stands(_tall, p)
	for p: Array in [[4, 2, 0.7], [10, 2, 0.8], [3, 4, 0.8], [12, 3, 0.7]]:
		Scenery.rock(m, Vector3(p[0] - 7.5, 0.3, p[1] - 7.5) + o, p[2], Color("7d857a"))
	_water()
	# Big wet leaves close in on every side.
	for p: Array in [[0, 13, 1.5], [0, 10, 1.4], [15, 13, 1.5], [15, 10, 1.45], [0, 4, 1.3], [15, 5, 1.35]]:
		_block(_tall, p[0], p[1], Scenery.broadleaf, p[2])
	for p: Array in [[3, 14, 1.0], [12, 14, 1.05], [1, 6, 1.1], [14, 7, 0.95]]:
		_block(_tall, p[0], p[1], Scenery.tree_fern, p[2])
	for p: Array in [[-10.0, -4.0, 1.9], [-11.0, 3.0, 1.7], [10.6, -3.0, 1.9], [10.8, 4.0, 1.7], [-6.4, -11.0, 1.8], [6.6, -11.4, 1.9], [0.8, -13.0, 2.0], [-11.0, -9.4, 1.9], [11.4, -9.6, 1.8]]:
		var here := Vector3(p[0], 0.0, p[1]) + o
		Scenery.broadleaf(_tall, here, p[2])
		_stands(_tall, here)
	_keep_off([[2, 14], [13, 14], [1, 14], [1, 13], [14, 14], [1, 10], [14, 13], [0, 5], [0, 7], [0, 6], [13, 7], [15, 7], [14, 6], [2, 6], [1, 5], [14, 9], [15, 6]])
	for x in SIZE:
		_keep_off([[x, 0], [x, 1], [x, 2], [x, 3]])  # Among the rocks.
	# The old fig, and the bough the flying fox has chosen.
	var fig := Vector3(6.0, 0.9, -14.6)
	_blocked[Vector2i(13, 9) + _origin] = true
	var bark := Color("6f5f4e")
	m.tube([fig, fig + Vector3(-0.1, 2.0, 0), fig + Vector3(-0.8, 3.9, -0.3), BOUGH + Vector3(0.6, 0.10, 0.2), BOUGH + Vector3(-1.2, 0.05, -0.2), BOUGH + Vector3(-2.6, 0.5, -0.3)], [0.46, 0.30, 0.22, 0.14, 0.10, 0.03], bark, 9, 24)
	for i in 6:
		var a := i * TAU / 6.0
		m.tube([fig + Vector3(0, 1.0, 0), fig + Vector3(cos(a) * 0.36, 0.35, sin(a) * 0.36), fig + Vector3(cos(a) * 0.62, -0.35, sin(a) * 0.62)], [0.16, 0.13, 0.08], bark.darkened(0.1), 6, 5)
	for i in 5:  # Roots let down from the bough.
		var x := 0.9 + i * 0.62 - 1.2 * float(i > 2)
		m.tube([BOUGH + Vector3(x, 0.0, 0.1), BOUGH + Vector3(x + 0.05, -1.4 - 0.3 * sin(i * 2.0), 0.15), BOUGH + Vector3(x, -2.3 - 0.5 * sin(i * 2.0), 0.1)], [0.03, 0.025, 0.01], bark.lightened(0.1), 5, 5, func(_u: float, v: float) -> float: return 0.05 * v * v)
	for i in 9:
		var a := i * 2.4
		m.ball(fig + Vector3(-0.9 + cos(a) * (0.6 + 0.2 * i), 5.0 + 0.4 * sin(i * 1.9), -0.3 + sin(a) * (0.5 + 0.13 * i)), Vector3(1.05, 0.55, 0.95), m.vary(Color("2f6b45"), 0.04), 9, 6, 0.1)
	# What grows here, as it will grow at home.
	for p: Array in [["banana", 2.4, 13.6, 1.5], ["banana", 12.4, 9.9, 1.35], ["ginger", 1.2, 11.8, 1.25], ["ginger", 14.0, 11.6, 1.3], ["nest_fern", 2.6, 5.4, 1.3], ["nest_fern", 13.2, 12.6, 1.1], ["nest_fern", 9.6, 15.2, 0.9]]:
		if bare and p[0] != "banana":
			continue
		var t := Vector2i(int(p[1]), int(p[2])) + _origin
		_blocked[t] = true
		m.xf = Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU).scaled(Vector3.ONE * p[3]), at(t))
		PlantModels.grown(m, p[0])
		m.xf = Transform3D()
	for f: Array in [[-3.2, 4.4, -6.2, 0.9], [2.9, 4.3, -6.1, 0.8], [-5.6, 4.6, -5.6, 1.0], [5.6, 4.5, -5.6, 1.1], [6.0, 2.9, 1.4, 0.7]]:
		Scenery.fern(m, Vector3(f[0], f[1], f[2]) + o, f[3])
	for p: Array in [[5, 15], [5, 14], [4, 13], [4, 12], [3, 11], [2, 10], [2, 9], [6, 12]]:
		_flag(m, at(Vector2i(p[0], p[1]) + _origin))
	_scatter(m, 38, 2, func(p: Vector3) -> void: Scenery.fern(m, p, m.rng.randf_range(0.5, 0.95)))
	_scatter(m, 22, 2, func(p: Vector3) -> void: m.tuft(p, 6, 0.45, Color("4f7f4a"), Color("a9cc72"), 0.045))
	# A stone in the sun, for whoever has been waiting for it, and pads for the frogs.
	var sunny := _over("water_dragon")
	m.ball(sunny + Vector3(0, -0.12, 0), Vector3(0.95, 0.36, 0.66), Color("a7a895"), 14, 9, 0.05)
	for p: Array in [[-2.5, 2.5, 0.40], [-1.5, 1.6, 0.30], [-2.9, 1.2, 0.26], [1.4, 2.6, 0.34], [2.3, 1.7, 0.28], [-3.4, -1.0, 0.36], [-0.4, 2.7, 0.24], [0.4, -0.6, 0.30], [3.6, -1.4, 0.34]]:
		var at_ := Vector3(p[0], POOL_AT + 0.02, p[1]) + o
		m.ball(at_, Vector3(p[2], 0.022, p[2]), m.vary(Color("5d9a4c"), 0.05), 12, 4)
		if p[2] > 0.33:
			m.daisy(at_ + Vector3(0.05, 0.09, 0), 0.16, Color("f7dbe6"), Color("f6d36b"), 9)
	_keep_off([[15, 4]])  # Under leaves. Last, so that nothing drawn above comes out differently.
	_air()


## The middle of a tile, on the water.
func _over(what: String) -> Vector3:
	var t := spot(what)
	return Vector3(t.x - 7.5, POOL_AT, t.y - 7.5)


## The pool, the fall behind it and the little weir in front are one sheet with its own paint. Red is how near the
## bank a point is, green how fast it falls, blue how close to the foot of the fall.
func _water() -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var foot := Vector2(FALL.x, FALL.z + 1.5)
	var wet := func(p: Vector2) -> bool:
		return tile_height(place, Vector2i(floori(p.x + 8.0), floori(p.y + 8.0))) < 0.55
	var grid := {}
	for j in range(2, SIZE * 2 + 1):
		for i in range(2, SIZE * 2 - 1):
			var p := Vector2(i * 0.5 - 8.0, j * 0.5 - 8.0 + _origin.y)
			var near := 0.0
			for a in 8:
				for reach: float in [0.3, 0.8, 1.4]:
					if not wet.call(p + Vector2.from_angle(a * TAU / 8.0) * reach):
						near = maxf(near, 1.0 - reach / 1.9)
			grid[Vector2i(i, j)] = points.size()
			points.append(Vector3(p.x, POOL_AT, p.y))
			colors.append(Color(near, 0.0, smoothstep(3.4, 0.4, p.distance_to(foot))))
	for at_: Vector2i in grid:
		if grid.has(at_ + Vector2i.ONE) and wet.call(Vector2(at_.x * 0.5 - 7.75, at_.y * 0.5 - 7.75 + _origin.y)):
			var a: int = grid[at_]
			var b: int = grid[at_ + Vector2i(1, 0)]
			var c: int = grid[at_ + Vector2i(0, 1)]
			var d: int = grid[at_ + Vector2i.ONE]
			indices.append_array([a, b, c, b, d, c])
	for sheet: Array in [[FALL, 1.05, foot.y + 0.25, POOL_AT, 12], [Vector3(0.5, POOL_AT, -8.0), 1.5, -7.72, -0.05, 3]]:
		var from := points.size()
		for j in sheet[4] + 1:
			var v: float = float(j) / sheet[4]
			for i in 7:
				var u := i / 6.0 * 2.0 - 1.0
				var over := pow(v, 0.55)
				points.append(Vector3(sheet[0].x + u * sheet[1] * (1.0 + 0.25 * v), lerpf(sheet[0].y, sheet[3], v * v * 0.8 + v * 0.2), lerpf(sheet[0].z, sheet[2], over) - 0.10 * u * u))
				colors.append(Color(absf(u), 1.0, v))
		for j in sheet[4]:
			for i in 6:
				var a: int = from + j * 7 + i
				indices.append_array([a, a + 1, a + 7, a + 1, a + 8, a + 7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_pool = ShaderMaterial.new()
	_pool.shader = load("res://look/shaders/pool.gdshader")
	_pool.set_shader_parameter("brush", _look.brush)
	var node := MeshInstance3D.new()
	node.name = "ground_water"
	node.mesh = mesh
	node.material_override = _pool
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Drops that go up, and fireflies after dark: one draw each, and nothing at all when there are none.
func _air() -> void:
	_rain = _swarm(150, 0.0, 6.2)
	_flies = _swarm(26, 1.0, 1.6)
	_rain.visible = false


func _swarm(count: int, glow: float, high: float) -> MultiMeshInstance3D:
	var drop := SphereMesh.new()
	drop.radius = 0.034
	drop.height = 0.068
	drop.radial_segments = 6
	drop.rings = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = drop
	many.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + count
	for i in count:
		var p := Vector3(0, POOL_AT, 0)
		for go in 30:
			p.x = rng.randf_range(-5.6, 5.0) if glow < 0.5 else rng.randf_range(-7.0, 7.0)
			p.z = rng.randf_range(-21.0, -12.6) if glow < 0.5 else rng.randf_range(-20.0, -9.0)
			if glow > 0.5 or tile_height(place, Vector2i(floori(p.x + 8.0), floori(p.z + 8.0))) < 0.0:
				break
		many.set_instance_transform(i, Transform3D(Basis(), p))
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/air.gdshader")
	paint.set_shader_parameter("glow", glow)
	paint.set_shader_parameter("high", high)
	var node := MultiMeshInstance3D.new()
	node.name = "ground_air"
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-8, 0, -24), Vector3(16, 8, 16))
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Rain, going up. It starts slowly, lasts most of a minute and thins out again.
func start_rain(seconds := 46.0) -> void:
	_rain_left = seconds
	_rain.set_meta("whole", seconds)


func is_raining() -> bool:
	return _rain_left > 0.0


## Its trees are left out while the player is down on the beach and looking out to sea, when none are in the picture.
## Their shade stays.
func show_trees(on: bool) -> void:
	for node: MeshInstance3D in [_trees, _more_trees]:
		if node and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:  # Not while they are far.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Fireflies give the bank a little light.
func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for p: Vector3 in [Vector3(-3.6, 1.3, -11.5), Vector3(4.2, 1.4, -12.0), Vector3(-4.8, 1.8, -16.5)]:
		var w := global_transform * p
		out.append(Vector4(w.x, w.y, w.z, 0.42))
	return out


func _dress_grass_shoulder(m: MeshKit) -> void:
	Headland.grass_shoulder(self, m)


func _dress_sounding_caves(m: MeshKit) -> void:
	Headland.sounding_caves(self, m)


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
	if _lying:
		_lying.queue_free()
	_lying = Node3D.new()
	add_child(_lying)
	for i in spots.size():
		var node := Node3D.new()
		_lying.add_child(node)
		node.position = at(pickup_tile(i))
		node.rotation.y = i * 1.7
		_look.put(Scenery.pickup(spots[i].kind.get_slice(":", 0)), node)
		node.visible = not spots[i].taken
		node.add_child(_star())
		pickup_nodes.append(node)
	Gather.under(_lying, _look)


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
	return Vector2i(t[0], t[1]) + _origin


## The people, animals and marks that depend on what the player has done.
func show_life(sim: Sim) -> void:
	for node: Node3D in people.values() + animals.values():
		node.queue_free()
	people.clear()
	animals.clear()
	Headland.life(self, sim)
	Cove.life(self, sim)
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
	if place == "green_pool":
		_add_animal("water_dragon", CreatureModels.water_dragon(_look))
		animals.water_dragon.position = _over("water_dragon") + Vector3(0, 0.20, 0)
		animals.water_dragon.rotation.y = 2.3
		_add_animal("flying_fox", CreatureModels.flying_fox(_look))
		animals.flying_fox.position = BOUGH
		animals.flying_fox.rotation.y = 0.4
		var frogs := Node3D.new()
		for p: Vector3 in [Vector3(0, 0.03, 0), Vector3(1.0, 0.03, -0.9)]:
			var frog := CreatureModels.frog(_look)
			frog.position = p
			frogs.add_child(frog)
		_add_animal("pool_frogs", frogs)
		frogs.position = _over("pool_frogs")
		_show_steps("s_steps" in sim.state.secrets)
	if place == "river_mouth":
		if _hung:
			_hung.queue_free()
			_hung = null
		if "s_hook" in sim.state.secrets:
			var h := MeshKit.new(3)
			var iron := Color("4b3f3a")
			h.stick(Vector3(0, 0, 0), Vector3(0, -0.12, 0), 0.015, iron, 5)
			h.tube([Vector3(0, -0.10, 0), Vector3(0, -0.20, 0)], [0.05, 0.19], iron, 8, 1)
			h.box(Vector3(0, -0.62, 0), Vector3(0.32, 0.05, 0.32), iron)
			h.glow = 1.0
			h.ball(Vector3(0, -0.41, 0), Vector3(0.14, 0.20, 0.14), Color("fff0c0"), 10, 7)
			_hung = _look.put(h, self, HOOK + Vector3(0, 0.10, 0.12))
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


## The fern on the bank stirs by itself until it is moved aside. Then there are steps, and they go on under the water.
func _show_steps(found: bool) -> void:
	if _fern:
		_fern.queue_free()
	_fern = Node3D.new()
	add_child(_fern)
	_fern.position = at(spot("secret")) + Vector3(0.18, 0, 0)
	_blocked[spot("secret")] = true
	var m := MeshKit.new(12)
	for i in 14:
		var a := i * TAU / 14.0
		m.blade(Vector3.ZERO, Vector3(cos(a), 1.0 if i % 2 else 0.6, sin(a)) * 0.82, 0.17, Color("2f7a48"), m.vary(Color("b8dd6e")), 0.3, 0.03)
	_look.put(m, _fern).name = "leaves"
	_pool.set_shader_parameter("steps", Vector4(-3.45, _over("secret").z, 1.0, 0.0) if found else Vector4.ZERO)
	if found:
		var s := MeshKit.new(13)
		for i in 4:
			s.box(Vector3(0.62 + i * 0.36, -0.20 - i * 0.20, 0), Vector3(0.40, 0.22, 0.92), Color("b9b6a4"), Vector3.ZERO, 0.02)
		_look.put(s, _fern)
		_fern.get_node("leaves").position = Vector3(-0.42, 0, -0.18)
		_fern.get_node("leaves").rotation = Vector3(-0.25, 0, 0.55)


## Its own middle, for telling whether it was touched.
func animal_middle(id: String) -> Vector3:
	return animals[id].global_position + Vector3(0, {"hawk_moths": 1.2, "flying_fox": -0.45}.get(id, 0.3), 0)


func _add_animal(id: String, node: Node3D) -> void:
	add_child(node)
	node.position = at(spot(id))
	Gather.under(node, _look)
	animals[id] = node


## If the lamp was left dark, Bartle comes to sit on the shell some days instead.
static func bartle_is_visiting(sim: Sim) -> bool:
	return sim.state.choices.get("c_lamp", "") == "dark" and int(sim.state.visit.number) % 3 == 2


func lamp_position() -> Vector3:
	return at(spot("lamp")) + Vector3(0.75, 2.36, 0)


func animate(time: float, dt: float, watcher: Vector3) -> void:
	Headland.animate(self, time, dt, watcher)
	Cove.animate(self, time, dt, watcher)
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
			"water_dragon":
				# One slow push-up for anyone who comes near, and then no more for a while.
				_push -= dt
				if _push <= -6.0 and watcher.distance_to(node.position) < 6.0 and _look.night < 0.5:
					_push = CreatureModels.PUSH_UP
				CreatureModels.push_up(node, _push)
			"flying_fox":
				CreatureModels.hang(node, time, _look.night > 0.3)
			"pool_frogs":
				for i in node.get_child_count():
					node.get_child(i).get_node("throat").scale = Vector3.ONE * (1.0 + 0.9 * maxf(0.0, sin(time * 3.0 + i * 1.7)))
	if _fern and _pool.get_shader_parameter("steps").z == 0.0:
		var stir := maxf(0.0, sin(time * 0.9)) * sin(time * 13.0)
		_fern.rotation = Vector3(0.10 * stir, 0, 0.13 * stir)
	if _rain:
		_rain_left = maxf(0.0, _rain_left - dt)
		var whole: float = _rain.get_meta("whole", 46.0)
		var much := smoothstep(0.0, 6.0, whole - _rain_left) * smoothstep(0.0, 8.0, _rain_left)
		_rain.visible = _rain_left > 0.0
		_flies.visible = _look.night > 0.05
		_pool.set_shader_parameter("rain", much)
		_rain.material_override.set_shader_parameter("amount", much)
		_flies.material_override.set_shader_parameter("amount", _look.night)
	if inland:
		inland.animate(time, dt, watcher)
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
