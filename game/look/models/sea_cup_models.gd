class_name SeaCupModels
extends RefCounted
## The rod at the edge of the garden, the teacup on its string, and the small lives that are found in it.
## The cup and what is in it are drawn ten times as large as they are, so put them in at SMALL. Anything finer than a
## grain of sand would be lost otherwise. In the cup, 0 is the middle of the water's surface.

const SMALL := 0.1
const WATER := 2.42  ## Height of the water in the cup.
const WIDE := 1.90  ## And how far it reaches from the middle.
const KNOT := 6.4  ## Where the three cords of the sling meet, above the foot of the cup.
const GLAZE := Color("6fa3ab")  ## From the same set as a certain hat.
const CREAM := Color("fff1d6")
const BRICK := Color("d9694a")
const INK := Color("231f2a")
const SHINE := Color(1.35, 1.35, 1.3)
const BAMBOO := Color("c9a860")
const CORD := Color("ead9b0")
const FILL := -2.7  ## For faces and small animals: readable in shade.

## Down the outside from the middle of the foot, over the rim and down inside: distance from the middle, height.
const SHAPE := [Vector2(0.0, 0.16), Vector2(0.85, 0.16), Vector2(0.98, 0.02), Vector2(1.18, 0.0), Vector2(1.27, 0.14), Vector2(1.40, 0.42), Vector2(1.83, 0.98),
	Vector2(2.09, 1.70), Vector2(2.20, 2.40), Vector2(2.29, 2.86), Vector2(2.31, 3.00), Vector2(2.20, 3.09), Vector2(2.05, 3.02), Vector2(1.96, 2.70), Vector2(1.88, 2.30),
	Vector2(1.72, 1.65), Vector2(1.38, 1.05), Vector2(0.85, 0.72), Vector2(0.0, 0.62)]
const RIM := 10.0
## The rod in metres from its foot, bent over by years of the same cup, and where the cup is stood beside it.
const LINE := [Vector3(0.10, -0.30, 0), Vector3(-0.22, 0.45, 0), Vector3(-1.05, 1.28, 0), Vector3(-2.25, 1.80, 0), Vector3(-3.55, 1.72, 0)]
const STAND := Vector3(0.0, 0.05, 0.64)

static var _made := {}


static func _keep(id: String, draw: Callable) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		draw.call(m)
		_made[id] = m.mesh()
	return _made[id]


static func _along(line: Array, t: float) -> Vector2:
	var i := clampi(int(t), 0, line.size() - 2)
	var a: Vector2 = line[i]
	var b: Vector2 = line[i + 1]
	return a.cubic_interpolate(b, line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], t - i)


## How far the wall is from the middle, that deep under the water.
static func wall(deep: float) -> float:
	var y := WATER - deep
	for i in range(12, SHAPE.size() - 1):
		var a: Vector2 = SHAPE[i]
		var b: Vector2 = SHAPE[i + 1]
		if y <= a.y and y >= b.y:
			return lerpf(b.x, a.x, (y - b.y) / (a.y - b.y))
	return 0.0


# --- The rod and the cup ----------------------------------------------------------------------------------------------


## In metres, with its foot at the edge of the grass and its tip out over the sea along -x.
static func rod(line: Array) -> ArrayMesh:
	return _keep("rod", func(m: MeshKit) -> void:
		var count := line.size()
		m.tube(line, range(count).map(func(i: int) -> float: return lerpf(0.062, 0.026, float(i) / (count - 1))),
				func(u: float, v: float, _p: Vector3) -> Color:
					var ring := absf(fposmod(v * 11.0, 1.0) - 0.5)
					return BAMBOO.lerp(Color("8f9a55"), 0.35 + 0.35 * sin(v * 9.0 + u * 3.0)).lerp(Color("7a5a35"), smoothstep(0.42, 0.47, ring)), 9, 44)
		# The joints of the cane stand out a little.
		for i in range(1, 11):
			var t := i / 11.0 * (count - 1)
			var k := mini(int(t), count - 2)
			var a: Vector3 = line[k]
			var b: Vector3 = line[k + 1]
			var before: Vector3 = line[k - 1] if k > 0 else a * 2.0 - b
			var after: Vector3 = line[k + 2] if k + 2 < count else b * 2.0 - a
			var p := a.cubic_interpolate(b, before, after, t - k)
			var d := (b - a).normalized()
			var r := lerpf(0.074, 0.034, i / 11.0)
			m.tube([p - d * 0.018, p + d * 0.018], [r, r], Color("e0c884"), 9, 1)
		var tip: Vector3 = line[-1]
		for i in 3:
			m.tube([tip + Vector3(0.05 + i * 0.035, 0.032, 0), tip + Vector3(0.05 + i * 0.035, 0, 0.032), tip + Vector3(0.05 + i * 0.035, -0.032, 0), tip + Vector3(0.05 + i * 0.035, 0, -0.032), tip + Vector3(0.05 + i * 0.035, 0.032, 0)],
					[0.015, 0.015, 0.015, 0.015, 0.015], BRICK, 5, 8))


## What the rod is wedged in, and a flat stone where the cup can be stood. In tenths, from the rod's foot.
static func ledge(at: Vector3) -> ArrayMesh:
	return _keep("ledge", func(m: MeshKit) -> void:
		var stand := at / SMALL
		var stone := Color("a9a598")
		for each: Array in [[Vector3(0.2, -0.2, -1.7), Vector3(1.7, 1.5, 1.3)], [Vector3(-0.3, -0.3, 1.7), Vector3(1.6, 1.3, 1.2)], [Vector3(1.2, -0.3, 0.2), Vector3(1.2, 1.4, 1.3)]]:
			m.ball(each[0], each[1], m.vary(stone, 0.04), 14, 10, 0.05)
		m.tube([Vector3(-0.2, 1.0, -1.0), Vector3(-0.9, 1.2, 0.2), Vector3(0.0, 1.0, 1.3)], [0.22, 0.22, 0.22], CORD, 6, 8)
		m.surf(28, 10, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var line := [Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.93, -0.04), Vector2(1.0, -0.28), Vector2(0.98, -0.75), Vector2(0.7, -1.0)]
			var p := _along(line, v * 5.0)
			var k := 1.0 + 0.05 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 5.0)
			return stand + Vector3(cos(a) * p.x * 2.3 * k, p.y, sin(a) * p.x * 2.8 * k),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("c8bfa9").lerp(Color("8d8a80"), smoothstep(0.55, 0.9, v)).lightened(0.05 * sin(u * 19.0)), true))


## One metre of string, to be stretched between two points.
static func string() -> ArrayMesh:
	return _keep("string", func(m: MeshKit) -> void:
		m.surf(6, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.0145, v, sin(u * TAU) * 0.0145), CORD, true))


static func cup() -> ArrayMesh:
	return _keep("cup", func(m: MeshKit) -> void:
		# Rows along the shape. Two lie nearly on each other wherever the paint changes, and they follow its wave.
		var rows := [0.0, 0.9, 1.4, 1.8, 2.1, 2.4, 2.8, 3.1, 3.4, 3.6, 3.61, 4.0, 4.3, 4.65, 5.0, 5.3, 5.7, 6.1, 6.5, 6.8, 7.0, 7.01, 7.28, 7.29, 7.47, 7.48, 7.75, 8.0, 8.3, 8.6, 8.9, 8.91, 9.2,
			9.5, 9.75, 10.0, 10.25, 10.5, 10.75, 11.0, 11.25, 11.5, 11.8, 12.1, 12.55, 12.56, 12.8, 12.81, 13.1, 13.5, 14.0, 14.6, 15.2, 15.8, 16.4, 17.0, 17.6, 18.0]
		m.surf(56, rows.size() - 1, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var t: float = rows[roundi(v * (rows.size() - 1))]
			var p := _along(SHAPE, t + 0.26 * sin(a * 7.0) * smoothstep(6.0, 7.0, t) * smoothstep(8.5, 7.5, t))
			var by_hand := 1.0 + 0.010 * sin(a * 2.0 + 0.6) + 0.006 * sin(a * 3.0)
			return Vector3(cos(a) * p.x * by_hand, p.y + 0.028 * sin(a * 2.0 + 2.0) * smoothstep(1.0, 3.0, p.y), sin(a) * p.x * by_hand),
			func(_u: float, v: float, p: Vector3) -> Color:
				var t: float = rows[roundi(v * (rows.size() - 1))]
				if t < 3.605:
					return Color("dcc09a")  # The foot is bare clay.
				if t < 7.005:
					return CREAM
				if t > 7.285 and t < 7.475:
					return BRICK
				if t > 8.905:  # The thick rim, and bare cream inside with a line under it.
					return GLAZE if t > 12.555 and t < 12.805 else CREAM
				return GLAZE.lerp(Color("4f8791"), smoothstep(2.6, 1.6, p.y) * 0.4), true)
		# The handle: an ear with a thumb rest.
		m.tube([Vector3(2.02, 2.42, 0), Vector3(2.62, 2.66, 0), Vector3(3.12, 2.30, 0), Vector3(3.08, 1.62, 0), Vector3(2.52, 1.14, 0), Vector3(1.86, 1.10, 0)], [0.25, 0.23, 0.22, 0.22, 0.21, 0.22],
				func(u: float, v: float, _p: Vector3) -> Color: return GLAZE.lerp(CREAM, smoothstep(0.75, 0.92, cos((u - 0.25) * TAU)) * smoothstep(0.02, 0.12, v) * smoothstep(0.98, 0.88, v)), 12, 22)
		m.ball(Vector3(2.70, 2.86, 0), Vector3(0.24, 0.15, 0.19), CREAM, 10, 7))


## Three cords with small wooden hooks that hold the rim, and the ring they hang from. 0 is the foot of the cup.
static func sling() -> ArrayMesh:
	return _keep("sling", func(m: MeshKit) -> void:
		for i in 3:
			var a := i * TAU / 3.0 + 0.52
			var o := Vector3(cos(a), 0, sin(a))
			var up := Vector3(0, 1, 0)
			m.tube([o * 2.36 + up * 3.05, o * 1.35 + up * 4.60, o * 0.10 + up * (KNOT - 0.2)], [0.105, 0.10, 0.10], CORD, 6, 8)
			m.tube([o * 2.40 + up * 3.22, o * 2.50 + up * 2.95, o * 2.38 + up * 2.62, o * 2.30 + up * 2.52], [0.15, 0.16, 0.14, 0.08], Color("9a7048"), 7, 8)
		m.ball(Vector3(0, KNOT - 0.1, 0), Vector3(0.28, 0.32, 0.28), BRICK, 10, 8)
		m.tube([Vector3(0, KNOT + 0.1, 0), Vector3(0, KNOT + 0.5, 0)], [0.17, 0.13], CORD, 7, 2))


## A drop, and the tongue of water that leaves a tipped cup. In metres.
static func drop() -> ArrayMesh:
	return _keep("drop", func(m: MeshKit) -> void:
		m.surf(8, 7, func(u: float, v: float) -> Vector3:
			var r := sin(v * PI) * (0.35 + 0.65 * v) * 0.021
			return Vector3(cos(u * TAU) * r, 0.045 - v * 0.075, sin(u * TAU) * r), Color("a9dfe4"), true))


static func pour() -> ArrayMesh:
	return _keep("pour", func(m: MeshKit) -> void:
		m.surf(14, 18, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := (0.40 + 0.60 * sin(minf(v * 1.25, 1.0) * PI * 0.5 + 0.35)) * (1.0 - smoothstep(0.80, 1.0, v)) * 0.15 * (1.0 + 0.10 * sin(a * 3.0 + v * 9.0))
			return Vector3(cos(a) * r * 0.62, -v, sin(a) * r), func(u: float, v: float, _p: Vector3) -> Color:
				return Color("8accd2").lerp(Color("eefbf8"), smoothstep(0.55, 0.85, 0.5 + 0.5 * sin(u * TAU * 3.0 + v * 5.0)) * 0.8), true))


## The water itself: a round sheet with points enough for waves.
static func surface() -> ArrayMesh:
	return _keep("surface", func(m: MeshKit) -> void:
		m.surf(40, 16, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v, 0, sin(u * TAU) * v) * WIDE * SMALL, Color.WHITE, true, false))


# --- What it stands or swims over -------------------------------------------------------------------------------------


## The inside of the cup below the water: walls in one colour going down to another, and a floor so deep.
static func bed(id: String) -> ArrayMesh:
	var about: Array = {
		"sand": [0.80, Color("5fb3b3"), Color("cdbf9c"), 0.05], "reef": [0.95, Color("4fa6a8"), Color("9fae7e"), 0.07],
		"clear": [1.35, Color("4aa3ab"), Color("1f6f84"), 0.0], "deep": [1.45, Color("2c7f96"), Color("123f66"), 0.0],
		"night": [1.35, Color("235a7c"), Color("0c2149"), 0.0]}[id]
	return _keep("bed_" + id, func(m: MeshKit) -> void:
		m.glow = -1.75  # Matt, or it would mirror the sky down there.
		var deep: float = about[0]
		m.surf(44, 26, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			if v < 0.55:
				var y := 0.05 - v / 0.55 * (deep + 0.05)
				var r := wall(maxf(-y, 0.0)) - 0.035
				return Vector3(cos(a) * r, y, sin(a) * r)
			var k := 1.0 - (v - 0.55) / 0.45
			var out := (wall(deep) - 0.035) * k
			var bump: float = about[3] * (sin(cos(a) * k * 7.0 + 1.0) + sin(sin(a) * k * 9.0 + cos(a) * k * 3.0)) * smoothstep(1.0, 0.7, k)
			return Vector3(cos(a) * out, -deep + bump + 0.10 * k * k, sin(a) * out),
			func(_u: float, v: float, p: Vector3) -> Color:
				var c: Color = about[1].lerp(about[2], smoothstep(0.02, 0.55, v))
				if v > 0.5 and about[3] > 0.0:
					c = about[2].lightened(0.10 * sin(p.x * 9.0 + sin(p.z * 5.0) * 1.5))
				return c, true)
		m.glow = 0.0
		if id == "sand":
			for each: Array in [[Vector3(-0.75, -0.72, -0.55), 0.17, "e9d9c0"], [Vector3(0.80, -0.74, 0.45), 0.13, "c08a78"], [Vector3(0.62, -0.75, 0.66), 0.09, "7f8f92"], [Vector3(-0.35, -0.76, 0.85), 0.10, "e6e0cf"]]:
				m.ball(each[0], Vector3(each[1], each[1] * 0.62, each[1] * 0.85), Color(each[2]), 10, 7, 0.06)
			for i in 5:  # Two small tufts of weed.
				var a := i * 1.3
				m.sway = 0.0
				m.tube([Vector3(0.95 + 0.07 * cos(a), -0.80, -0.62 + 0.07 * sin(a)), Vector3(1.0 + 0.12 * cos(a), -0.5, -0.62 + 0.14 * sin(a)), Vector3(0.95 + 0.26 * cos(a), -0.22, -0.60 + 0.26 * sin(a))], [0.05, 0.045, 0.012], Color("5f9a52").lerp(Color("a9bf5a"), i * 0.15), 5, 7, func(_u: float, v: float) -> float: return v * v * 0.5)
		if id == "reef":
			for each: Array in [[Vector3(-0.55, -0.88, -0.65), 0.34, "7d7f86"], [Vector3(0.85, -0.86, -0.25), 0.22, "8f7f78"], [Vector3(0.55, -0.90, 0.75), 0.15, "a4a091"]]:
				m.ball(each[0], Vector3(each[1], each[1] * 0.7, each[1] * 0.9), Color(each[2]), 12, 8, 0.08))


# --- Who is in it -----------------------------------------------------------------------------------------------------


static func _eye(m: MeshKit, at: Vector3, r: float) -> void:
	m.ball(at, r, INK, 9, 7)
	m.ball(at + Vector3(-r * 0.25, r * 0.55, r * 0.55), r * 0.36, SHINE, 6, 5)


## Everything faces +z.
static func piece(id: String) -> ArrayMesh:
	return _keep(id, _piece.bind(id))


static func _piece(m: MeshKit, id: String) -> void:
	m.glow = FILL
	match id:
		"shrimp":
			var skin := func(_u: float, v: float, p: Vector3) -> Color: return Color("ee8f63").lerp(Color("fbe3c4"), smoothstep(0.45, 0.75, 0.5 + 0.5 * sin(v * 40.0))).lerp(Color("fff0da"), smoothstep(-0.02, -0.12, p.y) * 0.6)
			m.tube([Vector3(0, 0.02, 0.40), Vector3(0, 0.10, 0.20), Vector3(0, 0.12, -0.05), Vector3(0, 0.05, -0.26), Vector3(0, -0.08, -0.38)], [0.055, 0.125, 0.125, 0.09, 0.05], skin, 11, 22)
			m.tube([Vector3(0, 0.12, 0.34), Vector3(0, 0.15, 0.50)], [0.03, 0.006], Color("e4704a"), 6, 2)
			for s: float in [-1.0, 1.0]:
				m.surf(4, 4, func(u: float, v: float) -> Vector3: return Vector3(s * (0.02 + v * (0.05 + 0.10 * u)), -0.10 - v * 0.10, -0.38 - v * 0.16 * (1.0 - 0.4 * u)), Color("e4704a"), false, false)
				m.stick(Vector3(s * 0.07, 0.10, 0.36), Vector3(s * 0.10, 0.17, 0.42), 0.022, Color("e4704a"), 5)
				_eye(m, Vector3(s * 0.105, 0.19, 0.43), 0.045)
				m.tube([Vector3(s * 0.03, 0.06, 0.43), Vector3(s * 0.16, 0.24, 0.66), Vector3(s * 0.30, 0.20, 0.86)], [0.014, 0.012, 0.008], Color("c8553a"), 5, 8)
				for i in 4:
					var z := 0.22 - i * 0.12
					m.tube([Vector3(s * 0.06, 0.03, z), Vector3(s * 0.13, -0.05, z + 0.03), Vector3(s * 0.10, -0.16, z + 0.05)], [0.018, 0.016, 0.010], Color("f3b48c"), 4, 4)
		"fish":
			m.ball(Vector3(0, 0, 0.02), Vector3(0.155, 0.17, 0.36), func(_u: float, _v: float, p: Vector3) -> Color:
				var c := Color("f2a13c").lerp(Color("fff0cf"), smoothstep(0.02, -0.12, p.y))
				return c.lerp(CREAM, smoothstep(0.055, 0.035, absf(p.z - 0.12))).lerp(Color("c9552f"), smoothstep(0.045, 0.03, absf(p.z + 0.15)) * 0.8), 16, 12)
			m.surf(5, 5, func(u: float, v: float) -> Vector3: return Vector3(0.012 * sin(u * 6.0), 0.12 + v * 0.15 * sin(u * PI * 0.8 + 0.35), 0.16 - u * 0.36 - v * 0.05), Color("d9642e"), false, false)
			for s: float in [-1.0, 1.0]:
				_eye(m, Vector3(s * 0.115, 0.055, 0.24), 0.052)
				m.ball(Vector3(s * 0.19, -0.03, 0.05), Vector3(0.10, 0.018, 0.07), Color("e98a3a"), 8, 5)
		"fish_tail":
			m.surf(8, 6, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 2.0
				return Vector3(0.012 * sin(u * 9.0), a * (0.035 + 0.20 * v), -v * (0.20 + 0.14 * absf(a))),
				func(_u: float, v: float, _p: Vector3) -> Color: return Color("f2a13c").lerp(Color("c9552f"), v), false, false)
		"jelly":
			m.glow = -0.28
			m.surf(28, 16, func(u: float, v: float) -> Vector3:
				var a := v * PI * 0.60
				var r := sin(minf(a, PI * 0.5)) * 0.46 * (1.0 - 0.10 * smoothstep(0.85, 1.0, v))
				var frill := 0.035 * sin(u * TAU * 8.0) * smoothstep(0.75, 1.0, v)
				return Vector3(cos(u * TAU) * (r + frill), 0.30 * cos(a) - 0.02, sin(u * TAU) * (r + frill)),
				func(u: float, v: float, _p: Vector3) -> Color:
					var c := Color("ff94bd").lerp(Color("ffd3e2"), 0.5 + 0.5 * sin(u * TAU * 8.0) * smoothstep(0.2, 0.5, v))
					return c.lerp(Color("a85a9a"), smoothstep(0.88, 0.96, v)), true)
			for i in 4:  # The four rings that show through its bell.
				var a := i * TAU / 4.0 + 0.4
				var o := Vector3(cos(a) * 0.17, 0.262, sin(a) * 0.17)
				m.ball(o, Vector3(0.085, 0.03, 0.085), Color("c766a6"), 10, 5)
		"jelly_arms":
			m.glow = -0.28
			for i in 8:
				var a := i * TAU / 8.0
				var o := Vector3(cos(a), 0, sin(a))
				var deep := -0.62 - 0.22 * (i % 2)
				m.tube([o * 0.36, o * 0.42 + Vector3(0, deep * 0.4, 0), o * 0.30 + Vector3(0, deep * 0.75, 0), o * 0.40 + Vector3(0, deep, 0)], [0.034, 0.034, 0.030, 0.010], Color("f57fb0"), 5, 10, func(_u: float, v: float) -> float: return v * v * 1.1)
			for i in 4:
				var a := i * TAU / 4.0 + 0.4
				var o := Vector3(cos(a), 0, sin(a))
				m.tube([o * 0.08, o * 0.12 + Vector3(0, -0.22, 0), o * 0.07 + Vector3(0, -0.46, 0)], [0.06, 0.055, 0.015], Color("fbdce6"), 6, 8, func(_u: float, v: float) -> float: return v * v * 0.8)
		"pea_shell":
			for i in 5:
				var t := i / 4.0
				m.ball(Vector3(0.10 * t, 0.16 + 0.22 * t, -0.10 - 0.18 * t), Vector3.ONE * lerpf(0.27, 0.05, t), func(_u: float, v: float, _p: Vector3) -> Color:
					return Color("f0d9b4").lerp(Color("b4513f"), smoothstep(0.13, 0.05, absf(v - 0.40))).lerp(Color("4f8d8c"), smoothstep(0.08, 0.03, absf(v - 0.60))), 14, 12)
			m.ball(Vector3(0, 0.12, 0.10), Vector3(0.18, 0.15, 0.08), Color("5b3440"), 12, 7)
		"pea_crab":
			m.ball(Vector3(0, 0.0, 0.06), Vector3(0.15, 0.10, 0.12), Color("e0714f"), 12, 8)
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.06, 0.06, 0.10), Vector3(s * 0.085, 0.24, 0.13), 0.026, Color("e8916a"), 6)
				m.ball(Vector3(s * 0.088, 0.275, 0.135), 0.062, Color("fbe3c6"), 10, 8)
				_eye(m, Vector3(s * 0.09, 0.300, 0.175), 0.042)
				m.ball(Vector3(s * 0.19, -0.03, 0.22), Vector3(0.075, 0.06, 0.11), Color("e0714f"), 10, 7)
				m.tube([Vector3(s * 0.21, -0.02, 0.28), Vector3(s * 0.24, 0.0, 0.36), Vector3(s * 0.17, 0.01, 0.41)], [0.04, 0.032, 0.008], Color("fbe8d0"), 6, 6)
				for i in 2:
					m.tube([Vector3(s * 0.12, 0.0, 0.04 - i * 0.08), Vector3(s * 0.28, 0.06, 0.06 - i * 0.12), Vector3(s * 0.36, -0.12, 0.08 - i * 0.16)], [0.032, 0.03, 0.012], Color("c95b40"), 5, 7)
		"boat":
			m.glow = 0.26
			_paper_boat(m)
		"boat_light":
			m.glow = 0.95
			m.box(Vector3.ZERO, Vector3(0.19, 0.24, 0.19), Color("ffc65a"), Vector3.ZERO, 0.0)
			m.glow = 0.0
			var tin := Color("5f3a2c")
			for x: float in [-0.1, 0.1]:
				for z: float in [-0.1, 0.1]:
					m.stick(Vector3(x, -0.14, z), Vector3(x, 0.14, z), 0.018, tin, 5)
			m.box(Vector3(0, -0.14, 0), Vector3(0.25, 0.035, 0.25), tin, Vector3.ZERO, 0.0)
			m.tube([Vector3(0, 0.12, 0), Vector3(0, 0.17, 0), Vector3(0, 0.25, 0)], [0.175, 0.12, 0.03], tin, 4, 4)
			m.ball(Vector3(0, 0.29, 0), 0.032, Color("e0a84a"), 7, 5)
		"ship":
			_ship(m)
		"cloud":
			m.glow = -2.5
			for each: Array in [[Vector3(0, 0, 0), 0.40], [Vector3(0.40, -0.04, 0.05), 0.30], [Vector3(-0.42, -0.03, 0.02), 0.31], [Vector3(0.16, 0.16, -0.05), 0.30], [Vector3(-0.18, 0.13, 0.04), 0.27], [Vector3(0.70, -0.08, 0.0), 0.18], [Vector3(-0.70, -0.08, 0.0), 0.19]]:
				m.ball(each[0], Vector3(each[1], each[1] * 0.66, each[1] * 0.85), func(_u: float, _v: float, p: Vector3) -> Color: return Color("5c6a80").lerp(Color("c9d2d8"), smoothstep(-0.15, 0.30, p.y)), 13, 9)
		"whale":
			m.surf(22, 26, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var r := pow(sin(clampf(v * 1.02, 0.0, 1.0) * PI), 0.62) * lerpf(0.31, 0.10, smoothstep(0.40, 1.0, v))
				return Vector3(cos(a) * r * 1.05, sin(a) * r * 0.86 + 0.10 * smoothstep(0.6, 1.0, v), 0.52 - v * 1.10),
				func(_u: float, v: float, p: Vector3) -> Color:
					var c := Color("3f6f96").lerp(Color("5f93b4"), smoothstep(0.05, 0.25, p.y))
					return c.lerp(Color("f2ead8"), smoothstep(-0.02, -0.09, p.y - 0.03 * sin(v * 60.0) * float(v < 0.45)) * smoothstep(0.75, 0.55, v)), true)
			for s: float in [-1.0, 1.0]:
				_eye(m, Vector3(s * 0.285, 0.045, 0.24), 0.034)
				m.tube([Vector3(s * 0.26, -0.08, 0.10), Vector3(s * 0.42, -0.12, 0.0), Vector3(s * 0.52, -0.10, -0.14)], [0.065, 0.055, 0.015], Color("35628a"), 7, 7)
			m.ball(Vector3(0, 0.262, 0.17), Vector3(0.05, 0.02, 0.035), Color("274a68"), 8, 5)
		"whale_tail":
			for s: float in [-1.0, 1.0]:
				m.tube([Vector3(0, 0, 0.02), Vector3(s * 0.14, 0.015, -0.08), Vector3(s * 0.29, 0.02, -0.21)], [0.055, 0.058, 0.012], Color("3f6f96"), 8, 8)
		"spout":
			m.glow = -2.4
			for i in 7:
				var a := i * TAU / 7.0
				var o := Vector3(cos(a), 0, sin(a))
				m.tube([o * 0.015, o * 0.05 + Vector3(0, 0.26, 0), o * 0.15 + Vector3(0, 0.40, 0), o * 0.25 + Vector3(0, 0.33, 0)], [0.022, 0.026, 0.030, 0.022], Color("dff5f4"), 6, 9)
		"seahorse":
			_seahorse(m)
		"weed":
			for i in 4:
				var x: float = [0.0, 0.42, -0.38, 0.24][i]
				var z: float = [0.0, -0.12, -0.10, 0.16][i]
				var top: float = [0.55, 0.02, -0.10, -0.22][i]
				m.surf(6, 18, func(u: float, v: float) -> Vector3:
					var w := (0.09 if i == 0 else 0.13) * (0.75 + 0.25 * sin(v * 20.0)) * (1.0 - smoothstep(0.80, 1.0, v) * 0.9)
					return Vector3(x + 0.07 * sin(v * 5.0 + i) + (u - 0.5) * 2.0 * w, lerpf(-1.4, top, v), z + 0.03 * sin(u * PI) + 0.05 * cos(v * 4.0 + i)),
					func(u: float, v: float, _p: Vector3) -> Color: return Color("3f7f4a").lerp(Color("a8bf55"), v * 0.8).lerp(Color("d8d47a"), smoothstep(0.16, 0.06, absf(u - 0.5)) * 0.5), false, false, func(_u: float, v: float) -> float: return maxf(0.0, v - 0.4) * 0.5)
		"octopus":
			_octopus(m)
		"silver":
			m.ball(Vector3.ZERO, Vector3(0.045, 0.055, 0.15), func(_u: float, _v: float, p: Vector3) -> Color: return Color("e8f1ee").lerp(Color("4f86a0"), smoothstep(0.012, 0.035, p.y)), 9, 8)
			m.surf(3, 3, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * v * 0.13, 0.004, -0.13 - v * 0.09), Color("4f86a0"), false, false)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.036, 0.022, 0.095), 0.016, INK, 6, 5)
		"home_crab":
			_home_crab(m)
		"home_legs":
			_home_legs(m)
		"turtle":
			_turtle(m)
		"turtle_oar":  # A front flipper, reaching along +x from where it joins.
			m.surf(12, 12, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var w := lerpf(0.085, 0.020, v * v) * sqrt(maxf(0.0, 1.0 - pow(v, 7.0)))
				return Vector3(v * 0.50, 0.03 * sin(a) * (1.0 - 0.7 * v), 0.10 * sin(v * 2.2) - 0.20 * v * v + cos(a) * w),
				func(u: float, v: float, _p: Vector3) -> Color: return Color("4d6f64").lerp(Color("eadfba"), smoothstep(0.62, 0.9, absf(cos(u * TAU)))).lerp(Color("36524c"), 0.4 * smoothstep(0.3, 0.7, 0.5 + 0.5 * sin(v * 26.0) * sin(u * TAU * 2.0))), true)
		"dragon":
			_dragon(m)
		"nautilus":
			_nautilus(m)
		"nautilus_arms":
			for i in 14:
				var a := i * TAU / 14.0
				var o := Vector3(cos(a) * 0.12, sin(a) * 0.10, 0)
				var long := 0.24 + 0.07 * (i % 3)
				m.tube([o * 0.8, o * 1.25 + Vector3(0, -0.02, long * 0.5), o * 1.05 + Vector3(0, -0.05, long)], [0.030, 0.026, 0.010], Color("f3b795").lerp(Color("d97a5c"), 0.4 * (i % 2)), 6, 8)
		"nautilus_lamp":
			m.glow = 0.95
			m.ball(Vector3.ZERO, 0.050, Color("ffd16b"), 10, 8)
		"village":
			_village(m)
		"village_light0", "village_light1", "village_light2", "village_light3", "village_light4":
			_village_light(m, int(id.right(1)))


static func _paper_boat(m: MeshKit) -> void:
	var paper := Color("fff8e6")
	var fold := Color("cdb892")
	var bow := Vector3(0, 0.40, 0.66)
	var stern := Vector3(0, 0.40, -0.66)
	var top := Vector3(0, 0.78, 0)
	for s: float in [-1.0, 1.0]:
		var low := Vector3(s * 0.10, -0.10, 0)
		var side := Vector3(s * 0.33, 0.20, 0)
		var f := Vector3(s * 0.05, -0.09, 0.34)
		var b := Vector3(s * 0.05, -0.09, -0.34)
		for each: Array in [[f, low, side, bow, paper], [low, b, stern, side, fold.lerp(paper, 0.5)], [Vector3(0, -0.10, 0.34), f, bow, bow, paper], [b, Vector3(0, -0.10, -0.34), stern, stern, fold]]:
			_leaf(m, each[0], each[1], each[2], each[3], each[4], Vector3(s, 0.1, 0))
		_leaf(m, Vector3(s * 0.13, 0.05, 0.30), Vector3(s * 0.13, 0.05, -0.30), top, top, paper if s > 0.0 else fold, Vector3(s, 0.3, 0))
	# A blue pencil line along the edge: somebody's letter, once.
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.02, 0.39, 0.64), Vector3(s * 0.33, 0.20, 0), Vector3(s * 0.02, 0.39, -0.64)], [0.017, 0.017, 0.017], Color("5a86a8"), 5, 8)


## A flat piece of paper with some thickness.
static func _leaf(m: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, out: Vector3) -> void:
	var inside := (a + b + c + d) * 0.25 - out
	m.quad(a, b, c, d, color, inside)


static func _ship(m: MeshKit) -> void:
	m.surf(16, 12, func(u: float, v: float) -> Vector3:
		var z := (v - 0.5) * 2.0
		var w := 0.155 * pow(maxf(0.0, 1.0 - pow(absf(z), 2.6)), 0.6)
		var a := u * PI
		return Vector3(cos(a) * w, 0.12 + 0.09 * z * z - sin(a) * 0.20 * pow(maxf(0.0, 1.0 - pow(absf(z), 3.0)), 0.5), z * 0.42),
		func(u: float, _v: float, _p: Vector3) -> Color: return Color("8a5a3c").lerp(CREAM, smoothstep(0.10, 0.05, absf(absf(u - 0.5) * 2.0 - 0.80))), false, true)
	m.surf(8, 10, func(u: float, v: float) -> Vector3:
		var z := (v - 0.5) * 1.9
		var w := 0.145 * pow(maxf(0.0, 1.0 - pow(absf(z), 2.6)), 0.6)
		return Vector3((u - 0.5) * 2.0 * w, 0.045 + 0.09 * z * z, z * 0.42), Color("7d5638"), false, false)
	m.stick(Vector3(0, 0.06, 0.02), Vector3(0, 0.88, 0.0), 0.022, Color("6f4a34"), 6)
	m.stick(Vector3(-0.29, 0.71, 0.03), Vector3(0.29, 0.71, 0.03), 0.016, Color("6f4a34"), 5)
	m.surf(8, 8, func(u: float, v: float) -> Vector3:  # A square sail, full of wind.
		var x := (u - 0.5) * 2.0
		return Vector3(x * lerpf(0.27, 0.32, v), 0.70 - v * 0.46, 0.04 + 0.15 * sin(v * PI) * (1.0 - x * x * 0.6)),
		func(u: float, _v: float, _p: Vector3) -> Color: return CREAM.lerp(BRICK, smoothstep(0.16, 0.12, absf(fposmod(u * 3.0, 1.0) - 0.5))), false, false)
	m.tube([Vector3(0, 0.87, 0), Vector3(0.04, 0.87, 0.09), Vector3(-0.03, 0.86, 0.21)], [0.036, 0.032, 0.006], BRICK, 5, 5)


static func _seahorse(m: MeshKit) -> void:
	var skin := func(_u: float, v: float, p: Vector3) -> Color:
		return Color("e9b04a").lerp(Color("c96f3a"), smoothstep(0.55, 0.80, 0.5 + 0.5 * sin(v * 95.0)) * 0.75).lerp(Color("fbe9bd"), smoothstep(0.0, 0.10, p.z) * 0.5)
	m.tube([Vector3(0, 0.42, 0.0), Vector3(0, 0.34, -0.09), Vector3(0, 0.12, -0.06), Vector3(0, -0.10, 0.02), Vector3(0, -0.34, -0.02), Vector3(0, -0.52, 0.04), Vector3(0, -0.60, 0.15), Vector3(0, -0.53, 0.23), Vector3(0, -0.46, 0.18)],
			[0.085, 0.095, 0.13, 0.145, 0.085, 0.058, 0.045, 0.036, 0.020], skin, 12, 44)
	m.ball(Vector3(0, 0.47, 0.055), Vector3(0.098, 0.10, 0.135), Color("e9b04a"), 13, 9)
	m.tube([Vector3(0, 0.45, 0.14), Vector3(0, 0.40, 0.28), Vector3(0, 0.385, 0.35)], [0.050, 0.036, 0.046], Color("e9b04a"), 8, 6)
	for i in 4:
		m.stick(Vector3(0, 0.54, 0.05 - i * 0.05), Vector3(0, 0.66 - i * 0.035, 0.06 - i * 0.085), 0.020, Color("c96f3a"), 5)
	for s: float in [-1.0, 1.0]:
		_eye(m, Vector3(s * 0.080, 0.49, 0.105), 0.036)
	m.surf(5, 5, func(u: float, v: float) -> Vector3: return Vector3(0.0, 0.12 - (u - 0.5) * 0.26, -0.15 - v * 0.15 * sin(u * PI * 0.9 + 0.2)), Color("f6d58a"), false, false)


static func _octopus(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.30, -0.10), Vector3(0.30, 0.34, 0.33), Color.WHITE, 20, 15)
	m.ball(Vector3(0, 0.12, 0.08), Vector3(0.24, 0.17, 0.21), Color.WHITE, 16, 10)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.15, 0.24, 0.20), 0.082, Color.WHITE, 12, 9)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var o := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		m.tube([o * 0.12 + Vector3(0, 0.08, 0), o * 0.34 + Vector3(0, 0.05, 0) - side * 0.03, o * 0.56 - side * 0.05 + Vector3(0, -0.02, 0), o * 0.76 + side * 0.03 + Vector3(0, 0.0, 0), o * 0.78 + side * 0.17 + Vector3(0, 0.05, 0), o * 0.67 + side * 0.17 + Vector3(0, 0.07, 0)],
				[0.110, 0.092, 0.070, 0.052, 0.036, 0.016], Color.WHITE, 9, 22)


## Its eyes keep their own colours.
static func octopus_eyes() -> ArrayMesh:
	return _keep("octopus_eyes", func(m: MeshKit) -> void:
		m.glow = FILL
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.158, 0.262, 0.236), Vector3(0.062, 0.058, 0.052), Color("fbe9bd"), 11, 8)
			m.box(Vector3(s * 0.160, 0.270, 0.284), Vector3(0.082, 0.026, 0.02), INK, Vector3(-0.35, 0, 0), 0.0)
			m.ball(Vector3(s * 0.160 - 0.02, 0.292, 0.280), 0.013, SHINE, 6, 5))


## The crab they live on and the garden on its back, all of it no longer than a finger.
static func _home_crab(m: MeshKit) -> void:
	m.surf(20, 16, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := v * PI
		var r := sin(k)
		return Vector3(cos(a) * r * 0.47, 0.16 + minf(cos(k), 0.55) * 0.42, -0.12 + sin(a) * r * 0.50),
		func(u: float, v: float, _p: Vector3) -> Color:
			var c := Color("f3dfc0").lerp(Color("e6b58c"), 0.5 + 0.5 * sin(u * TAU * 5.0 + v * 9.0))
			return c.lerp(Color("b4513f"), smoothstep(0.09, 0.05, absf(v - 0.58))).lerp(Color("4f8d8c"), smoothstep(0.07, 0.03, absf(v - 0.76))), true)
	m.ball(Vector3(0.24, 0.10, -0.66), Vector3(0.24, 0.22, 0.24), Color("e6b58c"), 12, 9)
	m.ball(Vector3(0.36, 0.13, -0.85), Vector3(0.13, 0.12, 0.13), Color("b4513f"), 10, 7)
	# Its garden, on two levels.
	for each: Array in [[Vector3(0, 0.42, 0.04), Vector2(0.38, 0.30)], [Vector3(0.02, 0.50, -0.34), Vector2(0.40, 0.21)]]:
		var c: Vector3 = each[0]
		var h: Vector2 = each[1]
		m.surf(26, 7, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var k := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)
			var p := _along([Vector2(0, 0.02), Vector2(0.9, 0.02), Vector2(1.0, 0.0), Vector2(0.97, -0.07), Vector2(0.7, -0.13)], v * 4.0)
			return c + Vector3(cos(a) * k * h.x * p.x, p.y, sin(a) * k * h.y * p.x),
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("86b24f") if v < 0.55 else Color("8a6246"), true)
	# A tent, a lantern, some washing, a tree, and somebody in a yellow coat.
	for s: float in [-1.0, 1.0]:
		m.quad(Vector3(-0.20, 0.60, -0.02), Vector3(-0.20, 0.60, -0.20), Vector3(-0.20 + s * 0.11, 0.44, -0.20), Vector3(-0.20 + s * 0.11, 0.44, -0.02), Color("e9b44c") if s > 0.0 else Color("f3cf7c"), Vector3(-0.20, 0.45, -0.11))
	m.stick(Vector3(0.10, 0.52, -0.32), Vector3(0.12, 0.76, -0.33), 0.022, Color("8a6a52"), 6)
	m.ball(Vector3(0.12, 0.84, -0.33), Vector3(0.13, 0.12, 0.13), Color("4f8a4a"), 11, 8, 0.10)
	m.ball(Vector3(0.18, 0.79, -0.26), Vector3(0.08, 0.07, 0.08), Color("6fa552"), 9, 6, 0.10)
	for i in 6:
		var a := i * 1.9
		m.ball(Vector3(0.24 + 0.06 * cos(a), 0.465, -0.05 + 0.10 * sin(a)), 0.026, [Color("e0567a"), Color("f6d36b"), CREAM][i % 3], 7, 5)
	m.ball(Vector3(0.04, 0.505, 0.14), Vector3(0.042, 0.068, 0.038), Color("f0b935"), 9, 7)
	m.ball(Vector3(0.04, 0.590, 0.14), 0.036, Color("c98d66"), 8, 6)
	m.ball(Vector3(0.04, 0.614, 0.14), Vector3(0.062, 0.014, 0.062), Color("f3cf7c"), 10, 5)
	var fill := m.glow
	m.glow = 0.9
	m.ball(Vector3(-0.05, 0.505, 0.20), Vector3(0.024, 0.032, 0.024), Color("ffc65a"), 8, 6)
	m.glow = fill
	# The big face.
	m.ball(Vector3(0, 0.06, 0.42), Vector3(0.33, 0.19, 0.27), func(_u: float, _v: float, p: Vector3) -> Color: return Color("a8443a").lerp(Color("e0714f"), smoothstep(-0.08, 0.05, p.y)).lerp(Color("ec8a5f"), smoothstep(0.10, 0.22, p.y)), 16, 11)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.12, 0.18, 0.52), Vector3(s * 0.16, 0.42, 0.56), 0.036, Color("e8916a"), 7)
		m.ball(Vector3(s * 0.165, 0.47, 0.565), 0.088, Color("fbe3c6"), 12, 9)
		_eye(m, Vector3(s * 0.168, 0.490, 0.612), 0.060)
		m.ball(Vector3(s * 0.40, -0.04, 0.62), Vector3(0.13, 0.11, 0.18), Color("e0714f"), 12, 8)
		m.tube([Vector3(s * 0.45, -0.03, 0.72), Vector3(s * 0.50, 0.0, 0.88), Vector3(s * 0.36, 0.0, 0.98)], [0.075, 0.06, 0.012], func(_u: float, v: float, _p: Vector3) -> Color: return Color("e0714f").lerp(Color("fbe8d0"), smoothstep(0.2, 0.7, v)), 8, 9)
		m.tube([Vector3(s * 0.34, -0.03, 0.62), Vector3(s * 0.30, 0.0, 0.80), Vector3(s * 0.33, 0.0, 0.92)], [0.055, 0.045, 0.010], Color("f3c9a0"), 7, 7)
	m.tube([Vector3(-0.08, 0.04, 0.685), Vector3(0, 0.005, 0.70), Vector3(0.08, 0.04, 0.685)], [0.011, 0.014, 0.011], Color("7d2f2f"), 5, 6)


static func _home_legs(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var z := 0.20 - i * 0.18
			m.tube([Vector3(s * 0.22, 0.0, z), Vector3(s * 0.52, 0.20, z * 1.6), Vector3(s * 0.70, -0.34, z * 2.0)], [0.062, 0.058, 0.014],
					func(_u: float, v: float, _p: Vector3) -> Color: return Color("a8443a").lerp(Color("e8855c"), smoothstep(0.1, 0.8, v)), 8, 11)


static func _turtle(m: MeshKit) -> void:
	m.surf(26, 14, func(u: float, v: float) -> Vector3:  # Its back: seven plates and a pale rim.
		var a := u * TAU
		var k := v * PI * 0.5
		var r := sin(k)
		var ridge := 0.018 * (1.0 - smoothstep(0.0, 0.12, absf(fposmod(u * 6.0, 1.0) - 0.5) - 0.38)) * smoothstep(0.35, 0.5, v) * smoothstep(0.95, 0.8, v)
		var z := sin(a) * r
		return Vector3(cos(a) * r * 0.33 * (1.0 - 0.18 * maxf(0.0, -z)), cos(k) * 0.20 - ridge, z * (0.40 + 0.06 * maxf(0.0, -z))),
		func(u: float, v: float, _p: Vector3) -> Color:
			var seam := maxf(smoothstep(0.42, 0.47, absf(fposmod(u * 6.0, 1.0) - 0.5)) * float(v > 0.40), smoothstep(0.045, 0.02, absf(v - 0.40)))
			var c := Color("7a5a35").lerp(Color("b98a45"), 0.5 + 0.5 * sin(u * TAU * 12.0 + v * 9.0) * 0.8)
			return c.lerp(Color("e9d9a4"), seam).lerp(Color("eadfba"), smoothstep(0.88, 0.93, v)), true)
	m.ball(Vector3(0, -0.01, 0.0), Vector3(0.30, 0.09, 0.37), Color("eadfba"), 14, 8)
	m.ball(Vector3(0, 0.04, 0.47), Vector3(0.115, 0.105, 0.145), func(_u: float, _v: float, p: Vector3) -> Color: return Color("eadfba").lerp(Color("4d6f64"), smoothstep(0.0, 0.05, p.y)), 13, 9)
	m.tube([Vector3(0, 0.02, 0.30), Vector3(0, 0.03, 0.42)], [0.085, 0.085], Color("6d8c78"), 9, 2)
	for s: float in [-1.0, 1.0]:
		_eye(m, Vector3(s * 0.092, 0.070, 0.515), 0.040)
		m.tube([Vector3(s * 0.18, -0.03, -0.30), Vector3(s * 0.30, -0.04, -0.42), Vector3(s * 0.33, -0.05, -0.52)], [0.060, 0.062, 0.020], Color("4d6f64"), 8, 6)
	m.tube([Vector3(0, -0.02, -0.38), Vector3(0, -0.03, -0.50)], [0.035, 0.008], Color("4d6f64"), 6, 3)


## A leaf of the dragon's, on a stalk, from `at` along `way`.
static func _frond(m: MeshKit, at: Vector3, way: Vector3, long: float, turned: float) -> void:
	var side := way.cross(Vector3(cos(turned), 0.2, sin(turned))).normalized()
	var end := at + way * long
	m.tube([at, at.lerp(end, 0.5) + Vector3(0, 0.02, 0), end], [0.020, 0.015, 0.010], Color("a8772f"), 5, 4, func(_u: float, v: float) -> float: return v * 0.35)
	for each: Array in [[0.45, 1.0, 0.50], [0.62, -1.0, 0.55], [1.0, 0.0, 0.70]]:
		var from := at.lerp(end, each[0])
		var out := (way + side * float(each[1]) * 0.9).normalized()
		var flat := out.cross(side if each[1] == 0.0 else way).normalized()
		var over := out.cross(flat).normalized()
		var size: float = long * each[2]
		m.surf(5, 7, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 2.0
			return from + out * v * size + over * x * size * 0.27 * sin(minf(v * 1.15, 1.0) * PI * 0.86 + 0.15) + flat * (0.03 * sin(v * 4.0) - 0.03 * x * x),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("6f8f3a").lerp(Color("d9b94c"), v).lerp(Color("f1e19a"), smoothstep(0.14, 0.04, absf(u - 0.5)) * 0.6), false, false, func(_u: float, v: float) -> float: return 0.35 + v * 0.5)


static func _dragon(m: MeshKit) -> void:
	var skin := func(_u: float, v: float, p: Vector3) -> Color:
		return Color("d99a3c").lerp(Color("8f5f8a"), smoothstep(0.70, 0.90, 0.5 + 0.5 * sin(v * 70.0)) * 0.75).lerp(Color("f8e2a6"), smoothstep(0.02, -0.08, p.y + 0.02) * 0.6)
	m.tube([Vector3(0, 0.10, 0.44), Vector3(0, 0.12, 0.34), Vector3(0, 0.02, 0.22), Vector3(0, -0.02, 0.05), Vector3(0, 0.02, -0.14), Vector3(0, 0.0, -0.34), Vector3(0, -0.08, -0.54), Vector3(0, -0.20, -0.68)],
			[0.050, 0.062, 0.070, 0.115, 0.095, 0.050, 0.034, 0.012], skin, 12, 40)
	m.ball(Vector3(0, 0.125, 0.45), Vector3(0.068, 0.070, 0.095), Color("d99a3c"), 12, 8)
	m.tube([Vector3(0, 0.115, 0.50), Vector3(0, 0.095, 0.66), Vector3(0, 0.10, 0.78)], [0.040, 0.026, 0.036], Color("e3ab52"), 8, 7)
	for s: float in [-1.0, 1.0]:
		_eye(m, Vector3(s * 0.058, 0.150, 0.480), 0.032)
		_frond(m, Vector3(s * 0.05, -0.05, 0.16), Vector3(s * 0.75, -0.55, 0.10).normalized(), 0.20, 0.4)
		_frond(m, Vector3(s * 0.06, 0.06, -0.10), Vector3(s * 0.80, 0.45, -0.25).normalized(), 0.21, 1.4)
	_frond(m, Vector3(0, 0.18, 0.42), Vector3(0, 0.85, -0.35).normalized(), 0.17, 0.2)
	_frond(m, Vector3(0, 0.08, 0.06), Vector3(0, 0.95, -0.20).normalized(), 0.23, 0.9)
	_frond(m, Vector3(0, 0.04, -0.30), Vector3(0, 0.80, -0.55).normalized(), 0.20, 0.3)
	_frond(m, Vector3(0, -0.10, 0.02), Vector3(0, -0.95, -0.15).normalized(), 0.16, 0.8)
	_frond(m, Vector3(0, -0.04, -0.42), Vector3(0, -0.75, -0.50).normalized(), 0.18, 1.1)
	_frond(m, Vector3(0, -0.18, -0.66), Vector3(0, -0.35, -0.85).normalized(), 0.16, 0.1)


## Round and round in one plane, seen from the side, growing by the same part each turn. t is 0 inside and 1 at its mouth.
static func _whorl(t: float) -> Array:
	var a := (t - 1.0) * TAU * 1.62 - PI * 0.5 + 0.12
	var r := 0.40 * pow(0.30, (1.0 - t) * 1.62)
	return [Vector3(0, sin(a) * r * 0.62, cos(a) * r * 0.62), r * 0.44, Vector3(0, sin(a), cos(a))]


static func lamp_of_nautilus(i: int) -> Vector3:
	var at := _whorl(0.80 - i * 0.075)
	return at[0] + at[2] * at[1] * 1.04


static func _nautilus(m: MeshKit) -> void:
	m.surf(20, 64, func(u: float, v: float) -> Vector3:
		var at := _whorl(v)
		var a := u * TAU
		return at[0] + at[2] * cos(a) * at[1] + Vector3(sin(a) * at[1] * 0.98, 0, 0),
		func(u: float, v: float, _p: Vector3) -> Color:
			var stripe := smoothstep(-0.1, 0.15, sin(v * 62.0 + sin(u * TAU) * 0.7)) * smoothstep(1.0, 0.93, v) * smoothstep(-0.75, 0.0, cos(u * TAU))
			return Color("fbefd8").lerp(Color("b4513f"), stripe), true)
	var mouth := _whorl(1.0)
	m.ball(mouth[0] + Vector3(0, -0.015, 0.03), Vector3(mouth[1] * 0.93, mouth[1] * 0.80, 0.10), Color("f3b795"), 14, 9)
	m.surf(16, 6, func(u: float, v: float) -> Vector3:  # The leathery hood it can shut.
		var a := lerpf(0.05, 0.95, u) * PI
		return mouth[0] + Vector3(cos(a) * 0.17, sin(a) * 0.15 + 0.02, 0.02 + v * 0.13),
		func(u: float, _v: float, _p: Vector3) -> Color: return Color("c96f4a").lerp(CREAM, smoothstep(0.6, 0.85, sin(u * 34.0)) * 0.7), false, false)
	for s: float in [-1.0, 1.0]:
		m.ball(mouth[0] + Vector3(s * 0.155, -0.01, 0.075), Vector3(0.045, 0.060, 0.060), CREAM, 10, 8)
		_eye(m, mouth[0] + Vector3(s * 0.188, -0.005, 0.090), 0.032)


## Where each house stands, how wide, high and deep it is, which way it is turned, and the colour of its roof.
const STREET := [[Vector3(-0.50, 0, -0.02), Vector3(0.30, 0.26, 0.26), 0.35, "b4513f"], [Vector3(0.00, 0, -0.42), Vector3(0.32, 0.30, 0.26), 0.0, "4f8d8c"],
	[Vector3(0.50, 0, -0.10), Vector3(0.28, 0.24, 0.28), -0.4, "d9964a"], [Vector3(-0.30, 0, 0.42), Vector3(0.26, 0.20, 0.24), 0.6, "7f6fa0"], [Vector3(0.38, 0, 0.42), Vector3(0.18, 0.54, 0.18), -0.25, "b4513f"]]


static func _village(m: MeshKit) -> void:
	m.surf(36, 9, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := v * 1.10 * (1.0 + 0.03 * sin(a * 5.0))
		return Vector3(cos(a) * r, 0.02 - 0.12 * v * v + 0.012 * sin(a * 4.0 + v * 9.0), sin(a) * r),
		func(u: float, v: float, p: Vector3) -> Color: return Color("8f9d8a").lerp(Color("d8cba6"), smoothstep(0.17, 0.10, absf(p.x - 0.12 * sin(p.z * 5.0)))).lerp(Color("5f8a78"), smoothstep(0.55, 0.8, v) * 0.6 + 0.12 * sin(u * 40.0)).lerp(Color("12305a"), smoothstep(0.80, 1.0, v)), true)
	for i in STREET.size():
		var at: Vector3 = STREET[i][0]
		var size: Vector3 = STREET[i][1]
		var turned := Basis(Vector3.UP, STREET[i][2])
		m.box(at + Vector3(0, size.y * 0.5, 0), size, m.vary(Color("efe3c8"), 0.04), Vector3(0, STREET[i][2], 0), 0.006)
		var tall := size.y
		var peak := tall + (0.26 if i == 4 else 0.17)
		var h := Vector3(size.x * 0.62, 0, size.z * 0.62)
		var roof := Color(STREET[i][3])
		var middle := at + Vector3(0, tall, 0)
		var ridge := 0.0 if i == 4 else size.x * 0.48
		var c := [Vector3(-h.x, tall - 0.02, h.z), Vector3(h.x, tall - 0.02, h.z), Vector3(h.x, tall - 0.02, -h.z), Vector3(-h.x, tall - 0.02, -h.z)].map(func(p: Vector3) -> Vector3: return at + turned * p)
		var a := at + turned * Vector3(-ridge, peak, 0)
		var b := at + turned * Vector3(ridge, peak, 0)
		m.quad(c[0], c[1], b, a, roof, middle)
		m.quad(c[2], c[3], a, b, roof.darkened(0.12), middle)
		m.quad(c[1], c[2], b, b, roof.lightened(0.08), middle)
		m.quad(c[3], c[0], a, a, roof.lightened(0.04), middle)
		m.quad(c[0], c[3], c[2], c[1], roof.darkened(0.3), middle + Vector3(0, 0.2, 0))
		if i < 4:
			m.box(at + turned * Vector3(size.x * 0.28, peak - 0.03, 0), Vector3(0.05, 0.14, 0.05), Color("a9785a"), Vector3(0, STREET[i][2], 0), 0.0)
		m.box(at + turned * Vector3(-size.x * 0.22 if i < 4 else 0.0, 0.065, size.z * 0.5 + 0.004), Vector3(0.075, 0.13, 0.02), Color("5a86a8"), Vector3(0, STREET[i][2], 0), 0.0)
		for each: Vector3 in _panes(i):  # Dark, until somebody is in.
			m.box(at + turned * each, Vector3(0.075, 0.075, 0.016), Color("2f4a5e"), Vector3(0, STREET[i][2], 0), 0.0)
	for each: Array in [[Vector3(-0.72, 0, 0.36), 0.34], [Vector3(0.74, 0, 0.18), 0.40], [Vector3(-0.24, 0, -0.66), 0.36], [Vector3(0.40, 0, -0.62), 0.30], [Vector3(-0.78, 0, -0.34), 0.28]]:
		for k in 3:  # Weed, where there would be trees.
			var o := Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.05
			m.tube([each[0] + o - Vector3(0, 0.12, 0), each[0] + o * 1.6 + Vector3(0.02, each[1] * 0.5, 0), each[0] + o * 1.2 + Vector3(-0.03, each[1] * (1.0 - 0.15 * k), 0)], [0.036, 0.040, 0.010], Color("4f8a52").lerp(Color("a8bf55"), 0.25 * k), 6, 7, func(_u: float, v: float) -> float: return v * v * 0.4)


## The windows of one of the houses, on its front.
static func _panes(i: int) -> Array:
	var size: Vector3 = STREET[i][1]
	if i == 4:
		return [Vector3(0, 0.24, size.z * 0.5 + 0.004), Vector3(0, 0.42, size.z * 0.5 + 0.004)]
	return [Vector3(size.x * 0.22, size.y * 0.55, size.z * 0.5 + 0.004)] + ([Vector3(-size.x * 0.22, size.y * 0.80, size.z * 0.5 + 0.004)] if size.y > 0.25 else [])


static func _village_light(m: MeshKit, i: int) -> void:
	var turned := Basis(Vector3.UP, STREET[i][2])
	m.glow = 0.95
	for each: Vector3 in _panes(i):
		m.box(STREET[i][0] + turned * (each + Vector3(0, 0, 0.012)), Vector3(0.098, 0.098, 0.03), Color("ffc65a"), Vector3(0, STREET[i][2], 0), 0.0)
	# And what falls out of the door onto the street.
	m.glow = 0.45
	var size: Vector3 = STREET[i][1]
	m.surf(12, 3, func(u: float, v: float) -> Vector3:
		var p: Vector3 = STREET[i][0] + turned * Vector3(-size.x * 0.22 * float(i < 4) + cos(u * TAU) * v * 0.075, 0, size.z * 0.5 + 0.10 + sin(u * TAU) * v * 0.085)
		return Vector3(p.x, 0.045 - 0.10 * Vector2(p.x, p.z).length_squared(), p.z), Color("e8a550"), true)


const PIECES := ["turtle", "turtle_oar", "dragon", "nautilus", "nautilus_arms", "nautilus_lamp", "village", "village_light0", "village_light1", "village_light2", "village_light3", "village_light4",
	"shrimp", "fish", "fish_tail", "jelly", "jelly_arms", "pea_shell", "pea_crab", "boat", "boat_light", "ship", "cloud", "whale", "whale_tail", "spout", "seahorse", "weed",
	"octopus", "silver", "home_crab", "home_legs"]


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	rod(LINE)
	ledge(STAND)
	string()
	cup()
	sling()
	drop()
	pour()
	surface()
	octopus_eyes()
	for id: String in ["sand", "reef", "clear", "deep", "night"]:
		bed(id)
	for id: String in PIECES:
		piece(id)
