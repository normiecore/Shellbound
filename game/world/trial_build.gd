class_name TrialBuild
extends Node3D
## A rough trial, not for players: land of several kinds, raised ground, stairs, walls, floors above and roofs, on the
## tiles the home already has. The floor above has tiles of its own, ABOVE further along x, so that everything that
## places, walks and touches by tile works on it unchanged. Nothing here is saved.

const ABOVE := 100
const STEP := 0.5  ## One rise of raised ground.
const STOREY := 2.3
const SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

static var on := false
static var raised := {}  ## tile to how many rises
static var land := {}  ## tile to kind
static var ramps := {}  ## tile to [way up, kind, height at its foot, height at its top]
static var walls := []  ## [tile, side, material, kind]
static var above := {}  ## tiles of the floor above
static var roofs := []  ## [Rect2i, storey, material, shape]
static var links := {}  ## tile to tile, where a flight meets the floor above
static var stopped := {}  ## lines nobody walks through

var home: Home
var _parts := []  ## {node, level, side, tile, kind}


static func clear() -> void:
	on = false
	for d: Variant in [raised, land, ramps, walls, above, roofs, links, stopped]:
		d.clear()


static func up(tile: Vector2i) -> Vector2i:
	return tile + Vector2i(ABOVE, 0)


static func rise(tile: Vector2i) -> float:
	if ramps.has(tile):
		return (ramps[tile][2] + ramps[tile][3]) * 0.5
	return raised.get(tile, 0) * STEP


## Walking lines, from what stands.
static func settle() -> void:
	on = true
	stopped.clear()
	links.clear()
	for w: Array in walls:
		if w[3] not in ["door", "arch"]:
			stopped[Rims.line(w[0], w[1])] = true
	for t: Vector2i in ramps:
		if ramps[t][3] >= STOREY - 0.01 and t.x < ABOVE:
			var to := up(t + ramps[t][0])
			links[t] = to
			links[to] = t


static func can_cross(from: Vector2i, d: Vector2i) -> bool:
	if not on:
		return true
	if d.x == 0 or d.y == 0:
		return not stopped.has(Rims.line(from, SIDES.find(d)))
	var x := Vector2i(d.x, 0)
	var y := Vector2i(0, d.y)
	return can_cross(from, x) and can_cross(from, y) and can_cross(from + x, y) and can_cross(from + y, x)


func build(of: Home) -> void:
	home = of
	for part: Dictionary in _parts:
		part.node.queue_free()
	_parts.clear()
	_ground()
	for t: Vector2i in ramps:
		_ramp(t)
	_floors()
	for w: Array in walls:
		_wall(w)
	for r: Array in roofs:
		_roof(r)


func _put(m: MeshKit, at: Vector3, about: Dictionary) -> MeshInstance3D:
	var node := home._look.put(m, self, at)
	about.node = node
	_parts.append(about)
	return node


# --- Ground ---------------------------------------------------------------------------------------------------------


const TOPS := {"grass": ["grass", "7da054"], "sand": ["sand", "ecd3a0"], "moss": ["moss", "5f8a4c"], "shingle": ["shingle", "b9b3a8"], "meadow": ["grass", "9dbb62"], "stone": ["tiles", "c3bba9"], "pond": ["wet_sand", "8fae9c"], "soil": ["soil", "7a5540"]}
const BANKS := {"grass": "earth", "meadow": "earth", "moss": "stone", "sand": "timber", "shingle": "stone", "stone": "stone", "pond": "stone", "soil": "timber"}


func _ground() -> void:
	var m := MeshKit.new(31)
	var tiles := {}
	for t: Vector2i in raised.keys() + land.keys():
		tiles[t] = true
	for t: Vector2i in tiles:
		var kind: String = land.get(t, "grass")
		var h: float = raised.get(t, 0) * STEP
		var c := Home.at(t, "terrace_1") if t.y >= 0 else Home.at(t, "terrace_2")
		var top := c.y + h + 0.012
		var wet := kind == "pond"
		var dip := 0.13 if wet else 0.0
		var about: Array = TOPS[kind]
		m.stuff = about[0]
		m.glow = -1.75 if about[0] in ["grass", "moss", "soil", "sand"] else 0.0
		m.ground = top
		var tone := Color(about[1])
		var x0 := c.x - 0.5
		var z0 := c.z - 0.5
		m.surf(4, 4, func(u: float, v: float) -> Vector3:
			var e := minf(minf(u, 1.0 - u) if true else 0.0, minf(v, 1.0 - v))
			var y := top
			if kind == "sand":
				y += 0.018 * sin((x0 + u) * 7.0 + sin((z0 + v) * 3.0)) * float(h == 0.0 or e > 0.01)
			return Vector3(x0 + u, y - dip, z0 + v), func(_u: float, _v: float, p: Vector3) -> Color: return m.vary(tone.lerp(tone.darkened(0.16), 0.5 + 0.5 * sin(p.x * 2.1 + sin(p.z * 1.7) * 2.0)), 0.015), false, false)
		m.ground = NAN
		m.glow = 0.0
		m.stuff = ""
		if wet:
			_water(m, t, c, top)
		if kind in ["grass", "meadow"]:
			for i in 5 if kind == "grass" else 9:
				var p := Vector3(x0 + m.rng.randf(), top, z0 + m.rng.randf())
				m.tuft(p, 3, 0.13 if kind == "grass" else 0.26, Color("6b9450"), m.vary(Color("bfd484")), 0.03)
				if i % 3 == 1 or kind == "meadow" and i % 2:
					m.daisy(p + Vector3(0, 0.13 if kind == "grass" else 0.27, 0), 0.05, [Color("fbf6e6"), Color("f7b6c4"), Color("f0a24a"), Color("b9a4e0")][m.rng.randi() % 4], Color("f6d36b"), 6)
		if kind == "sand":
			for i in 2:
				m.ball(Vector3(x0 + m.rng.randf(), top + 0.01, z0 + m.rng.randf()), Vector3(0.05, 0.03, 0.04), m.vary([Color("f4e3cc"), Color("e79a83"), Color("a8c4c8")][m.rng.randi() % 3]), 7, 5)
		if kind == "moss":
			for i in 3:
				m.stuff = "moss"
				m.ball(Vector3(x0 + m.rng.randf_range(0.15, 0.85), top, z0 + m.rng.randf_range(0.15, 0.85)), Vector3(0.17, 0.07, 0.15), m.vary(Color("6f9a52")), 9, 5, 0.1)
				m.stuff = ""
		for side in 4:
			var by: Vector2i = t + SIDES[side]
			var other: float = raised.get(by, 0) * STEP
			if by.y < 0 and t.y >= 0 and h <= 1.05:
				continue
			if other < h - 0.01 and not (ramps.has(by) and false):
				_bank(m, c, side, other, h, BANKS[kind])
			elif h == 0.0 and land.get(by, "grass") != kind and kind != "pond":
				_seam(m, c, side, kind)
	_put(m, Vector3.ZERO, {"level": 0, "kind": "ground"})


func _water(m: MeshKit, t: Vector2i, c: Vector3, top: float) -> void:
	m.stuff = "smooth"
	m.glow = 0.0
	m.surf(3, 3, func(u: float, v: float) -> Vector3: return Vector3(c.x - 0.5 + u, top - 0.035, c.z - 0.5 + v),
		func(_u: float, _v: float, p: Vector3) -> Color: return Color("2f8794").lerp(Color("62b9b4"), 0.5 + 0.5 * sin(p.x * 2.3) * sin(p.z * 1.9 + 1.0)), false, false)
	m.stuff = ""
	for side in 4:
		if land.get(t + SIDES[side]) != "pond":
			var along := Vector3(SIDES[side].y, 0, SIDES[side].x).abs()
			var out := Vector3(SIDES[side].x, 0, SIDES[side].y)
			for i in 4:
				m.ball(Vector3(c.x, top - 0.02, c.z) + out * 0.44 + along * (-0.39 + 0.26 * i), Vector3(0.15, 0.085 + 0.02 * (i % 2), 0.14), m.vary(Color("b8b2a6"), 0.06), 8, 5, 0.06)
	if m.rng.randf() < 0.75:
		var p := Vector3(c.x + m.rng.randf_range(-0.2, 0.2), top - 0.02, c.z + m.rng.randf_range(-0.2, 0.2))
		m.ball(p, Vector3(0.17, 0.012, 0.16), Color("5fa04a"), 12, 4)
		m.daisy(p + Vector3(0.04, 0.05, 0), 0.09, Color("f7dbe6"), Color("f6d36b"), 9)


func _seam(m: MeshKit, c: Vector3, side: int, kind: String) -> void:
	var out := Vector3(SIDES[side].x, 0, SIDES[side].y)
	var along := Vector3(SIDES[side].y, 0, SIDES[side].x).abs()
	for i in 3:
		var p := c + out * 0.5 + along * (-0.33 + 0.33 * i + m.rng.randf_range(-0.05, 0.05))
		if kind in ["sand", "meadow"]:
			m.tuft(p, 4, 0.15, Color("6b9450"), m.vary(Color("bfd484")), 0.03)
		else:
			m.ball(p, Vector3(0.10, 0.05, 0.09), m.vary(Color("b8b2a6")), 7, 5, 0.08)


func _bank(m: MeshKit, c: Vector3, side: int, low: float, high: float, how: String) -> void:
	var turn := -side * PI * 0.5
	var b := Basis(Vector3.UP, turn)
	var base := c + Vector3(0, low, 0)
	var tall := high - low
	if how == "earth":
		m.stuff = "soil"
		m.glow = -1.75
		m.surf(5, 3, func(u: float, v: float) -> Vector3:
			return base + b * Vector3(u - 0.5, tall * (1.0 - v) + 0.005, -0.5 - 0.05 * sin(v * PI * 0.5) - 0.02 * sin(u * 9.0) * v),
			func(_u: float, v: float, p: Vector3) -> Color: return Color("9a6f50").lerp(Color("6a4a3c"), v).lightened(0.05 * sin(p.y * 14.0)), false, true)
		m.glow = 0.0
		m.stuff = ""
		for i in 9:
			m.blade(base + b * Vector3(-0.47 + i * 0.118, tall, -0.49), b * Vector3(m.rng.randf_range(-0.05, 0.05), m.rng.randf_range(-0.20, 0.10), -0.15), 0.06, Color("6b9450"), m.vary(Color("b3ca74")), 0.2, 0.03)
	elif how == "timber":
		m.stuff = "wood"
		for i in ceili(tall / 0.25):
			m.box(base + b * Vector3(0, 0.125 + i * 0.25, -0.50), Vector3(1.03, 0.235, 0.10), m.vary(Color("9a7a58"), 0.06), Vector3(0, turn, 0), 0.01)
		m.box(base + b * Vector3(0, tall * 0.5 + 0.03, -0.56), Vector3(0.11, tall + 0.06, 0.09), Color("7f624c"), Vector3(0, turn, 0), 0.006)
		m.stuff = ""
	else:
		m.stuff = "stone"
		var rows := ceili(tall / 0.25)
		for j in rows:
			for i in 3:
				var w := 0.345
				m.box(base + b * Vector3(-0.335 + i * 0.335 + (0.08 if j % 2 else -0.04), 0.125 + j * 0.25, -0.49), Vector3(w, 0.24, 0.17), m.vary(Color("b5ad9f"), 0.07), Vector3(0, turn, 0), 0.03)
		m.stuff = ""


## A ramp or a flight on one tile.
func _ramp(t: Vector2i) -> void:
	var r: Array = ramps[t]
	var m := MeshKit.new(t.x * 7 + t.y * 13 + 5)
	var way := Vector3(r[0].x, 0, r[0].y)
	var turn := atan2(-way.x, -way.z)
	var b := Basis(Vector3.UP, turn)  # -z is up the slope.
	var c := Home.at(t, "terrace_1") if t.y >= 0 else Home.at(t, "terrace_2")
	var low: float = r[2]
	var high: float = r[3]
	if r[1] == "ramp":
		m.stuff = "wood"
		for i in 6:
			var z := 0.42 - i * 0.167
			var y := lerpf(low, high, (i + 0.5) / 6.0)
			m.box(c + b * Vector3(0, y, z), Vector3(0.92, 0.06, 0.18), m.vary(Color("c4a27a"), 0.05), Vector3(atan((high - low)), turn, 0), 0.006)
		for s: float in [-0.44, 0.44]:
			m.tube([c + b * Vector3(s, low + 0.0, 0.5), c + b * Vector3(s, high + 0.02, -0.5)], [0.045, 0.045], Color("7f624c"), 6, 1)
		m.stuff = ""
	elif r[1] == "stone":
		m.stuff = "stone"
		for i in 3:
			var top := lerpf(low, high, (i + 1) / 3.0)
			m.box(c + b * Vector3(0, top * 0.5, 0.333 - i * 0.333), Vector3(0.98, top, 0.35), m.vary(Color("c2b9a8"), 0.05), Vector3(0, turn, 0), 0.015)
		m.stuff = ""
	else:  # An open wooden flight with a rail.
		m.stuff = "wood"
		var n := 4
		for i in n:
			var top := lerpf(low, high, (i + 0.5) / n)
			m.box(c + b * Vector3(0, top, 0.5 - (i + 0.5) / n), Vector3(0.84, 0.06, 0.28), m.vary(Color("b98f63"), 0.05), Vector3(0, turn, 0), 0.006)
		for s: float in [-0.43, 0.43]:
			HomeKit.plank(m, c + b * Vector3(s, low - 0.04, 0.5), c + b * Vector3(s, high - 0.04, -0.5), 0.06, 0.20, Color("7f624c"))
			m.tube([c + b * Vector3(s, low + 0.80, 0.5), c + b * Vector3(s, high + 0.80, -0.5)], [0.04, 0.04], Color("d8bd92"), 6, 1)
			m.tube([c + b * Vector3(s, (low + high) * 0.5, 0), c + b * Vector3(s, (low + high) * 0.5 + 0.80, 0)], [0.032, 0.03], Color("8a6a52"), 6, 1)
		if low > 0.3:
			m.tube([c + b * Vector3(-0.40, 0, 0.42), c + b * Vector3(-0.40, low, 0.42)], [0.06, 0.055], Color("7f624c"), 6, 1)
			m.tube([c + b * Vector3(0.40, 0, 0.42), c + b * Vector3(0.40, low, 0.42)], [0.06, 0.055], Color("7f624c"), 6, 1)
		m.stuff = ""
	_put(m, Vector3.ZERO, {"level": 0, "kind": "stairs"})


# --- Above ----------------------------------------------------------------------------------------------------------


func _floors() -> void:
	if above.is_empty():
		return
	var m := MeshKit.new(77)
	var held := {}
	for w: Array in walls:
		if w[0].x < ABOVE:
			held[Rims.line(w[0], w[1])] = true
	for a: Vector2i in above:
		var t := a - Vector2i(ABOVE, 0)
		var c := Home.at(t, "terrace_1") + Vector3(0, STOREY, 0)
		m.stuff = "wood"
		for i in 5:
			m.box(c + Vector3(0, -0.035, -0.4 + i * 0.2), Vector3(0.995, 0.07, 0.19), m.vary(Color("c79f70"), 0.05), Vector3.ZERO, 0.004)
		for x: float in [-0.33, 0.33]:
			m.box(c + Vector3(x, -0.13, 0), Vector3(0.10, 0.13, 1.0), Color("7f624c"), Vector3.ZERO, 0.004)
		for side in 4:
			if not above.has(a + SIDES[side]):
				var b := Basis(Vector3.UP, -side * PI * 0.5)
				m.box(c + b * Vector3(0, -0.10, -0.49), Vector3(1.04, 0.20, 0.08), Color("8a6a50"), Vector3(0, -side * PI * 0.5, 0), 0.006)
		for corner: Array in [[Vector2i(-1, 0), Vector2i(0, 1)], [Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(-1, 0), Vector2i(0, -1)], [Vector2i(1, 0), Vector2i(0, -1)]]:
			if not above.has(a + corner[0]) and not above.has(a + corner[1]) and not held.has(Rims.line(t, SIDES.find(corner[0]))) and not held.has(Rims.line(t, SIDES.find(corner[1]))):
				var at := Vector3(corner[0].x, 0, corner[1].y) * 0.42
				m.tube([c + at + Vector3(0, -STOREY - 0.05 if t.x < 6 else -STOREY - 2.4, 0), c + at + Vector3(0, -0.16, 0)], [0.085, 0.075], Color("8a6a50"), 8, 1)
				for way: Vector2i in corner:
					var into := -Vector3(way.x, 0, way.y)
					m.tube([c + at + Vector3(0, -0.75, 0), c + at + into * 0.5 + Vector3(0, -0.18, 0)], [0.045, 0.045], Color("7f624c"), 6, 1)
		m.stuff = ""
	_put(m, Vector3.ZERO, {"level": 1, "kind": "floor"})


const WALL := {"timber": ["boards", "e9dcc0", "7f5a42"], "stone": ["stone", "bdb4a4", "8d8478"], "shell": ["plaster", "f3dfc8", "b9705a"], "blue": ["boards", "4f8f97", "f2e4c6"], "coral": ["plaster", "e58a68", "f2e4c6"]}


func _wall(w: Array) -> void:
	var upstairs: bool = w[0].x >= ABOVE
	var t: Vector2i = w[0] - (Vector2i(ABOVE, 0) if upstairs else Vector2i.ZERO)
	var c := Home.at(t, "terrace_1") + Vector3(0, STOREY if upstairs else rise(t), 0)
	var m := MeshKit.new(hash(w) % 1000)
	var turn: float = -w[1] * PI * 0.5
	var about: Array = WALL[w[2]]
	var tone := Color(about[1])
	var frame := Color(about[2])
	var at := func(x: float, y: float, z := -0.5) -> Vector3: return Vector3(x, y, z)
	var tall := STOREY - 0.04
	var block := func(x: float, y: float, wide: float, high: float) -> void:
		if wide < 0.01 or high < 0.01:
			return
		m.stuff = about[0]
		if w[2] in ["timber", "blue"]:
			var n := maxi(1, roundi(high / 0.21))
			for i in n:
				m.box(at.call(x, y - high * 0.5 + (i + 0.5) * high / n), Vector3(wide, high / n * 0.985, 0.10 + 0.012 * (i % 2)), m.vary(tone, 0.035), Vector3(0.06, 0, 0), 0.002)
		elif w[2] == "stone":
			var n := maxi(1, roundi(high / 0.27))
			for i in n:
				var k := maxi(1, roundi(wide / 0.40))
				for j in k:
					m.box(at.call(x - wide * 0.5 + (j + 0.5) * wide / k, y - high * 0.5 + (i + 0.5) * high / n), Vector3(wide / k * 0.97, high / n * 0.96, 0.17), m.vary(tone, 0.08), Vector3.ZERO, 0.014)
			m.box(at.call(x, y), Vector3(wide, high, 0.11), tone.darkened(0.3), Vector3.ZERO, 0.0)
		else:
			m.box(at.call(x, y), Vector3(wide, high, 0.12), m.vary(tone, 0.02), Vector3.ZERO, 0.0)
		m.stuff = "wood"
	match w[3]:
		"wall":
			block.call(0.0, tall * 0.5, 1.0, tall)
			if w[2] in ["shell", "coral"]:
				for s: float in [-1.0, 1.0]:
					HomeKit.plank(m, at.call(s * 0.47, 0.75, -0.5), at.call(s * -0.05, tall - 0.08, -0.5), 0.17, 0.09, frame, Vector3(1, 0, 0))
		"window":
			block.call(0.0, 0.42, 1.0, 0.84)
			block.call(0.0, tall - 0.24, 1.0, 0.48)
			block.call(-0.42, 1.31, 0.16, 0.96)
			block.call(0.42, 1.31, 0.16, 0.96)
			m.stuff = "smooth"
			m.glow = 0.55
			m.box(at.call(0, 1.31), Vector3(0.68, 0.94, 0.03), Color("ffd98a"), Vector3.ZERO, 0.0)
			m.glow = 0.0
			m.stuff = "wood"
			for q: Array in [[0.0, 1.31, 0.05, 0.94], [0.0, 1.36, 0.68, 0.05], [-0.35, 1.31, 0.07, 1.02], [0.35, 1.31, 0.07, 1.02], [0.0, 1.80, 0.80, 0.08]]:
				m.box(at.call(q[0], q[1]), Vector3(q[2], q[3], 0.17), Color("fffaf0"), Vector3.ZERO, 0.002)
			m.box(at.call(0, 0.82, -0.58), Vector3(0.86, 0.07, 0.30), Color("fffaf0"), Vector3.ZERO, 0.003)
			if m.rng.randf() < 0.6:  # A box of flowers.
				m.box(at.call(0, 0.93, -0.66), Vector3(0.70, 0.16, 0.16), frame, Vector3.ZERO, 0.005)
				for i in 7:
					m.tuft(at.call(-0.3 + 0.1 * i, 1.0, -0.67), 3, 0.15, Color("5f9450"), Color("a8c76a"), 0.04)
					m.daisy(at.call(-0.3 + 0.1 * i, 1.13 + 0.03 * (i % 2), -0.70), 0.065, [Color("f0567a"), Color("f7b13c"), Color("fbf6e6")][i % 3], Color("f6d36b"), 6)
		"door":
			block.call(0.0, tall - 0.12, 1.0, 0.24)
			block.call(-0.46, tall * 0.5 - 0.1, 0.09, tall - 0.24)
			block.call(0.46, tall * 0.5 - 0.1, 0.09, tall - 0.24)
			for q: Array in [[-0.40, 1.0, 0.07, 2.0], [0.40, 1.0, 0.07, 2.0], [0.0, 2.0, 0.88, 0.09]]:
				m.box(at.call(q[0], q[1]), Vector3(q[2], q[3], 0.19), Color("fffaf0"), Vector3.ZERO, 0.002)
			for i in 4:  # Standing open.
				m.box(at.call(-0.37, 0.98, -0.58 - i * 0.175), Vector3(0.06, 1.9, 0.168), m.vary(Color("e0663f") if w[2] != "coral" else Color("2f7f8f"), 0.04), Vector3.ZERO, 0.004)
			m.ball(at.call(-0.31, 0.95, -1.12), 0.04, HomeKit.BRASS, 8, 6)
		"rail":
			for x: float in [-0.5, -0.17, 0.17, 0.5]:
				m.tube([at.call(x, 0.0), at.call(x, 0.80)], [0.035, 0.03], Color("f2e4c6"), 6, 1)
			m.tube([at.call(-0.52, 0.80), at.call(0.52, 0.80)], [0.045, 0.045], frame, 7, 1)
			m.tube([at.call(-0.52, 0.16), at.call(0.52, 0.16)], [0.03, 0.03], frame, 6, 1)
	if w[3] != "rail":
		for x: float in [-0.5, 0.5]:
			m.box(at.call(x, tall * 0.5), Vector3(0.13, tall, 0.17), frame, Vector3.ZERO, 0.004)
		m.box(at.call(0, tall - 0.03), Vector3(1.10, 0.13, 0.17), frame, Vector3.ZERO, 0.004)
	m.stuff = ""
	var node := _put(m, c, {"level": 1 if upstairs else 0, "kind": w[3], "side": w[1], "tile": t})
	node.rotation.y = turn


# --- Roofs ----------------------------------------------------------------------------------------------------------


const ROOF := {"tile": ["tiles", ["cf5a3a", "b9482f", "dd7a4c"]], "thatch": ["thatch", ["d9b66a", "c9a357", "e2c581"]], "scale": ["smooth", ["3f8f9a", "57a8ab", "2f7484"]], "sail": ["cloth", ["f6ecd8", "d9694a", "f6ecd8"]], "turf": ["moss", ["6f9a52", "5f8a4c", "83ab5c"]]}


func _roof(r: Array) -> void:
	var rect: Rect2i = r[0]
	var m := MeshKit.new(hash(r) % 1000)
	var base: float = 9.7 + STOREY * int(r[1])
	var c := Vector3(rect.position.x + rect.size.x * 0.5 - 3.3, base, rect.position.y + rect.size.y * 0.5 - 6.0 + Home.FRONT)
	var tones: Array = ROOF[r[2]][1]
	if r[3] == "spire":
		_spire(m, r, rect, tones)
	elif r[3] == "sail":
		m.stuff = "cloth"
		var hx := rect.size.x * 0.5 + 0.15
		var hz := rect.size.y * 0.5 + 0.15
		m.surf(rect.size.x * 6, 8, func(u: float, v: float) -> Vector3:
			return Vector3((u * 2.0 - 1.0) * hx, -0.10 - 0.26 * sin(u * PI) * sin(v * PI) - 0.35 * v, (v * 2.0 - 1.0) * hz), func(u: float, _v: float, _p: Vector3) -> Color: return Color(tones[1]) if int(u * rect.size.x * 3.0 - 0.001) % 2 else Color(tones[0]))
		m.stuff = "wood"
		for x: float in [-1, 1]:
			for z: float in [-1, 1]:
				m.tube([Vector3(x * hx, -STOREY, z * hz), Vector3(x * hx, -0.10 if z < 0 else -0.45, z * hz)], [0.06, 0.05], Color("8a6a50"), 7, 1)
		m.stuff = ""
	else:
		_gable(m, r, rect, tones)
	_put(m, c, {"level": int(r[1]), "kind": "roof", "rect": rect})


func _gable(m: MeshKit, r: Array, rect: Rect2i, tones: Array) -> void:
	var lengthways := rect.size.x >= rect.size.y
	var long := (rect.size.x if lengthways else rect.size.y) + 0.56
	var half := (rect.size.y if lengthways else rect.size.x) * 0.5 + 0.34
	var high := half * 0.86
	var b := Basis.IDENTITY if lengthways else Basis(Vector3.UP, PI * 0.5)
	var rows := roundi(half * 1.2 / 0.24)
	var thick := 0.10 if r[2] == "thatch" else 0.045
	m.stuff = ROOF[r[2]][0]
	for s: float in [-1.0, 1.0]:
		for i in rows:
			var k0 := i / float(rows)
			var k1 := (i + 1.22) / rows
			var tone := Color(tones[i % tones.size()]) if r[2] == "thatch" else Color(tones[0])
			var n := roundi(long * 3.4)
			m.surf(n * 2, 1, func(u: float, v: float) -> Vector3:
				var k := lerpf(k0, minf(k1, 1.04), v)
				var sag := 0.06 * sin(u * PI)
				var bump := absf(sin(u * n * PI)) * (0.045 if r[2] != "thatch" else 0.02)
				return b * Vector3((u - 0.5) * long * s, high * (1.0 - k) + thick * (0.3 + v) + bump * (0.4 + v) - sag - 0.06, s * k * half),
				func(u: float, _v: float, _p: Vector3) -> Color:
					return m.vary(tone if hash([int(u * n), i]) % 5 else Color(tones[1 + (i + int(u * n)) % 2]), 0.05), false, false)
	m.stuff = "wood"
	var trim := Color("f2e4c6")
	m.tube([b * Vector3(-long * 0.5, high + 0.05, 0), b * Vector3(0, high - 0.01, 0), b * Vector3(long * 0.5, high + 0.05, 0)], [0.075, 0.075, 0.075], trim.darkened(0.3) if r[2] == "thatch" else Color(tones[1]), 7, 6)
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			HomeKit.plank(m, b * Vector3(e * long * 0.5, -0.08, s * half), b * Vector3(e * long * 0.5, high + 0.02, 0), 0.07, 0.15, trim)
		m.stuff = "boards"
		var inner := long * 0.5 - 0.30
		for i in 5:  # The end under the roof.
			var y := (i + 0.5) / 5.0
			m.box(b * Vector3(e * inner, y * high * 0.94 - 0.04, 0), Vector3(0.09, high * 0.19, 2.0 * (half - 0.36) * (1.0 - y * 0.94) + 0.04) if lengthways else Vector3(2.0 * (half - 0.36) * (1.0 - y * 0.94) + 0.04, high * 0.19, 0.09), m.vary(Color("e9dcc0"), 0.04), Vector3.ZERO, 0.0)
		m.stuff = "wood"
		m.ball(b * Vector3(e * (inner + 0.06), high * 0.42, 0), Vector3(0.05, 0.17, 0.17) if lengthways else Vector3(0.17, 0.17, 0.05), Color("ffd98a"), 12, 8)
	m.stuff = ""


## A tall leaning roof wound like a shell, for one or two squares.
func _spire(m: MeshKit, r: Array, rect: Rect2i, tones: Array) -> void:
	var wide := maxf(rect.size.x, rect.size.y) * 0.5 + 0.42
	var high := wide * 2.5
	m.stuff = "spiral_shell" if r[2] == "scale" else ROOF[r[2]][0]
	m.surf(22, 34, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var turns := v * 6.0 + u
		var ring := absf(sin(turns * PI))
		var rad := wide * pow(1.0 - v, 0.92) * (1.0 + 0.10 * ring) + 0.02
		var square := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
		var k := lerpf(square, 1.0, smoothstep(0.0, 0.25, v))
		var lean := Vector3(0.42, 0, 0.10) * v * v * wide
		return Vector3(cos(a) * rad * k, v * high - 0.10, sin(a) * rad * k) + lean,
		func(u: float, v: float, _p: Vector3) -> Color:
			var turns := v * 6.0 + u
			return m.vary(Color(tones[int(turns) % 2]).lerp(Color("f6ecd8"), 0.75 * smoothstep(0.55, 0.95, absf(cos(turns * PI)))), 0.02), true)
	m.stuff = "brass"
	var tip := Vector3(0.42, 0, 0.10) * wide + Vector3(0, high - 0.1, 0)
	m.tube([tip, tip + Vector3(0, 0.45, 0)], [0.02, 0.015], HomeKit.BRASS, 6, 1)
	m.ball(tip + Vector3(0, 0.10, 0), 0.07, HomeKit.BRASS, 10, 8)
	m.stuff = "cloth"
	m.surf(5, 1, func(u: float, v: float) -> Vector3: return tip + Vector3(u * 0.5, 0.42 - v * 0.24 + 0.04 * sin(u * 5.0) + u * (v - 0.5) * 0.2, 0.05 * sin(u * 6.0)), Color("e0663f"))
	m.surf(5, 1, func(u: float, v: float) -> Vector3: return tip + Vector3(u * 0.5, 0.42 - v * 0.24 + 0.04 * sin(u * 5.0) + u * (v - 0.5) * 0.2, 0.05 * sin(u * 6.0)), Color("e0663f"), false, false)
	m.stuff = ""


func chimney(at: Vector3, tall: float) -> void:
	var m := MeshKit.new(4)
	m.stuff = "iron"
	m.tube([at, at + Vector3(0, tall * 0.55, 0), at + Vector3(0.22, tall * 0.72, 0), at + Vector3(0.22, tall, 0)], [0.13, 0.13, 0.12, 0.12], Color("5b5560"), 10, 12)
	m.ball(at + Vector3(0.22, tall + 0.14, 0), Vector3(0.24, 0.09, 0.24), Color("4a4550"), 12, 6)
	m.stuff = ""
	_put(m, Vector3.ZERO, {"level": 2, "kind": "roof", "rect": Rect2i()})


# --- Looking in ------------------------------------------------------------------------------------------------------


## With somebody under a roof, the roof and any floor above go, and the walls towards the camera are cut low.
func look_in(person: Vector3, eye: Vector3) -> void:
	var tile := Vector2i(floori(person.x + 3.3), floori(person.z + 6.0 - Home.FRONT))
	var upstairs := person.y > 9.7 + STOREY - 0.5 and above.has(up(tile))
	var under := above.has(up(tile)) and not upstairs
	for r: Array in roofs:
		if r[0].has_point(tile) and r[3] != "sail" and (upstairs == (r[1] == 2)):
			under = true
	for part: Dictionary in _parts:
		var show := true
		if under:
			if part.kind == "roof" or part.level == 1 and not upstairs:
				show = false
			elif part.has("side") and part.kind != "rail" and (part.level == 1) == upstairs:
				var out := Vector3(SIDES[part.side].x, 0, SIDES[part.side].y)
				show = out.dot(eye - person) < 0.5
		part.node.visible = show
	for thing: Dictionary in home.sim.state.home.items + home.sim.state.home.plants:
		if Sim.tile_of(thing).x >= ABOVE:
			var node: Node3D = home.things[int(thing.uid)]
			if node.visible == (under and not upstairs):
				home.show_thing(int(thing.uid), not (under and not upstairs))
