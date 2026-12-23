extends RefCounted
## Blue-tongued skinks: a long smooth sausage of a lizard on very small legs, with a broad blue tongue. The shingleback is one
## of them too, with scales like a pine cone and a tail that could be a second head.

const KINDS := [
	{"id": "eastern", "name": "Eastern", "back": "a49e91", "band": "54443b", "side": "8b7768", "belly": "d6cdb9", "head": "a89f8d", "leg": "8d8578", "hind": "8d8578", "eye": "6e5442"},
	{"id": "shingleback", "name": "Shingleback", "back": "4b382d", "band": "d5c096", "side": "5a4435", "belly": "cfbf9d", "head": "66544a", "leg": "5a4536", "hind": "4f3c30", "eye": "5e4238"},
	{"id": "blotched", "name": "Blotched", "back": "2f2b2f", "band": "cdab8c", "side": "2f2b2f", "belly": "a39a8c", "head": "7d7065", "leg": "39343a", "hind": "39343a", "eye": "6e5442"},
	{"id": "northern", "name": "Northern", "back": "a08a6a", "band": "604838", "side": "b87e5a", "belly": "e6d6b2", "head": "a8967a", "leg": "e2d3b2", "hind": "8a6646", "eye": "6e4c40"},
]
const ABOUT := {"size": 0.42, "coat": "scale", "speed": 0.22, "stride": 0.13, "gait": "crawl", "hidden": ["tongue"], "reach": 0.25}
const OFF := Vector3(0.862, 0, 0.232)  ## Where the glaze has no specks. See _clean().
const LONG := [
	[0.2020, 0.0265, 0.0010, 0.0008, 0.0008], [0.2000, 0.0265, 0.0090, 0.0062, 0.0058], [0.1930, 0.0275, 0.0165, 0.0110, 0.0092],
	[0.1780, 0.0295, 0.0235, 0.0160, 0.0125], [0.1560, 0.0320, 0.0305, 0.0195, 0.0160], [0.1350, 0.0330, 0.0315, 0.0200, 0.0185],
	[0.1130, 0.0320, 0.0275, 0.0195, 0.0200], [0.0800, 0.0320, 0.0350, 0.0235, 0.0245], [0.0350, 0.0335, 0.0445, 0.0275, 0.0275],
	[-0.0150, 0.0335, 0.0465, 0.0285, 0.0280], [-0.0580, 0.0310, 0.0400, 0.0255, 0.0260], [-0.0880, 0.0275, 0.0285, 0.0215, 0.0225],
	[-0.1200, 0.0225, 0.0210, 0.0175, 0.0180], [-0.1650, 0.0165, 0.0145, 0.0130, 0.0130], [-0.2050, 0.0100, 0.0080, 0.0076, 0.0076],
	[-0.2180, 0.0070, 0.0010, 0.0010, 0.0010]]
const LONG_ROWS := [1, 1, 2, 2, 2, 2, 4, 6, 6, 5, 4, 4, 4, 3, 1]
const STUMPY := [
	[0.1920, 0.0290, 0.0010, 0.0008, 0.0008], [0.1895, 0.0290, 0.0110, 0.0075, 0.0070], [0.1800, 0.0305, 0.0210, 0.0140, 0.0110],
	[0.1620, 0.0330, 0.0300, 0.0190, 0.0160], [0.1390, 0.0350, 0.0400, 0.0215, 0.0200], [0.1200, 0.0350, 0.0395, 0.0210, 0.0215],
	[0.0980, 0.0340, 0.0310, 0.0200, 0.0220], [0.0650, 0.0350, 0.0420, 0.0260, 0.0265], [0.0200, 0.0365, 0.0530, 0.0310, 0.0300],
	[-0.0300, 0.0360, 0.0530, 0.0310, 0.0300], [-0.0720, 0.0330, 0.0410, 0.0260, 0.0265], [-0.0960, 0.0300, 0.0300, 0.0215, 0.0230],
	[-0.1200, 0.0285, 0.0320, 0.0205, 0.0220], [-0.1450, 0.0270, 0.0300, 0.0185, 0.0205], [-0.1640, 0.0250, 0.0200, 0.0130, 0.0150],
	[-0.1720, 0.0240, 0.0010, 0.0010, 0.0010]]
const STUMPY_ROWS := [1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 2, 2, 2, 2, 1]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var cone: bool = k.id == "shingleback"
	var shape: Array = STUMPY if cone else LONG
	var back := Color(k.back)
	var band := Color(k.band)
	var side := Color(k.side)
	var belly := Color(k.belly)
	var head := Color(k.head)
	var m := a.kit
	a.joint("body", Vector3(0, 0.030, -0.050))
	a.joint("chest", Vector3(0, 0.032, 0.020), "body")
	a.joint("head", Vector3(0, 0.032, 0.112), "chest")
	var tail_at := [-0.095, -0.132] if cone else [-0.090, -0.125, -0.165]
	for i in tail_at.size():
		a.joint("tail_%d" % (i + 1), Vector3(0, _five(shape, tail_at[i])[1], tail_at[i]), "body" if i == 0 else "tail_%d" % i)
	var line := [["head", 0.112, 0.022], ["chest", 0.020, 0.045], ["body"], ["tail_1", tail_at[0], 0.018], ["tail_2", tail_at[1], 0.018]]
	if not cone:
		line.append(["tail_3", tail_at[2], 0.018])
	_along_joints(a, line)
	_clean(a, OFF, func() -> void:
		_skin(a, shape, STUMPY_ROWS if cone else LONG_ROWS, 12 if cone else 16, func(u: float, _v: float, p: Vector3) -> Color:
			var up := Figure.up_of(u)
			return belly.lerp(_mark(k.id, u, p.z, up, back, band, side, head), smoothstep(-0.72, -0.35, up)), 0.12)
		if cone:
			_scales(a, shape, k))
	# Face.
	a.on("head")
	m.glow = Figure.FACE
	_mouth(a, shape, 0.146, 0.215, 0.215, 0.0013, head.darkened(0.55))
	for s: float in [-1.0, 1.0]:
		m.ball(_on(shape, shape[2][0] + 0.002, 0.5 - s * 0.15), Vector3(0.0017, 0.0015, 0.0019), Figure.DARK, 5, 3)
		m.ball(_on(shape, 0.126, 0.5 - s * 0.245, -0.0006), Vector3(0.0016, 0.0048, 0.0034), head.darkened(0.62), 6, 4)
	m.glow = 0.0
	var eye := _on(shape, 0.1665 if cone else 0.1690, 0.32, -0.0036)
	a.eyes(eye, 0.0062, Color(k.eye), Vector3(0.88, 0.28, 0.38), 0.74)
	# The tongue: broad, flat and very blue.
	a.joint("tongue", Vector3(0, shape[0][1] - 0.0022, 0.176), "head")
	m.glow = Figure.FACE
	var z0 := 0.176
	m.surf(8, 6, func(u: float, v: float) -> Vector3:
		var w := 0.0122 * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, v - 0.55) / 0.45, 2.2))) * lerpf(0.75, 1.0, smoothstep(0.2, 0.6, v))
		return Vector3(sin(u * TAU) * w, shape[0][1] - 0.0022 + cos(u * TAU) * 0.0021 * (1.0 if v < 1.0 else 0.0) - 0.016 * maxf(0.0, v - 0.5) * v - 0.0014 * cos(u * TAU * 2.0) * v, z0 + 0.052 * v),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("3f5fae").lerp(Color("5b78c4"), v), true)
	m.glow = 0.0
	# Legs: short, and hardly there.
	var wide := 1.12 if cone else 1.0
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := 0.076 if front else -0.062
		var f := 1.0 if front else -0.45
		var foot := Vector3(s * 0.053 * wide, 0.0052, z + (0.013 if front else -0.004))
		var toes := []
		for i in 5:
			var turn := (i - 2) * 0.42 + (0.35 if front else 0.75)
			var d := Vector3(s * sin(turn), 0, cos(turn))
			toes.append([foot + d * 0.0035, foot + d * (0.0165 if i != 2 else 0.019) + Vector3(0, -0.0040, 0), 0.0026, 0.62])
		_leg(a, leg, "chest" if front else "body",
				[Vector3(s * 0.026 * wide, 0.027, z), Vector3(s * 0.046 * wide, 0.023, z - 0.006 * f), Vector3(s * 0.051 * wide, 0.011, z + 0.004), foot],
				[0.0125, 0.0100, 0.0070, Vector2(0.0062, 0.0046)], Color(k.leg if front else k.hind), toes, Color("4a4038"))


## The markings above the belly. `up` is 1 along the back and 0 at the sides.
static func _mark(id: String, u: float, z: float, up: float, back: Color, band: Color, side: Color, head: Color) -> Color:
	var on_head := smoothstep(0.108, 0.126, z)
	var wob := 0.10 * sin(u * 31.0 + z * 70.0)
	match id:
		"eastern":  # Wide dark bands across silver grey, a few of them broken, and a dark stripe behind the eye.
			var c := back.lerp(side, 0.55 * smoothstep(0.45, -0.1, up))
			c = c.lerp(band, 0.92 * smoothstep(0.05, 0.40, sin((z + 0.004 * absf(up)) * TAU / 0.0315 + 0.6) + wob))
			c = c.lerp(head, on_head)
			var stripe := smoothstep(0.52, 0.28, absf(up - 0.38)) * smoothstep(0.076, 0.098, z) * smoothstep(0.176, 0.166, z)
			return c.lerp(Color("2a2325"), stripe)
		"blotched":  # Two rows of big blotches that run together over the back, and one more low on each side.
			var a := z * TAU / 0.040 + 1.3 * sin(u * TAU)
			var top := smoothstep(0.25, 0.75, sin(a) - 1.7 * absf(up - 0.70) + 0.25 + 0.25 * sin(z * 53.0 + u * 5.0))
			var low := smoothstep(0.35, 0.75, sin(a + 2.6) - 2.2 * absf(up - 0.08) + 0.35)
			var c := back.lerp(band, maxf(top, low * 0.85))
			return c.lerp(head.darkened(0.12 * smoothstep(0.1, -0.5, up)), on_head)
		"northern":  # Sandy, thin brown bands on top, and orange down both sides.
			var bar := smoothstep(0.35, 0.75, sin(z * TAU / 0.026) + wob * 2.0)
			var c := back.lerp(band, 0.80 * bar)
			c = c.lerp(side.lerp(band, 0.35 * bar), smoothstep(0.55, 0.10, up))
			return c.lerp(head, on_head)
		_:
			return back.darkened(0.25).lerp(head, on_head * 0.7)


## Big scales in rows, each one lying over the next, like the scales of a pine cone.
static func _scales(a: Animal, shape: Array, k: Dictionary) -> void:
	var z := 0.150
	var row := 0
	while z > -0.166:
		var f := _five(shape, z)
		var on_head := z > 0.112
		var step := 0.0135 if on_head else 0.0165
		var count := 7 if on_head else 9
		var from := 0.235
		for j in count + (row % 2):
			var u := lerpf(from, 1.0 - from, (j + 0.5 - 0.5 * (row % 2)) / count)
			var half := (1.0 - 2.0 * from) / count * 0.60
			var n := Vector3(sin(u * TAU) / f[2], Figure.up_of(u) / f[3], 0).normalized()
			var light: float = _patch(a, z, u)
			var c := Color(k.back).lerp(Color(k.band), light)
			if on_head:
				c = Color(k.head).lerp(c, 0.25)
			c = a.kit.vary(c, 0.035)
			var tail_end := maxf(z - step * 0.95, -0.170)
			var ring := [_on(shape, minf(z + step * 0.70, 0.188), u, -0.0012), _on(shape, z - step * 0.10, u + half, -0.0002), _on(shape, tail_end, u, 0.0046), _on(shape, z - step * 0.10, u - half, -0.0002)]
			var mid := _on(shape, z - step * 0.15, u, 0.0050 if not on_head else 0.0030)
			_plate(a, mid, ring, n, c)
		z -= step
		row += 1


static func _patch(a: Animal, z: float, u: float) -> float:
	# Pale patches in rough bands across a dark back, and paler low on the sides.
	var bands := sin(z * TAU / 0.062 + 1.2 + 0.8 * sin(u * 12.0))
	return clampf(smoothstep(0.35, 0.85, bands + 0.25 * a.kit.rng.randf_range(-1, 1)) * 0.85 + 0.10, 0.0, 1.0)


## A raised lozenge: a middle and four corners.
static func _plate(a: Animal, mid: Vector3, ring: Array, n: Vector3, color: Color) -> void:
	var at := a.kit.points.size()
	a.kit._point(mid, n, color.lightened(0.10), 0.0)
	for i in 4:
		var p: Vector3 = ring[i]
		a.kit._point(p, (n * 0.0075 + (p - mid)).normalized(), color.darkened([0.35, 0.22, 0.02, 0.22][i]), 0.0)
	for i in 4:
		var b := 1 + i
		var c := 1 + (i + 1) % 4
		var facing: Vector3 = ((ring[c - 1] as Vector3) - mid).cross((ring[b - 1] as Vector3) - mid)
		if facing.dot(n) > 0.0:
			a.kit.indices.append_array([at, at + b, at + c])
		else:
			a.kit.indices.append_array([at, at + c, at + b])


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Rows itself along, winding, with its belly almost on the ground.
			_crawl(a, a.way / float(ABOUT.stride), clampf(a.pace * 12.0, 0.0, 1.0), 0.17, 0.55, 0.30)
			_lick(a, fposmod(a.clock, 3.4), 0.9)
		"habit":  # Spreads itself flat on the warm stone, then the tongue comes slowly out and goes in again.
			var k := smoothstep(0.0, 1.2, t)
			_flat(a, k)
			_lie(a, 1.0)
			a.breathe("body", 0.02, 0.25)
			var s := fposmod(t, 4.2)
			var out := Animal.during(s, 1.4, 3.5, 0.8)
			a.tilt("head", Vector3(-0.16 * k + 0.06 * out, 0.20 * a.chance(floorf(t / 4.2)) * k, 0))
			_tongue(a, out, 0.10 * sin(t * 3.0))
		"gentle":  # Lays its chin down beside you and tastes the air, twice.
			var k := Animal.during(t, 0.0, 3.6, 0.7)
			_lie(a, 1.0)
			_flat(a, 0.5 * k)
			a.breathe("body", 0.02, 0.25)
			a.tilt("chest", Vector3(0.03 * k, 0, 0))
			a.tilt("head", Vector3(0.09 * k, 0.12 * k, 0.05 * k))
			_tongue(a, maxf(Animal.during(t, 0.9, 1.9, 0.4), Animal.during(t, 2.1, 3.1, 0.4)), 0.0)
		"sleep":
			a.shut = true
			_flat(a, 0.35)
			_lie(a, 1.8)
			a.breathe("body", 0.025, 0.18)
			a.tilt("head", Vector3(0.07, 0.25, 0))
		_:
			_lie(a, 1.0)
			a.breathe("body", 0.016, 0.3)
			a.tilt("head", Vector3(-0.12, 0, 0))
			a.glance("head", 0.38, 3.4, 0.07)
			a.watch("head", 0.8 if what == "wary" else 0.5 * a.ease_, 0.7)
			if what != "wary":
				_lick(a, fposmod(a.clock, 5.3), 0.8)


## Lying in a slack curve, never quite straight.
static func _lie(a: Animal, much: float) -> void:
	a.tilt("body", Vector3(0, -0.10 * much, 0))
	a.tilt("chest", Vector3(0, 0.24 * much, 0))
	a.tilt("head", Vector3(0, 0.08 * much, 0))
	a.curl("tail", Vector3(0, 0.75 * much, 0) * (0.35 if KINDS[a.kind].id == "shingleback" else 1.0))


static func _flat(a: Animal, k: float) -> void:
	var wide := 1.0 + 0.16 * k
	var low := 1.0 - 0.17 * k
	a.swell("body", Vector3(wide, low, 1.0))
	a.slide("body", Vector3(0, -0.0045 * k, 0))
	for each: String in ["head", "tail_1"]:
		a.swell(each, Vector3(1.0 / wide, 1.0 / low, 1.0))


static func _tongue(a: Animal, out: float, wag: float) -> void:
	a.show_part("tongue", out)
	a.tilt("tongue", Vector3(0.10 * out, wag * out, 0))


## One quick taste of the air near the start of a stretch of time.
static func _lick(a: Animal, s: float, long: float) -> void:
	_tongue(a, Animal.during(s, 0.2, 0.2 + long, 0.25), 0.0)


# --- The skin: one surface from nose to tail tip. SHAPE has a row for each place along it: z, height of its middle, half its
# width, and how far it reaches up and down from there. --------------------------------------------------------------


## Draws with the glaze's marks taken from somewhere else in their pattern, `off` away, where there are no big clay specks to
## sit on a small animal like a hole.
static func _clean(a: Animal, off: Vector3, draw: Callable) -> void:
	var was := a.kit
	a.kit = MeshKit.new(7)
	a.kit.glow = was.glow
	a.kit.xf = Transform3D(Basis.IDENTITY, off)
	draw.call()
	var ready := a.kit.mesh()
	a.kit = was
	a.add(ready, Transform3D(Basis.IDENTITY, -off))


static func _five(shape: Array, z: float) -> Array:
	var i := 0
	while i < shape.size() - 2 and z < shape[i + 1][0]:
		i += 1
	var k := clampf((shape[i][0] - z) / (shape[i][0] - shape[i + 1][0]), 0.0, 1.0)
	var out := [z]
	for n in range(1, 5):
		var b: float = shape[i][n]
		var c: float = shape[i + 1][n]
		var before: float = shape[maxi(i - 1, 0)][n]
		var after: float = shape[mini(i + 2, shape.size() - 1)][n]
		out.append(cubic_interpolate(b, c, before, after, k) if n == 1 else maxf(cubic_interpolate(b, c, before, after, k), minf(b, c)))
	return out


## A point on the skin: `u` is 0 along the belly, 0.25 and 0.75 at the sides and 0.5 along the back.
static func _on(shape: Array, z: float, u: float, proud := 0.0) -> Vector3:
	var f := _five(shape, z)
	var up := Figure.up_of(u)
	return Vector3(sin(u * TAU) * (f[2] + proud), f[1] + up * ((f[3] if up > 0.0 else f[4]) + proud), z)


## `each` is how many rows there are between one place and the next. The face is lit up from `face_z` forwards.
static func _skin(a: Animal, shape: Array, each: Array, nu: int, color: Callable, face_z: float) -> void:
	var rows := [shape[0][0]]
	for i in shape.size() - 1:
		for j in int(each[i]):
			rows.append(lerpf(shape[i][0], shape[i + 1][0], (j + 1.0) / each[i]))
	var first := a.kit.points.size()
	a.kit.surf(nu, rows.size() - 1, func(u: float, v: float) -> Vector3: return _on(shape, rows[roundi(v * (rows.size() - 1))], u), color, true)
	for i in range(first, a.kit.points.size()):
		a.kit.extras[i].y = lerpf(-2.001, Figure.FACE, smoothstep(face_z - 0.02, face_z, a.kit.points[i].z - a.kit.xf.origin.z))  # Between 0 and -2 means other things to the glaze.


## What is drawn next bends softly along these joints, named from the front: [name, z where it begins, and how soft that is].
## The one called body is in the middle, so joints before it begin at their back end and those behind it at their front.
static func _along_joints(a: Animal, row: Array) -> void:
	var ids := row.map(func(r: Array) -> int: return a.names[r[0]])
	var ends := row.filter(func(r: Array) -> bool: return r[0] != "body")
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		for i in ends.size():
			var k := smoothstep(ends[i][1] + ends[i][2], ends[i][1] - ends[i][2], p.z)
			if k < 1.0:
				return PackedVector2Array([Vector2(ids[i], 1.0 - k), Vector2(ids[i + 1], k)])
		return PackedVector2Array([Vector2(ids[-1], 1.0)]))


## A leg that comes out sideways: hip, knee, ankle and the ball of the foot, then toes that end in claws.
static func _leg(a: Animal, called: String, from: String, path: Array, thick: Array, skin: Variant, toes: Array, claw: Color) -> void:
	a.joint(called, path[0], from)
	_clean(a, OFF, func() -> void:
		a.loft(path, thick, skin, 6, 5, Vector3.BACK, 0.8)
		for toe: Array in toes:  # [root, tip, thickness, where the claw begins]
			_spike(a, toe[0], toe[1], toe[2], skin if skin is Color else skin.call(0.5, 1.0, path[-1]), claw, toe[3]))


static func _spike(a: Animal, from: Vector3, to: Vector3, thick: float, color: Color, tip: Color, claw := 0.65) -> void:
	var d := (to - from).normalized()
	var s := d.cross(Vector3.UP).normalized()
	var n := s.cross(d)
	a.kit.surf(3, 2, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 2.0)
		var t: float = [0.0, claw, 1.0][i]
		var r: float = thick * [1.0, 0.72, 0.0][i]
		return from.lerp(to, t) + Vector3(0, thick * 0.8 * sin(t * PI), 0) + (s * cos(u * TAU) + n * sin(u * TAU)) * r,
			func(_u: float, v: float, _p: Vector3) -> Color: return color if v < 0.25 else (color.lerp(tip, 0.45) if v < 0.75 else tip), true)


## The line of the mouth, from one corner round the nose to the other, lying on the skin. `rise` lifts the corners.
static func _mouth(a: Animal, shape: Array, corner: float, u_side: float, u_back: float, thick: float, color: Color) -> void:
	var path := []
	for i in 11:
		var x := i / 5.0 - 1.0
		var z := lerpf(corner, shape[0][0] - 0.0006, sqrt(1.0 - x * x))
		var u := lerpf(u_side, u_back, absf(x) * absf(x))
		path.append(_on(shape, z, u if x > 0.0 else 1.0 - u, thick * 0.1))
	a.kit.tube(path, path.map(func(_p: Vector3) -> float: return thick), color, 3, 16)


## Feet that swing round level with the ground, corner to corner, while the body winds between them. `k` counts strides.
static func _crawl(a: Animal, k: float, much: float, wind: float, reach_: float, lift: float) -> void:
	for leg: String in Animal.TROT:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var at := fposmod(k + float(Animal.TROT[leg]), 1.0)
		var down := at < 0.6
		var reach := lerpf(1.0, -1.0, at / 0.6) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (at - 0.6) / 0.4))
		var up := 0.0 if down else sin((at - 0.6) / 0.4 * PI)
		a.tilt(leg, Vector3(0, -s * reach_ * reach * much, s * lift * up * much))
	var c := cos(k * TAU) * wind * much
	a.tilt("body", Vector3(0, c, 0))
	a.tilt("chest", Vector3(0, -2.0 * c, 0))
	a.tilt("neck", Vector3(0, 0.5 * c, 0))
	a.tilt("head", Vector3(0, 0.8 * c, 0))
	for i in range(1, 5):
		a.tilt("tail_%d" % i, Vector3(0, -1.3 * wind * much * cos(k * TAU - i * 0.95), 0))
