class_name CaveModels
extends RefCounted
## The Sounding Caves in clay: a sandstone brow in worn layers with two mouths under it, and inside it dripstone,
## crystals, glow worms and the stones that ring. Everything is in the landing's own space unless it says otherwise.

const MATT := -1.75  ## Dry rock, not glazed.
const LAYERS := [Color("a57a63"), Color("c3a186"), Color("8f6257"), Color("b58a70"), Color("cdb296"), Color("9a6c5c"), Color("bb957b")]
const SHADE := Color("493f45")
const TURF := Color("868a5c")
const STRAW := Color("c9bd8a")
const MIDDLE := Vector3(0, 0, -3.9)  ## Of the brow, seen from above.
const HALF := Vector2(8.3, 5.3)
## The edge of the brow from its lowest ledge up: how far out, how high, which layer. A repeated point is a sharp edge.
const LEDGES := [[-0.02, 2.75, 0], [0.12, 3.30, 0], [0.06, 3.40, 0], [0.06, 3.40, 7], [-0.34, 3.46, 7], [-0.30, 3.66, 7], [0.26, 3.74, 7], [0.26, 3.74, 1], [0.46, 3.86, 1], [0.50, 4.20, 1],
	[0.38, 4.32, 1], [0.38, 4.32, 7], [-0.18, 4.38, 7], [-0.14, 4.52, 7], [0.10, 4.58, 2], [0.18, 4.70, 2], [0.18, 4.96, 2], [0.04, 5.04, 2], [0.04, 5.04, 7], [-0.55, 5.10, 7], [-0.50, 5.22, 7],
	[-0.30, 5.28, 3], [-0.24, 5.40, 3], [-0.28, 5.66, 3], [-0.46, 5.76, 3], [-0.46, 5.76, 8]]

static var _noise := _make_noise()


static func _make_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.22
	return noise


## Smooth unevenness, about -1 to 1.
static func _n(x: float, y: float, z := 0.0) -> float:
	return clampf(_noise.get_noise_3d(x, y, z) * 1.9, -1.0, 1.0)


static func make_all(look: Look) -> void:
	var s := Shore.new()
	s._look = look
	s.place = "sounding_caves"
	for pushed in [false, true]:
		inside(s, pushed)
	s.free()


# --- The brow -----------------------------------------------------------------------------------------------------


## Height of the cave's ceiling.
static func ceiling(x: float, z: float) -> float:
	var across := 1.0 - pow(minf(absf(x) / 7.2, 1.0), 4.0)
	var along := 1.0 - pow(clampf(absf(z + 3.2) / 4.6, 0.0, 1.0), 4.0)
	return 2.95 + 1.75 * across * along + 0.14 * _n(x * 2.2, 3.0, z * 2.2)


## Height of the turf on top.
static func _top(x: float, z: float) -> float:
	return 5.80 - 0.10 * (z + 4.0) + 0.42 * _n(x * 0.8, 9.0, z * 0.8) + 0.5 * exp(-(pow(x + 4.4, 2.0) + pow(z + 5.4, 2.0)) * 0.10)


## Height of the lip over each of the two mouths, which come down together at the pier.
static func _lip(x: float) -> float:
	var left := 1.0 - pow(clampf(absf(x + 3.15) / 2.75, 0.0, 1.0), 2.6)
	var right := 1.0 - pow(clampf(absf(x - 2.75) / 3.15, 0.0, 1.0), 2.6)
	return 2.80 + 1.05 * maxf(left * 0.80, right) + 0.10 * _n(x * 3.0, 1.0)


## A point `t` (0 to 1) round the brow, and which way is out. A square with well rounded corners, starting at the back.
static func _round(t: float) -> Array:
	var a := t * TAU - PI * 0.5
	var d := Vector2(cos(a), sin(a))
	# Spread out evenly along the sides and not by angle.
	d = Vector2(d.x * HALF.x, d.y * HALF.y).normalized()
	var k := pow(pow(absf(d.x) / HALF.x, 5.0) + pow(absf(d.y) / HALF.y, 5.0), -0.2)
	var p := d * k
	var n := Vector2(signf(p.x) * pow(absf(p.x) / HALF.x, 4.0) / HALF.x, signf(p.y) * pow(absf(p.y) / HALF.y, 4.0) / HALF.y).normalized()
	return [MIDDLE + Vector3(p.x, 0, p.y), Vector3(n.x, 0, n.y)]


## The colour of rock at a point: `layer` is one of LAYERS, or 7 for the soft shaded seam between two, 8 for turf.
static func stone(p: Vector3, layer: int, under := 0.0) -> Color:
	var c: Color = SHADE.lerp(LAYERS[2], 0.35) if layer == 7 else LAYERS[layer % 7]
	if layer != 7:
		c = c.lerp(LAYERS[(layer + 3) % 7], 0.35 * smoothstep(-0.1, 0.5, sin(p.y * 21.0 + 2.0 * _n(p.x * 1.3, p.y, p.z * 1.3))))
	c = c.lerp(Color("d9c7ac"), 0.35 * smoothstep(0.35, 0.7, _n(p.x * 1.7, p.y * 1.7 + 20.0, p.z * 1.7)))
	# Where water has run down for years.
	var run := smoothstep(0.30, 0.62, _n(p.x * 5.0, p.y * 0.25 + 40.0, p.z * 5.0))
	c = c.lerp(Color("574247"), 0.62 * run)
	return c.lerp(SHADE, under)


## Everything over the walls. It is cut into blocks along its joints, and each block sinks by itself when it is in the way.
static func brow(s: Shore, m: MeshKit) -> void:
	m.keep_shape = true
	m.glow = MATT
	m.stuff = "rock"
	var blocks := 18
	var across := 6
	var rows := LEDGES.size() + 5
	for b in blocks:
		var mid: Array = _round((b + 0.5) / blocks)
		m.surf(across, rows - 1, func(u: float, v: float) -> Vector3: return _edge(b, blocks, u, roundi(v * (rows - 1)), rows),
			func(u: float, v: float, p: Vector3) -> Color:
				var row := roundi(v * (rows - 1))
				if row < 3:
					return stone(p, 0, 0.55 - 0.15 * row)
				if row >= rows - 2:
					return turf(p)
				var ledge: Array = LEDGES[row - 3]
				var c := stone(p, ledge[2]) if ledge[2] < 8 else turf(p)
				return c.darkened(0.22 * smoothstep(0.86, 1.0, absf(u * 2.0 - 1.0))))
		s._stands(m, mid[0] - mid[1] * 1.2)
	# The turf on top and the ceiling, in patches that meet the edge.
	for i in 4:
		for j in 3:
			for over in [true, false]:
				var place := func(u: float, v: float) -> Vector3:
					var a := Vector2((i + u) / 4.0, (j + v) / 3.0) * 2.0 - Vector2.ONE
					var r := maxf(absf(a.x), absf(a.y))
					var n := pow(pow(absf(a.x), 5.0) + pow(absf(a.y), 5.0), 0.2)
					a = a * (r / n if n > 0.0 else 1.0) * (Vector2(HALF.x - 0.9, HALF.y - 0.9) if over else Vector2(HALF.x - 1.0, HALF.y - 1.0))
					var x := MIDDLE.x + a.x
					var z := MIDDLE.z + a.y
					return Vector3(x, _top(x, z) - 0.04 if over else ceiling(x, z), z)
				m.stuff = "dry_grass" if over else "rock"
				m.surf(5, 4, place, (func(_u: float, _v: float, p: Vector3) -> Color: return turf(p)) if over else
						(func(_u: float, _v: float, p: Vector3) -> Color: return Color("56465c").lerp(Color("7a5f62"), 0.5 + 0.5 * _n(p.x * 2.0, 2.0, p.z * 2.0))), false, false)
				s._stands(m, Vector3(MIDDLE.x + ((i + 0.5) / 2.0 - 1.0) * HALF.x * 0.9, 0, MIDDLE.z + ((j + 0.5) / 1.5 - 1.0) * HALF.y * 0.85))
	m.stuff = "rock"
	_points(s, m)
	m.stuff = ""
	m.glow = 0.0


static func turf(p: Vector3) -> Color:
	var c := TURF.lerp(STRAW, 0.5 + 0.5 * _n(p.x * 1.6, 5.0, p.z * 1.6))
	return c.lerp(Color("a8886c"), 0.8 * smoothstep(0.25, 0.6, _n(p.x * 1.2, 15.0, p.z * 1.2)))


static func _edge(b: int, blocks: int, u: float, row: int, rows: int) -> Vector3:
	var t := (b + u) / blocks
	var at: Array = _round(fposmod(t, 1.0))
	var p: Vector3 = at[0]
	var out: Vector3 = at[1]
	var front := smoothstep(0.55, 0.95, out.z)
	var lip := lerpf(2.75, _lip(p.x), front)
	if row < 3:  # In from the ceiling and round the lip.
		var q: Vector3 = p - out * [1.5, 0.75, 0.22][row]
		return Vector3(q.x, [ceiling(q.x, q.z), lerpf(ceiling(q.x, q.z), lip, 0.6), lip + 0.04][row], q.z)
	if row >= rows - 2:
		var q: Vector3 = p - out * [0.75, 1.5][row - rows + 2]
		return Vector3(q.x, _top(q.x, q.z) - [0.05, 0.0][row - rows + 2], q.z)
	var ledge: Array = LEDGES[row - 3]
	var layer: int = [0, 1, 2, 3][clampi((row - 3) / 7, 0, 3)]
	var far: float = ledge[0] + 0.34 * _n(p.x * 0.9, layer * 11.0, p.z * 0.9) + 0.10 * _n(p.x * 4.0, layer * 5.0, p.z * 4.0)
	far += front * [0.50, 0.55, 0.25, 0.0][layer]
	# Joints: each block stands a little forward or back of the next, and its corners are worn.
	far += 0.16 * sin(b * 2.4 + layer * 1.7) - 0.24 * pow(absf(u * 2.0 - 1.0), 8.0)
	var high: float = ledge[1]
	high += (_top(p.x, p.z) - 5.8) * smoothstep(3.6, 5.7, high) + 0.05 * _n(p.x * 2.0, high, p.z * 2.0)
	var q := p + out * far
	return Vector3(q.x, maxf(high, lip + 0.02 * (row - 3)), q.z)


## Points under the lip and inside.
static func _points(s: Shore, m: MeshKit) -> void:
	for p: Array in [[-3.6, -4.8, 0.95, 0.24], [-3.1, -5.2, 0.5, 0.15], [0.5, -5.9, 1.25, 0.28], [1.1, -5.6, 0.65, 0.17], [0.1, -5.2, 0.4, 0.12], [3.9, -4.9, 0.8, 0.22], [-5.0, -2.6, 0.7, 0.2], [2.9, -2.9, 0.55, 0.16], [-1.2, -3.4, 0.7, 0.2], [-0.8, -3.7, 0.35, 0.11],
			[1.2, 0.15, 0.42, 0.13], [1.7, 0.3, 0.70, 0.17], [2.15, 0.2, 0.32, 0.11], [4.5, 0.2, 0.50, 0.15], [4.95, 0.0, 0.30, 0.11], [-5.2, 0.15, 0.34, 0.12]]:
		var y := (ceiling(p[0], p[1]) if p[1] < -0.5 else _lip(p[0])) + 0.12
		_drip(m, Vector3(p[0], y, p[1]), p[2] + 0.12, p[3], Color("8a6f70") if p[1] < -0.5 else Color("8f7a70"))
		s._stands(m, Vector3(p[0], 0, p[1]))


## What grows on the brow and hangs over its edge. It throws no shadow.
static func green(s: Shore, m: MeshKit) -> void:
	if Shore.bare:
		return
	m.keep_shape = true
	for i in 72:
		var t := fposmod(0.30 + 0.40 * m.rng.randf() if i % 4 else m.rng.randf(), 1.0)
		if _n(t * 34.0, 60.0) < -0.05:  # In drifts, with bare rock between.
			continue
		var at: Array = _round(t)
		var p: Vector3 = at[0] - at[1] * m.rng.randf_range(0.35, 1.1)
		p.y = _top(p.x, p.z) - 0.06
		var out: Vector3 = at[1]
		for k in 7:
			var side := Vector3(m.rng.randf_range(-0.5, 0.5), 0, m.rng.randf_range(-0.5, 0.5))
			grass(m, p + side * 0.4, (out * m.rng.randf_range(0.3, 0.9) + side * 0.5 + Vector3(0, 0.7, 0)) * m.rng.randf_range(0.6, 1.0), 0.62)
		s._stands(m, at[0] - at[1] * 1.2)
	# Trailers over the mouths, thick with small leaves.
	for p: Array in [[-4.9, 1.05, 1.0], [-1.6, 1.3, 1.5], [-1.2, 1.25, 0.9], [0.2, 1.3, 1.2], [3.9, 1.3, 1.6], [4.4, 1.25, 1.0], [5.9, 1.1, 1.5], [6.4, 0.9, 0.8]]:
		trailer(m, Vector3(p[0], 5.45, p[1] - 0.25), Vector3(0.05, 0, 1), p[2] * 1.25)
		s._stands(m, Vector3(p[0], 0, 0.2))


## One long bent blade: dark at the foot, straw at the tip, falling over at the end.
static func grass(m: MeshKit, at: Vector3, d: Vector3, droop: float, wide := 0.030) -> void:
	var side := d.cross(Vector3.UP).normalized() * wide
	var tint := m.vary(Color("77794a"), 0.05)
	m.surf(1, 3, func(u: float, v: float) -> Vector3:
		return at + d * v + Vector3(d.x, -0.62, d.z) * droop * v * v + side * (u * 2.0 - 1.0) * (1.0 - v * 0.9),
		func(_u: float, v: float, _p: Vector3) -> Color: return tint.lerp(Color("e0d3a0"), v), false, false, func(_u: float, v: float) -> float: return 0.0002 + 0.09 * v * v)


static func trailer(m: MeshKit, at: Vector3, out: Vector3, long: float) -> void:
	var side := out.cross(Vector3.UP)
	var bend := m.rng.randf() * TAU
	for i in int(long * 30.0):
		var k := i / (long * 30.0)
		var p := at + out * (0.42 * minf(1.0, k * 5.0) + 0.06 * sin(k * 9.0 + bend)) + side * (0.13 * sin(k * 7.0 + bend) + m.rng.randf_range(-0.10, 0.10)) - Vector3(0, long * k, 0)
		var way := (out * m.rng.randf_range(0.2, 0.8) + side * m.rng.randf_range(-1.0, 1.0) + Vector3(0, m.rng.randf_range(-0.7, 0.2), 0)).normalized()
		m.blade(p, way * lerpf(0.20, 0.11, k), 0.05, m.vary(Color("5c7350"), 0.04), Color("9fae74"), 0.0, 0.02 + 0.03 * k)


## A stone icicle.
static func _drip(m: MeshKit, at: Vector3, long: float, wide: float, c: Color) -> void:
	var o := at.x * 3.0
	m.surf(7, 6, func(u: float, v: float) -> Vector3:
		var r := wide * (pow(1.0 - v, 1.5) * 0.95 + 0.05) * (1.0 + 0.10 * sin(v * 24.0 + o)) * (1.0 + 0.7 * smoothstep(0.18, 0.0, v))
		return at + Vector3(cos(u * TAU) * r * (1.0 if v < 1.0 else 0.0), -long * v, sin(u * TAU) * r * (1.0 if v < 1.0 else 0.0)),
		func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("e6d9c8"), 0.25 * float(sin(v * 24.0 + o) > 0.3) + 0.5 * smoothstep(0.7, 1.0, v)), true)


## The pier between the mouths, drawn over the cut block that stands there: narrow at the waist and wide where it
## takes the roof.
static func pier(m: MeshKit) -> void:
	m.stuff = "rock"
	m.keep_shape = true
	m.glow = MATT
	var at := Vector3(-0.5, 0.55, -0.5)
	m.surf(24, 18, func(u: float, v: float) -> Vector3:
		var a := u * TAU + PI * 0.25
		var row := roundi(v * 18.0)
		var y := minf(row / 16.0, 1.0) * 3.0
		var corner := pow(pow(absf(cos(a)), 24.0) + pow(absf(sin(a)), 24.0), -1.0 / 24.0)
		var r := 0.526 + 0.03 * smoothstep(0.35, 0.0, y) + 0.65 * pow(smoothstep(2.0, 3.0, y), 1.6)
		r += (0.006 + 0.008 * sin(y * 9.0) + 0.006 * _n(cos(a) * 2.0, y * 1.7, sin(a) * 2.0)) * smoothstep(0.0, 0.5, y)
		if row > 16:  # Closed on top, for when the roof is out of the way.
			r *= [0.7, 0.0][row - 17]
			y += 0.04
		return at + Vector3(cos(a) * corner * r, y, sin(a) * corner * r),
		func(u: float, v: float, p: Vector3) -> Color: return stone(p, int(v * 9.0 + 0.4 * sin(u * TAU)), 0.35 * smoothstep(0.7, 1.0, v)), true)
	m.glow = 0.0
	m.stuff = ""


static func knob(m: MeshKit, at: Vector3, half: Vector3) -> void:
	m.stuff = "rock"
	m.glow = MATT
	m.ball(at, half, func(_u: float, _v: float, p: Vector3) -> Color: return stone(p, int(p.y * 2.0), 0.25), 13, 11, 0.06)
	m.glow = 0.0
	m.stuff = ""


## The round stone that shuts the left mouth, about its own middle. Worn smooth and ringed like a cut agate.
static func boulder(m: MeshKit) -> void:
	m.stuff = "rock"
	m.keep_shape = true
	m.glow = MATT
	m.surf(40, 26, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
		var k := 1.0 + 0.045 * _n(d.x * 3.0 + 7.0, d.y * 3.0, d.z * 3.0) - 0.03 * smoothstep(0.45, 0.7, _n(d.x * 7.0, d.y * 7.0 + 30.0, d.z * 7.0))
		return d * Vector3(1.95, 1.62, 0.92) * k,
		func(_u: float, _v: float, p: Vector3) -> Color:
			var ring := p.y * 0.8 + p.x * 0.35 + 0.22 * _n(p.x * 1.2, p.y * 1.2, p.z * 1.2 + 9.0)
			var c := Color("b08f7c").lerp(Color("8d6a62"), smoothstep(0.1, 0.5, sin(ring * 9.0)))
			c = c.lerp(Color("dcc9b0"), 0.75 * smoothstep(0.80, 0.95, sin(ring * 9.0 + 2.2)))
			return c.lerp(Color("8f9671"), 0.6 * smoothstep(0.35, 0.7, _n(p.x * 2.6, p.y * 2.6 + 50.0, p.z * 2.6)) * smoothstep(-0.2, 0.8, p.y)), true)
	m.glow = 0.0
	m.stuff = ""


# --- Inside -------------------------------------------------------------------------------------------------------


## Where they grow out of the rock, which way, how big, their colour and how many.
const CRYSTALS := [
	[Vector3(-2.2, 0.58, -6.35), Vector3(0.1, 1, 0.35), 1.55, "teal", 11],
	[Vector3(4.55, 0.58, -6.45), Vector3(-0.1, 1, 0.4), 1.05, "violet", 8],
	[Vector3(5.62, 0.92, -0.45), Vector3(-0.45, 1, 0.25), 0.72, "teal", 7],
	[Vector3(-5.62, 0.92, -0.5), Vector3(0.45, 1, 0.1), 0.55, "violet", 6],
	[Vector3(-1.35, 0.58, -6.5), Vector3(0.3, 1, 0.5), 0.5, "violet", 5],
]


## Dripstone, crystals and the back wall, in the cave's own light. The back wall is in daylight once the stone is gone.
static func inside(s: Shore, pushed: bool) -> MeshInstance3D:
	var m := MeshKit.new(80)
	m.keep_shape = true
	# The wall at the back and the one on each side are apart, so whichever the camera is behind can go. See Headland.hold_walls.
	var walls: Array[MeshKit] = []
	for i in 3:
		walls.append(MeshKit.new(83 + i))
		walls[i].keep_shape = true
	_curtain(walls[0], Vector3(-6.3, 0.35, -6.75), Vector3(6.3, 0.35, -6.75), Vector3(0, 0, 1), 4.45, 0.42, 84)
	_curtain(walls[1], Vector3(-5.985, 0.4, -0.95), Vector3(-5.985, 0.4, -6.7), Vector3(1, 0, 0), 3.0, 0.03, 28)
	_curtain(walls[2], Vector3(5.985, 0.4, -6.7), Vector3(5.985, 0.4, -5.85), Vector3(-1, 0, 0), 3.0, 0.03, 8)
	_curtain(walls[2], Vector3(5.985, 0.4, -3.1), Vector3(5.985, 0.4, -0.95), Vector3(-1, 0, 0), 3.0, 0.03, 16)
	for side: float in [-1.0, 1.0]:  # Round the two corners of rock that stand into the room.
		var ends: Array[Vector3] = [Vector3(side * 4.95, 0.4, -5.96), Vector3(side * 6.1, 0.4, -5.96), Vector3(side * 4.96, 0.4, -6.75), Vector3(side * 4.96, 0.4, -5.93)]
		if side < 0.0:
			ends = [ends[1], ends[0], ends[3], ends[2]]
		_curtain(walls[1 if side < 0.0 else 2], ends[0], ends[1], Vector3(0, 0, 1), 3.0, 0.03, 8)
		_curtain(walls[1 if side < 0.0 else 2], ends[2], ends[3], Vector3(-side, 0, 0), 3.0, 0.03, 6)
	# Stumps under the points overhead, and two that have met.
	for p: Array in [[-3.9, -6.35, 1.1, 0.26], [-3.4, -6.5, 0.55, 0.19], [0.6, -6.45, 1.5, 0.30], [1.15, -6.4, 0.7, 0.21], [0.2, -6.3, 0.38, 0.15], [-5.5, -5.6, 0.9, 0.24]]:
		_stump(m, Vector3(p[0], 0.55, p[1]), p[2], p[3])
	for p: Array in [[2.35, -6.75, 0.26]]:
		_column(walls[0], Vector3(p[0], 0.5, p[1]), p[2])
	var teal := Color("4fb3ad")
	var violet := Color("8877c4")
	for c: Array in CRYSTALS:
		crystals(m, c[0], c[1], c[2], teal if c[3] == "teal" else violet, c[4])
	_rimstone(m)
	var node := s._look.put(m, s)
	node.name = "ground_inside"
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cave.gdshader")
	paint.set_shader_parameter("brush", s._look.brush)
	paint.set_shader_parameter("opened", float(pushed))
	node.material_override = paint
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var wall := s._look.put(walls[i], node, Vector3.ZERO, false)
		wall.name = ["back", "left", "right"][i]
		wall.material_override = paint
		wall.set_meta("no_shadow", true)
	return node


## Dripstone down a wall in folds like cloth, wider at the foot. `deep` is how far the folds stand out.
static func _curtain(m: MeshKit, from: Vector3, to: Vector3, out: Vector3, high: float, deep: float, columns: int) -> void:
	var long := from.distance_to(to)
	m.surf(columns, 15, func(u: float, v: float) -> Vector3:
		var x := u * long
		var fold := absf(sin(x * 2.15 + 0.9 * sin(x * 0.7) + 0.25 * v))
		var fine := absf(sin(x * 6.3 + 1.7 * sin(x * 1.3)))
		var tier := 0.5 + 0.5 * sin(v * 9.0 + 1.6 * sin(x * 0.9))  # It runs over one shelf after another.
		var far := deep * (0.75 * fold + 0.22 * fine) * (0.55 + 0.45 * tier) + deep * 0.75 * pow(1.0 - v, 5.0)
		return from.lerp(to, u) + out * far + Vector3(0, v * high, 0),
		func(u: float, v: float, p: Vector3) -> Color:
			var x := u * long
			var fold := absf(sin(x * 2.15 + 0.9 * sin(x * 0.7) + 0.25 * v))
			var fine := absf(sin(x * 6.3 + 1.7 * sin(x * 1.3)))
			var c := Color("8a5f58").lerp(Color("d7b99c"), 0.65 * fold + 0.3 * fine)
			c = c.lerp(Color("efe3cf"), 0.55 * smoothstep(0.75, 1.0, sin(x * 3.1 + 2.0 * sin(x * 0.5))) * fold)
			return c.lerp(Color("5a4050"), 0.7 * smoothstep(0.35, 0.05, fold)).lerp(Color("9a7a72"), 0.25 * sin(p.y * 8.0)), false, true)
	# Folds face into the cave.
	var start := m.normals.size() - (columns + 1) * 16
	var sum := Vector3.ZERO
	for i in range(start, m.normals.size()):
		sum += m.normals[i]
	if sum.dot(out) < 0.0:
		for i in range(start, m.normals.size()):
			m.normals[i] = -m.normals[i]


static func _stump(m: MeshKit, at: Vector3, high: float, wide: float) -> void:
	var o := at.x * 5.0
	m.surf(9, 8, func(u: float, v: float) -> Vector3:
		var r := wide * (0.30 + 0.70 * pow(1.0 - v, 1.3)) * (1.0 + 0.09 * sin(v * 26.0 + o)) + wide * 0.7 * pow(1.0 - v, 9.0)
		if v == 1.0:
			r = 0.0
		return at + Vector3(cos(u * TAU) * r, high * (v if v < 1.0 else 1.02), sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("a8867a").lerp(Color("f0e4d0"), 0.35 * float(sin(v * 26.0 + o) > 0.1) + 0.45 * v), true)


static func _column(m: MeshKit, at: Vector3, wide: float) -> void:
	m.surf(14, 13, func(u: float, v: float) -> Vector3:
		var w := absf(v * 2.0 - 1.0)
		var r := wide * (0.62 + 1.5 * pow(w, 4.0)) * (1.0 + 0.10 * absf(sin(u * TAU * 3.5)) + 0.05 * sin(v * 40.0))
		return at + Vector3(cos(u * TAU) * r, v * 4.0, sin(u * TAU) * r),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("9a766c").lerp(Color("eadbc6"), 0.5 * absf(sin(u * TAU * 3.5)) + 0.3 * float(sin(v * 40.0) > 0.2)), true)


## Six-sided points of glass standing out of one foot, the longest in the middle.
static func crystals(m: MeshKit, at: Vector3, up: Vector3, size: float, c: Color, count: int) -> void:
	up = up.normalized()
	var x := up.cross(Vector3(0.2, 0, 1)).normalized()
	var z := x.cross(up)
	for i in count:
		var a := i * 2.4 + size
		var r := 0.0 if i == 0 else 0.10 + 0.05 * sqrt(float(i))
		var way := (up + (x * cos(a) + z * sin(a)) * (0.0 if i == 0 else 0.42 + 0.07 * i)).normalized()
		var long := size * (1.0 if i == 0 else m.rng.randf_range(0.42, 0.78))
		_point(m, at + (x * cos(a) + z * sin(a)) * r * size, way, long, size * (0.125 if i == 0 else m.rng.randf_range(0.065, 0.10)), m.vary(c, 0.05))


static func _point(m: MeshKit, at: Vector3, way: Vector3, long: float, wide: float, c: Color) -> void:
	var x := way.cross(Vector3(0.3, 0.1, 1)).normalized()
	var z := x.cross(way)
	var turn := m.rng.randf()
	var tip := at + way * long + x * wide * 0.25
	m.glow = 1.0
	for i in 6:
		var a := (x * cos((i + turn) * TAU / 6.0) + z * sin((i + turn) * TAU / 6.0)) * wide
		var b := (x * cos((i + 1.0 + turn) * TAU / 6.0) + z * sin((i + 1.0 + turn) * TAU / 6.0)) * wide
		var high := long * (0.74 + 0.05 * sin(i * 2.0))
		var k := m.points.size()
		m.quad(at + a * 0.75, at + b * 0.75, at + way * high + b, at + way * high + a, c.darkened(0.30), at + way * long * 0.4)
		m.colors[k + 2] = c.lightened(0.08)
		m.colors[k + 3] = c.lightened(0.08)
		k = m.points.size()
		m.quad(at + way * high + a, at + way * high + b, tip, tip, c.lightened(0.10), at + way * long * 0.4)
		m.colors[k + 2] = c.lightened(0.5)
		m.colors[k + 3] = c.lightened(0.5)
	m.glow = 0.0


## A pale raised edge round the pool, as still water leaves it. It follows the edge of the ground in short pieces.
static func _rimstone(m: MeshKit) -> void:
	var step := 0.25
	var level := 0.32
	var high := {}
	for j in 32:
		for i in 46:
			high[Vector2i(i, j)] = Ground.height("sounding_caves", -5.0 + i * step, -7.4 + j * step) - level
	for j in 31:
		for i in 45:
			var at := Vector2i(i, j)
			for three: Array in [[at, at + Vector2i(1, 0), at + Vector2i(1, 1)], [at, at + Vector2i(1, 1), at + Vector2i(0, 1)]]:
				var ends: Array[Vector2] = []
				for k in 3:
					var a: Vector2i = three[k]
					var b: Vector2i = three[(k + 1) % 3]
					if (high[a] < 0.0) != (high[b] < 0.0):
						ends.append(Vector2(-5.0, -7.4) + Vector2(a).lerp(Vector2(b), high[a] / (high[a] - high[b])) * step)
				if ends.size() < 2 or ends[0].distance_to(ends[1]) < 0.01:
					continue
				if (ends[1] - ends[0]).cross(_up_slope(ends[0].lerp(ends[1], 0.5))) > 0.0:
					ends.reverse()
				var out: Array[Vector2] = [_up_slope(ends[0]), _up_slope(ends[1])]
				m.surf(1, 4, func(u: float, v: float) -> Vector3:
					var k := roundi(u)
					var q: Vector2 = ends[k] + out[k] * [-0.10, -0.09, -0.02, 0.06, 0.13][roundi(v * 4.0)]
					return Vector3(q.x, 0.585 + [-0.33, 0.01, 0.075, 0.06, -0.01][roundi(v * 4.0)], q.y),
					func(_u: float, v: float, p: Vector3) -> Color: return Color("7d6668").lerp(Color("bfa796"), smoothstep(0.1, 0.5, v) * (0.8 + 0.2 * sin(p.x * 9.0 + p.z * 7.0))), false, false)


static func _up_slope(p: Vector2) -> Vector2:
	var way := Vector2.ZERO
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		way += d * minf(Ground.height("sounding_caves", p.x + d.x * 0.3, p.y + d.y * 0.3), 0.6)
	return way.normalized()


## A stone that rings, standing on its own middle: tall, smooth and banded, with a pale patch where it has been knocked.
static func ringing_stone(m: MeshKit, size: float) -> void:
	m.stuff = "stone"
	m.keep_shape = true
	m.surf(18, 24, func(u: float, w: float) -> Vector3:
		var a := u * TAU
		var v := 1.0 - pow(1.0 - w, 1.6)  # Closer rows where the top rounds over.
		var y := v * 1.36 * size
		var r := size * (0.30 + 0.055 * sin(v * PI * 0.9 + 0.3) - 0.10 * v) * sqrt(maxf(0.0, 1.0 - pow(smoothstep(0.62, 1.0, v), 2.6))) * (0.9 + 0.1 * smoothstep(0.0, 0.08, v))
		return Vector3(cos(a) * r + 0.05 * size * sin(v * 2.4), y - 0.04, sin(a) * r * 0.78),
		func(u: float, _v: float, p: Vector3) -> Color:
			var high := p.y / size + 0.05 * sin(u * TAU + 1.0) + 0.02 * sin(u * TAU * 3.0)
			var c := Color("6a7078").lerp(Color("aab0ac"), smoothstep(0.1, 1.2, high) * 0.7 + 0.3 * smoothstep(-0.2, 0.6, _n(p.x * 4.0, p.y * 1.5, p.z * 4.0)))
			for at: Array in [[0.30, 0.020], [0.42, 0.045], [1.05, 0.028], [1.13, 0.020]]:
				c = c.lerp(Color("eceadc"), smoothstep(at[1] + 0.012, at[1] - 0.012, absf(high - at[0])))
			return c.lerp(Color("f7efdc"), smoothstep(0.17, 0.13, p.distance_to(Vector3(0.05, 0.78, 0.23) * size) / size)).lerp(Color("4d5568"), 0.6 * smoothstep(0.12, 0.0, high)), true)
	m.stuff = ""


## A silk thread with drops of light on it, hanging from the origin. One metre long before it is scaled.
static func glow_worm() -> ArrayMesh:
	var m := MeshKit.new(4)
	m.keep_shape = true
	for turn in 2:
		var side := Vector3(0.004, 0, 0) if turn == 0 else Vector3(0, 0, 0.004)
		m.quad(-side, side, side - Vector3(0, 0.6, 0), -side - Vector3(0, 0.6, 0), Color("4a8f98"), Vector3(5, 5, 5))
	for k in 4:
		m.ball(Vector3(0, -0.02 - 0.19 * k, 0), Vector3(1, 1.5, 1) * [0.034, 0.013, 0.016, 0.022][k], Color.WHITE, 5 if k == 0 else 3, 3 if k == 0 else 2)
	return m.mesh()


# --- Outside ------------------------------------------------------------------------------------------------------


## A low outcrop in the same layers, about `at` on the ground.
static func outcrop(m: MeshKit, at: Vector3, half: Vector2, high: float, turn: float) -> void:
	m.stuff = "rock"
	m.glow = MATT
	var o := at.x * 0.7 + at.z
	var steps := maxi(2, roundi(high / 0.62))
	var rows := steps * 5
	var basis := Basis(Vector3.UP, turn)
	var columns := clampi(int((half.x + half.y) * 3.0), 10, 16)
	m.surf(columns, rows + 2, func(u: float, v: float) -> Vector3:
		var row := roundi(v * (rows + 2))
		var a := u * TAU
		var corner := pow(pow(absf(cos(a)), 3.4) + pow(absf(sin(a)), 3.4), -1.0 / 3.4)
		var layer := mini(row / 5, steps - 1)
		var k := row - layer * 5 if row < rows else 4
		var shrink := 1.0 - 0.52 * pow(float(layer) / steps, 1.3)
		var far: float = shrink + 0.16 * _n(cos(a) * 3.0 + o, layer * 9.0, sin(a) * 3.0) + [-0.10, -0.06, 0.05, 0.06, -0.02][k]
		var y: float = (layer + [0.0, 0.18, 0.26, 0.82, 1.0][k]) * high / steps
		if row > rows:
			far *= [0.55, 0.0][mini(row - rows - 1, 1)]
			y += 0.06
		var p := basis * Vector3(cos(a) * corner * half.x * far, 0, sin(a) * corner * half.y * far)
		return at + p + Vector3(0, y - 0.25 + 0.05 * _n(p.x * 2.0, o, p.z * 2.0), 0),
		func(_u: float, v: float, p: Vector3) -> Color:
			var row := roundi(v * (rows + 2))
			if row > rows - 1:
				return turf(p) if high > 1.3 else stone(p, 3)
			var k := row % 5
			return stone(p, 7 if k < 2 else row / 5 + int(absf(o)) % 4), true)
	m.glow = 0.0
	m.stuff = ""
