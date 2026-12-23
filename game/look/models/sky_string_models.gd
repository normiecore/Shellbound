class_name SkyStringModels
extends RefCounted
## A string that goes up from Grass Shoulder into a cloud, the cloud, what is above it, and what the string is tied to.
## All of it in metres. Things stand on their foot at the middle and look along +z.

const CORD := Color("ead9b0")
const WHITE := Color("fffaf2")
const UNDER := Color("c9c4da")
const BRICK := Color("d9694a")
const GLAZE := Color("6fa3ab")
const CREAM := Color("fff1d6")
const GOLD := Color("f2c14e")
const PLUM := Color("8a5a86")
const INK := Color("231f2a")
const WOOD := Color("a57a52")
const APART := 3.2  ## Between one bow on the string and the next.
const BOWS := 14
const LIT := 0.95

static var _made := {}


static func piece(id: String) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		m.keep_shape = true
		_draw(m, id)
		_made[id] = m.mesh()
	return _made[id]


static func _draw(m: MeshKit, id: String) -> void:
	match id:
		"anchor": _anchor(m)
		"string": m.surf(6, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.021, v, sin(u * TAU) * 0.021), CORD, true)
		"bows": _bows(m)
		"cloud": _cloud(m)
		"floor": _floor(m)
		"puff":
			_soft(m)
			m.ball(Vector3.ZERO, 1.0, _pale, 14, 10, 0.05)
		"kite": _kite(m)
		"tail": _tail(m)
		"kettle": _kettle(m)
		"line": _line(m)
		"sock0", "sock1", "sock2", "sheet": _washing(m, id)
		"bed": _bed(m)
		"cover": _cover(m)
		"foot": _foot(m)
		"star": _star(m)
		"tower": _tower(m)
		"lamp": _lamp(m)
		"beam": _beam(m)
		"pane0", "pane1", "pane2":
			m.glow = LIT
			var i := int(id.right(1))
			var y: float = [0.95, 1.65, 2.35][i]
			var a: float = [0.0, 0.7, -0.5][i]
			m.box(Vector3(sin(a), 0, cos(a)) * (_wide(y) + 0.01) + Vector3(0, y, 0), Vector3(0.20, 0.26, 0.05), Color("ffc65a"), Vector3(0, a, 0), 0.0)
		"frog": _frog(m)
		"frog_arm": _frog_arm(m)
		"frog_cap": _frog_cap(m)


# --- Clouds -----------------------------------------------------------------------------------------------------------


static func _soft(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = -1.75


static func _pale(_u: float, v: float, _p: Vector3) -> Color:
	return WHITE.lerp(UNDER, smoothstep(0.45, 0.95, v))


## The one the string goes up into, seen from below and from far away. 0 is where the string comes in.
static func _cloud(m: MeshKit) -> void:
	_soft(m)
	for each: Array in [[0, 3.2, 0, 4.6], [5.0, 2.8, 1.0, 3.6], [-5.2, 2.9, -0.6, 3.8], [1.4, 2.6, 4.0, 3.2], [-1.8, 2.8, -4.2, 3.4], [9.0, 2.2, 0.2, 2.4], [-9.4, 2.3, 0.4, 2.6],
			[3.4, 5.4, -1.2, 3.2], [-2.6, 5.8, 0.6, 3.4], [-12.4, 1.9, 0.2, 1.5], [12.0, 1.8, 0.8, 1.4]]:
		m.ball(Vector3(each[0], each[1], each[2]), Vector3(each[3], each[3] * 0.80, each[3]), _pale, 20, 12, 0.03)


## The top of the clouds from one end of the sky to the other. The middle is clear, for whatever is there. 0 is its top.
static func _floor(m: MeshKit) -> void:
	_soft(m)
	m.surf(40, 3, func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU), 0, sin(u * TAU)) * (0.01 + v * 260.0) + Vector3(0, -1.6, 0), WHITE.lerp(UNDER, 0.55), true)
	var rng := m.rng
	for i in 120:
		var k := float(i) / 120.0
		var far := 1.2 + 170.0 * pow(k, 2.2)
		var a := i * 2.399963
		var r := (1.5 + far * 0.105) * rng.randf_range(0.75, 1.25)
		var flat := smoothstep(16.0, 5.0, far)  # Low where things stand, and heaped up behind.
		var top := lerpf(0.4 + far * 0.035 * rng.randf(), -0.05 - 0.22 * rng.randf(), flat)
		var high := r * lerpf(0.86, 0.62, flat)
		var at := Vector3(cos(a) * far, top - high, sin(a) * far)
		var near := far < 45.0
		m.ball(at, Vector3(r, high, r), _pale, 18 if near else 12, 11 if near else 8, 0.02)
		if far < 5.0:
			continue
		for n in (3 if near else 2):  # Smaller ones sit on it.
			var b := rng.randf() * TAU
			var small := r * rng.randf_range(0.34, 0.56) * lerpf(1.0, 0.7, flat)
			m.ball(at + Vector3(cos(b) * r * 0.62, high * rng.randf_range(0.45, 0.75), sin(b) * r * 0.62), Vector3(small, small * 0.9, small), _pale, 12 if near else 9, 8 if near else 6, 0.02)


# --- The string -------------------------------------------------------------------------------------------------------


## A stone with a ring in it, and the end of the string wound round and round. A few flat stones keep it company.
static func _anchor(m: MeshKit) -> void:
	m.stuff = "rock"
	m.glow = -1.75
	m.ball(Vector3(0, 0.12, 0), Vector3(0.36, 0.30, 0.32), Color("9c938c"), 14, 10, 0.06)
	m.ball(Vector3(0.34, 0.04, 0.24), Vector3(0.17, 0.12, 0.15), Color("b3a596"), 10, 7, 0.06)
	m.ball(Vector3(-0.32, 0.04, 0.22), Vector3(0.14, 0.10, 0.16), Color("8a8480"), 10, 7, 0.06)
	m.glow = 0.0
	m.stuff = "iron"
	var ring := []
	for i in 9:
		var a := i * TAU / 8.0
		ring.append(Vector3(cos(a) * 0.11, 0.50 + sin(a) * 0.11, 0))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.022), Color("7d5a48"), 7, 18)
	m.stuff = "rope"
	for i in 4:
		var turn := []
		for k in 9:
			var a := k * TAU / 8.0 + i
			turn.append(Vector3(cos(a) * 0.35, 0.10 + i * 0.045 + 0.012 * sin(a * 2.0 + i), sin(a) * 0.31))
		m.tube(turn, turn.map(func(_p: Vector3) -> float: return 0.026), CORD, 6, 20)


## Bows of cloth tied into the string, APART metres from each other, in two colours by turns.
static func _bows(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in BOWS:
		var c: Color = [BRICK, GLAZE][i % 2]
		var at := Vector3(0, i * APART, 0)
		for s: float in [-1.0, 1.0]:
			m.ball(at + Vector3(s * 0.12, 0.02, 0), Vector3(0.115, 0.075, 0.045), c, 9, 6)
			m.tube([at, at + Vector3(s * 0.06, -0.13, 0.02), at + Vector3(s * 0.10, -0.27, 0.0)], [0.030, 0.034, 0.040], c.darkened(0.08), 6, 5)
		m.ball(at, Vector3(0.045, 0.05, 0.05), c.lightened(0.12), 8, 6)


# --- What it is tied to -----------------------------------------------------------------------------------------------


## A big patched kite. The string is tied at the cross in the middle.
static func _kite(m: MeshKit) -> void:
	m.stuff = "cloth"
	var top := Vector3(0, 1.25, 0)
	var low := Vector3(0, -1.55, 0)
	var left := Vector3(-0.98, 0.30, -0.16)
	var right := Vector3(0.98, 0.30, -0.16)
	var mid := Vector3(0, 0.30, 0.10)
	for each: Array in [[top, left, BRICK], [left, low, CREAM], [low, right, GLAZE], [right, top, GOLD]]:
		var a: Vector3 = each[0]
		var b: Vector3 = each[1]
		m.surf(6, 6, func(u: float, v: float) -> Vector3:
			var p := mid.lerp(a.lerp(b, u), v)
			return p + Vector3(0, 0, -0.10 * sin(v * PI) * sin(u * PI)), each[2])
	m.stuff = "wood"
	m.tube([top, Vector3(0, 0.30, 0.0), low], [0.03, 0.03, 0.03], WOOD, 6, 8)
	m.tube([left, Vector3(0, 0.30, -0.02), right], [0.03, 0.03, 0.03], WOOD, 6, 8)
	# Two eyes and a mouth, in brushed ink.
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.26, 0.52, 0.06), Vector3(0.07, 0.10, 0.03), INK, 9, 6)
	m.tube([Vector3(-0.20, 0.10, 0.10), Vector3(0, 0.0, 0.12), Vector3(0.20, 0.10, 0.10)], [0.025, 0.03, 0.025], INK, 6, 8)


## One bow of its tail.
static func _tail(m: MeshKit) -> void:
	m.stuff = "cloth"
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.15, 0, 0), Vector3(0.15, 0.09, 0.05), PLUM, 9, 6)
	m.ball(Vector3.ZERO, 0.06, GOLD, 8, 6)


## A kettle as large as a bath, sitting in the cloud it has made.
static func _kettle(m: MeshKit) -> void:
	m.stuff = "thrown"
	m.surf(36, 20, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := v * 1.55
		var r := 1.05 * sqrt(maxf(0.0, 1.0 - pow(absf(y - 0.62) / 0.98, 2.4)))
		return Vector3(cos(a) * r, y, sin(a) * r),
		func(_u: float, _v: float, p: Vector3) -> Color:
			if absf(p.y - 0.98) < 0.07:
				return CREAM
			return GLAZE.darkened(0.12) if p.y > 0.55 + 0.07 * sin(atan2(p.z, p.x) * 8.0) else BRICK, true)
	m.ball(Vector3(0, 1.50, 0), Vector3(0.50, 0.13, 0.50), CREAM, 20, 8)
	m.ball(Vector3(0, 1.70, 0), 0.13, BRICK, 12, 8)
	m.tube([Vector3(0.80, 0.55, 0), Vector3(1.30, 0.75, 0), Vector3(1.45, 1.20, 0), Vector3(1.78, 1.52, 0)], [0.24, 0.19, 0.14, 0.12], GLAZE.darkened(0.12), 12, 14)
	m.stuff = "wood"
	m.tube([Vector3(-0.62, 1.30, 0), Vector3(-0.60, 2.10, 0), Vector3(0, 2.42, 0), Vector3(0.60, 2.10, 0), Vector3(0.62, 1.30, 0)], [0.05, 0.06, 0.085, 0.06, 0.05], WOOD, 9, 20)


## Two poles stuck in the cloud, and a line.
static func _line(m: MeshKit) -> void:
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 1.95, -0.5, 0), Vector3(s * 2.0, 2.5, 0)], [0.07, 0.055], WOOD, 8, 3)
		m.ball(Vector3(s * 2.0, 2.53, 0), 0.09, BRICK, 9, 7)
	m.stuff = "rope"
	m.tube([Vector3(-2.0, 2.36, 0), Vector3(0, 2.22, 0), Vector3(2.0, 2.36, 0)], [0.018, 0.018, 0.018], CORD, 5, 12)


## Hung from the line at 0. A sock has stripes, and the sheet has a cloud's edge.
static func _washing(m: MeshKit, id: String) -> void:
	m.stuff = "wood"
	for s: float in ([-0.42, 0.42] if id == "sheet" else [0.0]):
		m.box(Vector3(s, 0.02, 0), Vector3(0.05, 0.15, 0.07), Color("d6b483"))
	m.stuff = "cloth"
	if id == "sheet":
		m.surf(14, 8, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 1.15
			return Vector3(x, -v * (1.15 + 0.06 * absf(sin(u * PI * 4.0))), 0.06 * sin(u * 13.0) * v),
			func(u: float, v: float, _p: Vector3) -> Color: return GLAZE if v > 0.80 and v < 0.90 else CREAM.darkened(0.04 * sin(u * 13.0)))
		return
	var i := int(id.right(1))
	var c: Color = [BRICK, PLUM, GLAZE][i]
	m.tube([Vector3(0, 0.0, 0), Vector3(0, -0.30, 0), Vector3(0, -0.56, 0), Vector3(0.12, -0.72, 0), Vector3(0.34, -0.74, 0)], [0.11, 0.105, 0.11, 0.125, 0.085],
			func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if fposmod(v * 5.5, 1.0) < 0.38 or v > 0.88 else c, 10, 22)


## An iron bed with a lamp on its post. Whoever sleeps in it is well under the covers.
static func _bed(m: MeshKit) -> void:
	m.stuff = "iron"
	var iron := Color("51606b")
	for z: float in [-1.45, 1.45]:
		var high := 1.55 if z < 0.0 else 1.05
		m.tube([Vector3(-0.85, -0.2, z), Vector3(-0.85, high * 0.8, z), Vector3(-0.45, high, z), Vector3(0.45, high, z), Vector3(0.85, high * 0.8, z), Vector3(0.85, -0.2, z)],
				[0.05, 0.05, 0.05, 0.05, 0.05, 0.05], iron, 8, 24)
		for x: float in [-0.45, 0.0, 0.45]:
			m.stick(Vector3(x, 0.45, z), Vector3(x, high, z), 0.028, iron)
		for x: float in [-0.85, 0.85]:
			m.ball(Vector3(x, high * 0.84, z), 0.10, GOLD, 10, 8)
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.80, 0.42, 0), Vector3(0.08, 0.14, 2.85), WOOD)
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.55, 0), Vector3(0.80, 0.20, 1.42), CREAM, 18, 9)
	m.ball(Vector3(0, 0.80, -1.02), Vector3(0.58, 0.17, 0.32), WHITE, 16, 9, 0.03)
	# The top of a nightcap on the pillow, and an ear.
	m.ball(Vector3(0.02, 0.97, -0.92), Vector3(0.24, 0.20, 0.22), PLUM, 14, 9)
	m.tube([Vector3(0.04, 1.06, -0.98), Vector3(0.22, 1.20, -1.05), Vector3(0.46, 1.02, -1.04)], [0.17, 0.10, 0.04], PLUM, 9, 10)
	m.ball(Vector3(0.49, 0.95, -1.04), 0.08, CREAM, 9, 7)


## The blanket and the hill of somebody under it. 0 is the bed's own middle.
static func _cover(m: MeshKit) -> void:
	m.stuff = "cloth"
	var squares := [BRICK, CREAM, GLAZE, GOLD, PLUM]
	m.surf(24, 30, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var z := lerpf(-0.78, 1.42, v)
		var hill := exp(-x * x * 5.0) * (0.42 * exp(-pow((z + 0.20) * 1.6, 2.0)) + 0.24 * exp(-pow((z - 0.75) * 2.0, 2.0)) + 0.10)
		var side := maxf(0.0, absf(x) - 0.82)
		return Vector3(clampf(x, -0.86, 0.86) + signf(x) * side * 0.15, 0.76 + hill - side * 2.4, z),
		func(u: float, v: float, _p: Vector3) -> Color:
			if v < 0.07:
				return WHITE
			return squares[(int(u * 5.99) * 2 + int(v * 6.99)) % 5])


## What comes out from under it.
static func _foot(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.tube([Vector3(0, 0, -0.35), Vector3(0, 0.0, 0.0), Vector3(0, 0.05, 0.12), Vector3(0, 0.30, 0.16)], [0.10, 0.10, 0.11, 0.075],
			func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if fposmod(v * 6.0, 1.0) < 0.4 else BRICK, 10, 18)


static func _star(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = 0.50
	m.surf(50, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := absf(fposmod(a * 5.0 / TAU + 0.5, 1.0) - 0.5) * 2.0
		var r := lerpf(0.98, 0.46, pow(k, 0.85))
		var b := (v - 0.5) * PI
		return Vector3(sin(a) * r * cos(b), cos(a) * r * cos(b), sin(b) * 0.30 * (1.0 - 0.35 * k)),
		func(_u: float, _v: float, p: Vector3) -> Color: return Color("ffe9a8").lerp(Color("ffc44d"), smoothstep(0.35, 0.95, Vector2(p.x, p.y).length())), true)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:  # Fast asleep, both of them.
		m.tube([Vector3(s * 0.28, 0.06, 0.24), Vector3(s * 0.18, 0.0, 0.29), Vector3(s * 0.08, 0.06, 0.29)], [0.018, 0.024, 0.018], INK, 6, 8)


static func _wide(y: float) -> float:
	return lerpf(0.78, 0.46, clampf(y / 3.0, 0.0, 1.0))


## A lighthouse no taller than a tree, on a cloud of its own.
static func _tower(m: MeshKit) -> void:
	m.stuff = "thrown"
	m.surf(28, 24, func(u: float, v: float) -> Vector3:
		var y := v * 3.0 - 0.2
		return Vector3(cos(u * TAU) * _wide(y), y, sin(u * TAU) * _wide(y)),
		func(u: float, v: float, _p: Vector3) -> Color: return CREAM if fposmod(v * 3.0, 1.0) < 0.5 else BRICK, true)
	m.stuff = "wood"
	m.surf(24, 4, func(u: float, v: float) -> Vector3:
		var p: Vector2 = [Vector2(0.44, 2.72), Vector2(0.74, 2.80), Vector2(0.76, 2.86), Vector2(0.72, 2.90), Vector2(0.0, 2.90)][roundi(v * 4.0)]
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), WOOD, true)
	for i in 10:
		var a := i * TAU / 10.0
		m.stick(Vector3(cos(a) * 0.70, 2.88, sin(a) * 0.70), Vector3(cos(a) * 0.70, 3.16, sin(a) * 0.70), 0.018, CREAM)
	var rail := []
	for i in 13:
		rail.append(Vector3(cos(i * TAU / 12.0) * 0.70, 3.16, sin(i * TAU / 12.0) * 0.70))
	m.tube(rail, rail.map(func(_p: Vector3) -> float: return 0.022), CREAM, 6, 26)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		m.stick(Vector3(cos(a) * 0.36, 2.88, sin(a) * 0.36), Vector3(cos(a) * 0.36, 3.55, sin(a) * 0.36), 0.025, Color("51606b"))
	m.stuff = "thrown"
	m.surf(22, 7, func(u: float, v: float) -> Vector3:
		var r := 0.52 * cos(v * PI * 0.5)
		return Vector3(cos(u * TAU) * r, 3.52 + 0.46 * sin(v * PI * 0.5), sin(u * TAU) * r), GLAZE.darkened(0.15), true)
	m.ball(Vector3(0, 4.03, 0), 0.08, GOLD, 9, 7)
	m.stuff = "wood"
	m.box(Vector3(0, 0.38, _wide(0.3) - 0.03), Vector3(0.42, 0.80, 0.10), GLAZE.darkened(0.25))
	m.ball(Vector3(0.12, 0.38, _wide(0.3) + 0.04), 0.03, GOLD, 7, 5)


static func _lamp(m: MeshKit) -> void:
	m.glow = 1.0
	m.ball(Vector3.ZERO, Vector3(0.22, 0.26, 0.22), Color("ffe08a"), 14, 10)


## Light with an edge to it, both ways from the lamp.
static func _beam(m: MeshKit) -> void:
	m.glow = 0.9
	for s: float in [-1.0, 1.0]:
		m.surf(4, 1, func(u: float, v: float) -> Vector3:
			var a := u * TAU + PI * 0.25
			var r := lerpf(0.10, 0.62, v)
			return Vector3(cos(a) * r, sin(a) * r * 0.8, s * (0.2 + v * 9.0)), Color("ffe9a8"), true)


## Somebody on a stool with a fishing rod. A frog, by the look of it.
static func _frog(m: MeshKit) -> void:
	var green := Color("7fa85a")
	m.stuff = "wood"
	m.surf(18, 4, func(u: float, v: float) -> Vector3:
		var p: Vector2 = [Vector2(0.0, 0.52), Vector2(0.44, 0.52), Vector2(0.46, 0.46), Vector2(0.42, 0.42), Vector2(0.0, 0.42)][roundi(v * 4.0)]
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), WOOD, true)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.stick(Vector3(cos(a) * 0.28, 0.45, sin(a) * 0.28), Vector3(cos(a) * 0.44, -0.25, sin(a) * 0.44), 0.045, WOOD)
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.98, 0), Vector3(0.46, 0.54, 0.40), func(_u: float, _v: float, p: Vector3) -> Color: return CREAM if fposmod(p.y * 5.0, 1.0) < 0.45 else GLAZE, 20, 14)
	m.stuff = "smooth"
	m.glow = -2.5
	m.ball(Vector3(0, 1.66, 0.06), Vector3(0.52, 0.38, 0.42), func(_u: float, _v: float, p: Vector3) -> Color: return green.lerp(Color("e9ecb8"), smoothstep(1.60, 1.46, p.y) * smoothstep(-0.1, 0.2, p.z)), 22, 14)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.27, 1.98, 0.20), 0.17, green, 14, 10)
		m.ball(Vector3(s * 0.28, 2.00, 0.30), Vector3(0.11, 0.115, 0.08), INK, 12, 8)
		m.ball(Vector3(s * 0.28 + 0.035, 2.05, 0.375), 0.028, Color(1.35, 1.35, 1.3), 7, 5)
		m.tube([Vector3(s * 0.22, 0.62, 0.20), Vector3(s * 0.36, 0.60, 0.56), Vector3(s * 0.36, 0.22, 0.62)], [0.17, 0.14, 0.09], green, 10, 10)
		m.ball(Vector3(s * 0.37, 0.14, 0.74), Vector3(0.13, 0.06, 0.20), green, 10, 7)
	m.tube([Vector3(-0.34, 1.60, 0.40), Vector3(0, 1.50, 0.51), Vector3(0.34, 1.60, 0.40)], [0.016, 0.020, 0.016], INK, 6, 10)
	m.glow = 0.0


## Its arm from the shoulder at 0, down to the front.
static func _frog_arm(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.tube([Vector3.ZERO, Vector3(0, -0.20, 0.16), Vector3(0, -0.22, 0.42)], [0.12, 0.11, 0.10], GLAZE, 10, 9)
	m.glow = -2.5
	m.ball(Vector3(0, -0.22, 0.50), Vector3(0.10, 0.09, 0.12), Color("7fa85a"), 10, 7)
	m.glow = 0.0


static func _frog_cap(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var p: Vector2 = [Vector2(0.56, 0.0), Vector2(0.60, 0.04), Vector2(0.32, 0.08), Vector2(0.28, 0.26), Vector2(0.18, 0.34), Vector2(0.0, 0.35)][roundi(v * 5.0)]
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), Color("e0b35c"), true)
	m.tube([Vector3(0.30, 0.11, 0), Vector3(0, 0.11, 0.30), Vector3(-0.30, 0.11, 0), Vector3(0, 0.11, -0.30), Vector3(0.30, 0.11, 0)], [0.03, 0.03, 0.03, 0.03, 0.03], BRICK, 6, 18)


const PIECES := ["anchor", "string", "bows", "cloud", "floor", "puff", "kite", "tail", "kettle", "line", "sock0", "sock1", "sock2", "sheet", "bed", "cover", "foot", "star",
	"tower", "lamp", "beam", "pane0", "pane1", "pane2", "frog", "frog_arm", "frog_cap"]


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	for id: String in PIECES:
		piece(id)
