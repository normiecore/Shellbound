extends RefCounted
## Ingrid: a rockhopper penguin. Sturdy and square on her feet, with a big bill, wide red eyes, freckles on her chest and yellow
## brows that go where they like. "swim" has the water's surface at y = 0.

const KINDS := [{"id": "ingrid", "name": "Ingrid", "back": "3d4655", "head": "2b2b35", "bill": "c65a2e", "eye": "b8432e", "feet": "e39a86", "brow": "f0c63c"}]
const ABOUT := {"size": 0.54, "coat": "feather", "speed": 0.44, "stride": 0.19, "gait": "waddle", "reach": 0.5,
	"face": {"yaw": 0.70, "top": 0.22, "low": -0.10, "nod": -0.04}, "acts": ["slide", "swim", "laugh", "wave", "run"]}
const WHITE := Color("f4efe4")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.
const H := 0.84  ## How tall she is beside an Adélie, and how broad.
const W := 1.04
const BIG := 1.14
const TOP := 0.455


static func build(a: Animal, _kind: int) -> void:
	var k: Dictionary = KINDS[0]
	var back := Color(k.back)
	var dark := Color(k.head)
	var feet := Color(k.feet)
	var m := a.kit
	m.glow = CALM
	var up := func(p: Vector3) -> Vector3: return Vector3(p.x * W, p.y * H, p.z * W)
	a.joint("body", Vector3(0, 0.10 * H, 0))
	a.joint("head", Vector3(0, (TOP - 0.025) * H, 0), "body")
	a.share("body", "head", func(p: Vector3) -> float: return 0.92 * smoothstep(0.345, 0.480, p.y / H))
	# Barrel-chested: as broad at the shoulder as at the hip.
	a.loft([Vector3(0, 0.060, -0.045), Vector3(0, 0.125, -0.016), Vector3(0, 0.225, 0.006), Vector3(0, 0.335, 0.008), Vector3(0, 0.420, -0.006), Vector3(0, 0.505, -0.010)].map(up),
			[Vector3(0.070, 0.054, 0.062) * W, Vector3(0.112, 0.084, 0.100) * W, Vector3(0.123, 0.096, 0.119) * W, Vector3(0.113, 0.092, 0.110) * W, Vector3(0.084, 0.076, 0.080) * W, Vector3(0.064, 0.060, 0.060) * W],
			func(u: float, v: float, p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var y := p.y / H
				var c := WHITE.lerp(back, smoothstep(-0.16, 0.10, b)).lerp(dark, smoothstep(0.38, 0.46, y) * smoothstep(-0.12, 0.10, b))
				c = c.lerp(dark, smoothstep(0.411, 0.439, y + 0.030 * (1.0 + b) - 0.012))
				return c.darkened(0.05 * smoothstep(0.7, 1.0, b) + 0.03 * maxf(0.0, sin(v * 60.0)) * smoothstep(0.0, 0.4, b)), 16, 12)
	# Freckles, no two the same size.
	a.on("body")
	for f: Array in [[-0.052, 0.342, 5.0], [-0.024, 0.322, 6.5], [0.010, 0.345, 5.0], [0.040, 0.326, 6.0], [0.062, 0.346, 4.5], [-0.044, 0.296, 5.0], [0.020, 0.298, 5.5], [0.054, 0.290, 4.5], [-0.008, 0.274, 4.5]]:
		var on: float = lerpf(0.119, 0.110, clampf((f[1] - 0.225) / 0.11, 0.0, 1.0))
		var x: float = f[0]
		var at := Vector3(x * W, f[1] * H, (0.0052 + 0.075 * maxf(0.0, 0.345 - f[1]) + on * sqrt(1.0 - pow(x / 0.115, 2.0))) * W)
		m.ball(at, Vector3(f[2], f[2] * 0.9, 1.8) * 0.00125, dark.lerp(WHITE, 0.25), 6, 3)
	a.on("head")
	m.glow = Figure.FACE
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * BIG, TOP * H + (y - TOP) * BIG, z * BIG)
	a.loft([at.call(0, 0.510, -0.034), at.call(0, 0.521, 0.000), at.call(0, 0.516, 0.046), at.call(0, 0.508, 0.076)],
			[Vector3(0.050, 0.047, 0.046) * BIG, Vector3(0.064, 0.058, 0.060) * BIG, Vector3(0.044, 0.036, 0.040) * BIG, Vector3(0.024, 0.018, 0.022) * BIG], dark, 16, 11)
	var bill := Color(k.bill)
	a.loft([at.call(0, 0.509, 0.062), at.call(0, 0.510, 0.104), at.call(0, 0.500, 0.140)], [Vector3(0.0230, 0.0215, 0.005), Vector3(0.0175, 0.0165, 0.004), Vector3(0.0060, 0.0070, 0.004)],
			func(_u: float, v: float, _p: Vector3) -> Color: return bill.darkened(0.25 * smoothstep(0.25, 0.0, v)), 9, 5)
	a.joint("jaw", at.call(0, 0.504, 0.046), "head")
	a.loft([at.call(0, 0.504, 0.058), at.call(0, 0.503, 0.098), at.call(0, 0.497, 0.133)], [Vector3(0.0208, 0.005, 0.0165), Vector3(0.0155, 0.004, 0.0115), Vector3(0.0050, 0.003, 0.0040)], bill.darkened(0.10), 7, 4)
	a.on("head")
	Face.eyes(a, at.call(0.0405, 0.5290, 0.0315), 0.0220, {"lid": dark.lightened(0.12), "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.50})
	m.glow = Figure.FACE
	var gold := Color(k.brow)
	for s: float in [-1.0, 1.0]:
		var root: Vector3 = at.call(s * 0.040, 0.5555, 0.030)
		a.joint("brow_l" if s < 0.0 else "brow_r", root, "head")
		m.tube([at.call(s * 0.018, 0.541, 0.066), at.call(s * 0.038, 0.558, 0.040), at.call(s * 0.061, 0.565, 0.004), at.call(s * 0.076, 0.560, -0.026)], [0.0044, 0.0076, 0.0094, 0.0070], gold, 6, 7)
		for f: Array in [[Vector3(0.090, 0.582, -0.036), Vector3(0.124, 0.566, -0.062)], [Vector3(0.094, 0.564, -0.030), Vector3(0.122, 0.530, -0.048)], [Vector3(0.086, 0.548, -0.032), Vector3(0.104, 0.500, -0.044)], [Vector3(0.082, 0.592, -0.050), Vector3(0.108, 0.592, -0.092)]]:
			m.tube([at.call(s * 0.062, 0.563, -0.002), at.call(s * f[0].x, f[0].y, f[0].z), at.call(s * f[1].x, f[1].y, f[1].z)], [0.0076, 0.0092, 0.0014], gold.lightened(0.10 if f[0].y > 0.57 else 0.0), 5, 4)
	a.on("head")
	for q: Vector2 in [Vector2(-0.026, 0.0), Vector2(-0.009, 0.010), Vector2(0.010, 0.004), Vector2(0.027, -0.004)]:  # Quills on the crown, all awry.
		m.tube([at.call(q.x, 0.566 - absf(q.x) * 0.25, 0.016), at.call(q.x * 1.4, 0.600 + q.y - absf(q.x) * 0.5, -0.016), at.call(q.x * 1.9, 0.606 + q.y * 1.6 - absf(q.x) * 0.7, -0.056)], [0.0140, 0.0110, 0.0018], dark, 5, 4)
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var fin := [Vector3(s * 0.090, 0.386, 0.002), Vector3(s * 0.129, 0.330, 0.002), Vector3(s * 0.153, 0.240, -0.004), Vector3(s * 0.162, 0.150, -0.020)].map(up)
		a.joint("fin_" + side, fin[0], "body")
		a.loft(fin, [Vector2(0.029, 0.019), Vector2(0.039, 0.0115), Vector2(0.035, 0.0088), Vector2(0.013, 0.0054)], func(u: float, _v: float, _p: Vector3) -> Color:
			var c := WHITE.lerp(back, smoothstep(-0.30, 0.10, Figure.up_of(u) * -s))
			return c.lerp(WHITE, 0.85 * smoothstep(0.80, 0.95, -sin(u * TAU))), 9, 7, Vector3.BACK)
		# Feet well apart.
		var ankle := Vector3(s * 0.066 * W, 0.026, 0.004)
		a.joint("leg_" + side, Vector3(s * 0.060 * W, 0.100 * H, -0.006), "all")
		m.ball(Vector3(s * 0.062 * W, 0.068, -0.008), Vector3(0.038, 0.048, 0.045), WHITE, 8, 5)
		var out := Vector3(s * 0.32, 0, 1).normalized()
		var across := Vector3(out.z, 0, -out.x)
		m.surf(12, 4, func(u: float, v: float) -> Vector3:
			var x := cos(u * TAU)
			var toe := absf(cos(x * PI))
			var reach := 0.106 * (0.94 - 0.10 * x * x) * lerpf(1.0, 0.84 + 0.16 * toe, v)
			return ankle + out * (v * reach - 0.026) + across * x * lerpf(0.017, 0.047, sqrt(v)) + Vector3(0, -0.013 * v - 0.004 + sin(u * TAU) * lerpf(0.014, 0.006, v) * (0.02 if v > 0.99 or v < 0.01 else 1.0), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return feet.darkened(0.12 * absf(sin(cos(u * TAU) * PI)) * v + 0.55 * smoothstep(0.85, 1.0, v) * smoothstep(0.75, 1.0, absf(cos(cos(u * TAU) * PI)))), true)
	var root := Vector3(0, 0.082 * H, -0.070 * W)
	a.joint("tail", root, "body")
	var tip := root + Vector3(0, -root.y + 0.020, -0.068)
	a.loft([root + Vector3(0, 0.012, 0.030), root.lerp(tip, 0.45), tip], [Vector2(0.040, 0.024), Vector2(0.034, 0.011), Vector2(0.016, 0.004)], back.lerp(dark, 0.5), 8, 4)


static func act(a: Animal, what: String, t: float) -> void:
	for s: float in [-1.0, 1.0]:  # The brows are never quite still.
		a.tilt("brow_l" if s < 0.0 else "brow_r", Vector3(0.05 * sin(a.clock * 2.1 + s), 0, s * (0.05 * sin(a.clock * 2.9 + s * 2.0) + 0.25 * minf(a.pace, 1.0))))
	match what:
		"go":  # Feet apart, chest out, straight to where she's going.
			a.usual(what, t)
			var side := sin(a.way / ABOUT.stride * TAU)
			a.tilt("body", Vector3(0.02, 0.12 * side, 0))
			a.tilt("head", Vector3(0, -0.12 * side, -0.09 * side))
			_fins(a, 0.45 + 0.14 * side, 0.45 - 0.14 * side, -0.05)
		"slide", "run":  # On her belly over the ice, rowing with her flippers.
			_flat(a)
			a.slide("all", Vector3(0, 0.004 * absf(sin(a.clock * 9.0)), 0))
			var row := sin(a.clock * 9.0)
			_fins(a, 0.80 + 0.20 * row, 0.80 + 0.20 * row, 0.35 * cos(a.clock * 9.0))
			for i in 2:
				a.tilt("leg_l" if i == 0 else "leg_r", Vector3(0.22 * sin(a.clock * 9.0 + i * PI), 0, 0))
		"swim":
			_flat(a)
			a.slide("all", Vector3(0, -0.150 + 0.008 * sin(a.clock * 2.0), 0))
			var beat := sin(a.clock * 7.0)
			_fins(a, 0.95 + 0.40 * beat, 0.95 + 0.40 * beat, 0.0)
			a.glance("head", 0.2, 2.5, 0.0)
		"laugh":  # With all of her.
			var ha := absf(sin(t * 8.5)) * (1.0 if fposmod(t, 2.6) < 1.9 else 0.35)
			a.tilt("body", Vector3(-0.16 + 0.05 * ha, 0, 0.03 * sin(t * 4.2)))
			a.slide("body", Vector3(0, 0.005 * ha, 0))
			a.tilt("head", Vector3(-0.34 + 0.12 * ha, 0, 0.10 * sin(t * 2.1)))
			a.tilt("jaw", Vector3(0.22 + 0.26 * ha, 0, 0))
			a.lids = 0.62
			_fins(a, 0.35 + 0.35 * ha, 0.35 + 0.35 * ha, 0.0)
		"wave":  # One flipper right up. There's no missing it.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.4, 0.35)
			a.tilt("body", Vector3(-0.06, 0, 0.10) * k)
			a.watch("head", 0.6 * k)
			a.tilt("head", Vector3(-0.06, 0, -0.08) * k)
			a.tilt("fin_r", Vector3(0, 0, (2.15 + 0.32 * sin(t * 9.0)) * k))
			a.tilt("fin_l", Vector3(0, 0, -0.25 * k))
		"sleep":  # Flat on her belly, bill on the ground.
			a.shut = true
			_flat(a)
			a.breathe("body", 0.022, 0.22)
			a.tilt("head", Vector3(0.46, 0.35, 0))
			_fins(a, 0.10, 0.10, 0.0)
		_:
			a.usual(what, t)
			a.tilt("body", Vector3(-0.05, 0, 0))
			var fuss := Animal.during(fposmod(a.clock, 5.3), 1.0, 1.7, 0.2)
			_fins(a, 0.16 + 0.45 * fuss, 0.16 + 0.45 * fuss, 0.0)
			a.tilt("tail", Vector3(0, 0.30 * fuss * sin(a.clock * 22.0), 0))


## Flippers away from her sides, `l` and `r`, and swung forward.
static func _fins(a: Animal, l: float, r: float, forward: float) -> void:
	a.tilt("fin_l", Vector3(-forward, 0, -l))
	a.tilt("fin_r", Vector3(-forward, 0, r))


## On her belly, head up and looking where she goes, feet out behind.
static func _flat(a: Animal) -> void:
	a.tilt("body", Vector3(1.42, 0, 0))
	a.slide("body", Vector3(0, 0.108 - 0.10 * H, -0.12))
	a.tilt("head", Vector3(-1.05, 0, 0))
	a.tilt("tail", Vector3(-0.72, 0, 0))
	for leg: String in ["leg_l", "leg_r"]:
		a.tilt(leg, Vector3(2.15, 0, 0))
		a.slide(leg, Vector3(0, 0.048 - 0.10 * H, -0.075))
