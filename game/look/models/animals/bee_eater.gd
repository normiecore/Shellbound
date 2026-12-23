extends RefCounted
## A rainbow bee-eater: slim and pointed at both ends, with a curved bill and two wires in its tail. The dollarbird, a stout
## relation with a short red bill, comes with it.

const KINDS := [
	{"id": "male", "name": "Rainbow, male", "cap": "b08a68", "nape": "a87e5c", "mask": "25222c", "line": "84b0be", "throat": "dcc482", "gorget": "25222c", "breast": "8fae7a", "belly": "a3bfa0", "vent": "92b2be", "mantle": "76906c", "rump": "74a2b6", "wing": "7b9572", "flight": "ac8a6c", "tip": "33303a", "under": "cf9468", "tail": "2f3547", "eye": "8e5046", "wires": 1.0},
	{"id": "female", "name": "Rainbow, female", "cap": "9c8c6a", "nape": "988060", "mask": "2a2830", "line": "7fb4c4", "throat": "dcc27c", "gorget": "2a2830", "breast": "94aa7e", "belly": "abbd9f", "vent": "8cb2c0", "mantle": "728f68", "rump": "68a0b8", "wing": "78936c", "flight": "ac8460", "tip": "38353c", "under": "c99a74", "tail": "333849", "eye": "8a5448", "wires": 0.52},
	{"id": "young", "name": "Rainbow, young", "cap": "8c9c74", "nape": "8a9a70", "mask": "3a383c", "line": "a4bcb4", "throat": "e2d6ae", "breast": "b2bc98", "belly": "c6ccb0", "vent": "aac4c4", "mantle": "87997a", "rump": "8aaeb4", "wing": "8b9b7c", "flight": "a88f70", "tip": "4a474a", "under": "c8a88a", "tail": "4a4f58", "eye": "5c4038", "wires": 0.0},
	{"id": "dollarbird", "name": "Dollarbird", "cap": "5a4c48", "nape": "5a5450", "throat": "666a98", "breast": "6b7672", "belly": "87a8a0", "vent": "a2bcb2", "mantle": "5b7571", "rump": "4f7f80", "wing": "587c7a", "flight": "454f78", "tip": "2b2c44", "under": "4c6a80", "coin": "d2e8ea", "tail": "3f4a6c", "eye": "4a3430", "bill": "b05e50", "feet": "a8685c"},
]
const ABOUT := {"size": 0.27, "coat": "feather", "speed": 2.4, "gait": "skip", "stride": 0.10, "leap": 0.020, "perch": true, "hidden": ["bee"], "reach": 0.35,
		"flap": {"rate": 5.5, "high": 0.8, "low": 0.45, "glide": 0.55, "rhythm": 0.45}}

const SMOOTH := -2.56  ## Kit glow for feathers: it keeps the glaze's clay specks off so small a bird.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each not in ["id", "name"]:
			c[each] = Color(k[each])
	a.kit.glow = SMOOTH
	if k.id == "dollarbird":
		_dollar(a, c)
	else:
		_rainbow(a, k, c)


static func _rainbow(a: Animal, k: Dictionary, c: Dictionary) -> void:
	var m := a.kit
	# Slim, sitting up, chest tapering to the tail.
	a.joint("body", Vector3(0, 0.0320, -0.010))
	a.loft([Vector3(0, 0.0270, -0.050), Vector3(0, 0.0470, -0.020), Vector3(0, 0.0760, 0.005), Vector3(0, 0.1050, 0.014)],
			[Vector2(0.0140, 0.0120), Vector2(0.0265, 0.0245), Vector2(0.0290, 0.0275), Vector2(0.0225, 0.0215)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var low: Color = c.vent.lerp(c.belly, smoothstep(0.18, 0.34, v)).lerp(c.breast, smoothstep(0.40, 0.62, v))
				var top: Color = c.rump.lerp(c.mantle, smoothstep(0.34, 0.48, v)).lerp(c.nape, smoothstep(0.80, 0.95, v))
				return low.lerp(top, smoothstep(0.0, 0.36, Figure.up_of(u))), 12, 8)
	a.joint("head", Vector3(0, 0.1020, 0.013), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.096, 0.110, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.0980, 0.010), Vector3(0, 0.1140, 0.014), Vector3(0, 0.1260, 0.028), Vector3(0, 0.1250, 0.054)],
			[Vector2(0.0225, 0.0212), Vector3(0.0240, 0.0222, 0.0212), Vector3(0.0230, 0.0195, 0.0190), Vector3(0.0112, 0.0092, 0.0092)],
			func(_u: float, v: float, p: Vector3) -> Color:
				var h: Color = c.throat
				if c.has("gorget"):
					h = c.breast.lerp(c.throat, smoothstep(0.24, 0.30, v))
				else:
					h = c.breast.lerp(c.throat, smoothstep(0.15, 0.40, v))
				return h.lerp(c.nape, smoothstep(0.012, 0.000, p.z)).lerp(c.cap, smoothstep(0.129, 0.133, p.y)), 16, 9)
	a.on("head")
	# The black stripe through the eye, with a thin blue line under it, laid on so that both stay clean.
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(s * 0.0085, 0.1255, 0.0610), Vector3(s * 0.0165, 0.1270, 0.0460), Vector3(s * 0.0212, 0.1245, 0.0290), Vector3(s * 0.0200, 0.1190, 0.0120)],
				[Vector2(0.0022, 0.0022), Vector2(0.0030, 0.0052), Vector2(0.0032, 0.0058), Vector2(0.0024, 0.0030)], c.mask, 6, 5)
		a.loft([Vector3(s * 0.0090, 0.1220, 0.0585), Vector3(s * 0.0165, 0.1208, 0.0450), Vector3(s * 0.0216, 0.1175, 0.0290), Vector3(s * 0.0206, 0.1135, 0.0140)],
				[Vector2(0.0016, 0.0013), Vector2(0.0022, 0.0019), Vector2(0.0022, 0.0019), Vector2(0.0014, 0.0011)], c.line, 4, 5)
	if c.has("gorget"):  # The black patch at the bottom of the throat.
		a.loft([Vector3(-0.0125, 0.1080, 0.0290), Vector3(0, 0.1050, 0.0335), Vector3(0.0125, 0.1080, 0.0290)], [Vector2(0.0024, 0.0024), Vector2(0.0034, 0.0062), Vector2(0.0024, 0.0024)], c.gorget, 6, 4, Vector3.BACK)
	# A long thin bill, curved down.
	var bill := Color("2b272d")
	a.loft([Vector3(0, 0.1265, 0.059), Vector3(0, 0.1255, 0.079), Vector3(0, 0.1215, 0.0970), Vector3(0, 0.1150, 0.1100)], [Vector2(0.0056, 0.0044), Vector2(0.0042, 0.0032), Vector2(0.0028, 0.0021), Vector2(0.0008, 0.0008)], bill, 6, 5)
	a.joint("jaw", Vector3(0, 0.1220, 0.056), "head")
	a.loft([Vector3(0, 0.1225, 0.059), Vector3(0, 0.1215, 0.078), Vector3(0, 0.1188, 0.0955), Vector3(0, 0.1140, 0.1060)], [Vector2(0.0050, 0.0028), Vector2(0.0038, 0.0022), Vector2(0.0024, 0.0016), Vector2(0.0008, 0.0007)], bill.lightened(0.06), 5, 4)
	m.glow = SMOOTH
	_eyes(a, Vector3(0.0166, 0.1280, 0.0410), 0.0064, c.eye)
	_prey(a, Vector3(0, 0.1185, 0.1010), Color("d9a94e"), Color("3a302c"), 1.0)
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.0225, 0.0980, 0.010), Vector3(0.0285, 0.0750, -0.010), Vector3(0.0215, 0.0440, -0.042), Vector3(0.0085, 0.0240, -0.078)],
				[Vector2(0.0050, 0.0085), Vector2(0.0062, 0.0195), Vector2(0.0055, 0.0125), Vector2(0.0018, 0.0026)],
				func(u: float, v: float, _p: Vector3) -> Color:
					return c.wing.lerp(c.flight, 0.85 * smoothstep(0.30, 0.10, u) * smoothstep(0.20, 0.40, v) + 0.45 * smoothstep(0.55, 0.75, v)).lerp(c.tip, smoothstep(0.80, 0.94, v)), 7, 6)
		# Triangles, green above and copper beneath, with a dark hind edge.
		for under: bool in [false, true]:
			_triangle(a, s, Vector3(0.018, 0.090 - (0.0022 if under else 0.0), 0.004), 0.135, 0.066, func(along: float, across: float, _p: Vector3) -> Color:
				var w: Color = c.under if under else c.wing.lerp(c.flight, smoothstep(0.35, 0.6, across) * smoothstep(0.10, 0.35, along))
				return w.lerp(c.tip, 0.9 * smoothstep(0.84, 0.95, across)), 9 if not under else 5, 4 if not under else 3)
		Plumage.leg(a, s, Vector3(0.0110, 0.0230, -0.010), Vector3(0.0125, 0, -0.002), 0.0024, 0.0130, Color("4a4044"), 0.0078, c.breast.lerp(c.belly, 0.5))
	# The tail, and the two long middle feathers that end in little paddles.
	m.glow = SMOOTH
	Plumage.tail(a, Vector3(0, 0.0300, -0.050), Vector3(0, 0.0075, -0.118), 0.015, 0.024, func(x: float, y: float, _p: Vector3) -> Color:
		return c.rump.lerp(c.tail, smoothstep(0.10, 0.40, y)).darkened(0.10 * smoothstep(0.3, 0.9, sin(x * 19.0))), 0.1, 6, 4)
	if k.wires > 0.0:
		var long: float = k.wires
		var thick := 1.0 if long > 0.9 else 1.75
		for s: float in [-1.0, 1.0]:
			a.loft([Vector3(s * 0.0028, 0.0140, -0.098), Vector3(s * 0.0034, 0.0075, -0.122 - 0.012 * long), Vector3(s * 0.0044, 0.0055, -0.126 - 0.032 * long), Vector3(s * 0.0060, 0.0048, -0.128 - 0.056 * long)],
					[Vector2(0.0020 * thick, 0.0014), Vector2(0.0012 * thick, 0.0011), Vector2(0.0012 * thick, 0.0010), Vector2(0.0025 * thick, 0.0009)], c.tail, 5, 4)


static func _dollar(a: Animal, c: Dictionary) -> void:
	var m := a.kit
	# Thick-set and flat-headed, with hardly a neck.
	a.joint("body", Vector3(0, 0.0360, -0.012))
	a.loft([Vector3(0, 0.0360, -0.056), Vector3(0, 0.0580, -0.022), Vector3(0, 0.0920, 0.006), Vector3(0, 0.1240, 0.014)],
			[Vector2(0.0190, 0.0170), Vector2(0.0385, 0.0355), Vector2(0.0415, 0.0395), Vector2(0.0330, 0.0315)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var low: Color = c.vent.lerp(c.belly, smoothstep(0.15, 0.35, v)).lerp(c.breast, smoothstep(0.50, 0.72, v))
				var top: Color = c.rump.lerp(c.mantle, smoothstep(0.35, 0.50, v)).lerp(c.nape, smoothstep(0.78, 0.95, v))
				return low.lerp(top, smoothstep(0.0, 0.36, Figure.up_of(u))), 12, 8)
	a.joint("head", Vector3(0, 0.1220, 0.012), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.114, 0.130, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.1160, 0.010), Vector3(0, 0.1360, 0.014), Vector3(0, 0.1490, 0.030), Vector3(0, 0.1470, 0.056)],
			[Vector2(0.0325, 0.0305), Vector3(0.0345, 0.0300, 0.0305), Vector3(0.0335, 0.0245, 0.0285), Vector3(0.0215, 0.0140, 0.0165)],
			func(u: float, v: float, p: Vector3) -> Color:
				var h: Color = c.nape.lerp(c.cap, smoothstep(0.15, 0.40, v))
				return h.lerp(c.throat, 0.92 * smoothstep(-0.45, -0.80, Figure.up_of(u)) * smoothstep(0.10, 0.26, v) * smoothstep(0.062, 0.052, p.z)), 16, 9)
	a.on("head")
	# The bill is short, very broad and red, hooked at a black tip. It opens like a purse.
	var red := func(_u: float, v: float, _p: Vector3) -> Color: return c.bill.lerp(Color("2b262c"), smoothstep(0.80, 0.92, v))
	a.loft([Vector3(0, 0.1485, 0.060), Vector3(0, 0.1470, 0.078), Vector3(0, 0.1410, 0.0945)], [Vector3(0.0185, 0.0088, 0.0024), Vector3(0.0130, 0.0070, 0.0020), Vector3(0.0022, 0.0024, 0.0030)], red, 8, 5)
	a.joint("jaw", Vector3(0, 0.1420, 0.056), "head")
	a.loft([Vector3(0, 0.1435, 0.060), Vector3(0, 0.1420, 0.076), Vector3(0, 0.1395, 0.0890)], [Vector3(0.0172, 0.0020, 0.0070), Vector3(0.0118, 0.0018, 0.0052), Vector3(0.0020, 0.0010, 0.0014)], c.bill.darkened(0.06), 8, 4)
	a.on("head")
	for s: float in [-1.0, 1.0]:  # A red rim round the eye.
		m.ball(Vector3(s * 0.0246, 0.1535, 0.0415), Vector3(0.0054, 0.0092, 0.0092), c.bill, 9, 4)
	m.glow = SMOOTH
	_eyes(a, Vector3(0.0248, 0.1535, 0.0424), 0.0078, c.eye)
	_prey(a, Vector3(0, 0.1420, 0.0900), Color("6a7040"), Color("4a4a34"), 1.35)
	for s: float in [-1.0, 1.0]:
		# Long wings, reaching the end of the tail, with a glimpse of the coin.
		Plumage.folded(a, s, [Vector3(0.0345, 0.1160, 0.010), Vector3(0.0415, 0.0870, -0.012), Vector3(0.0315, 0.0480, -0.052), Vector3(0.0110, 0.0165, -0.104)],
				[Vector2(0.0070, 0.0120), Vector2(0.0082, 0.0270), Vector2(0.0072, 0.0180), Vector2(0.0024, 0.0036)],
				func(u: float, v: float, _p: Vector3) -> Color:
					var w: Color = c.wing.lerp(c.flight, smoothstep(0.42, 0.60, v)).lerp(c.tip, smoothstep(0.76, 0.92, v))
					return w.lerp(c.coin, 0.75 * smoothstep(0.10, 0.03, absf(v - 0.66)) * smoothstep(0.36, 0.18, u)), 7, 8)
		for under: bool in [false, true]:
			_triangle(a, s, Vector3(0.028, 0.106 - (0.0024 if under else 0.0), 0.004), 0.185, 0.090, func(along: float, across: float, _p: Vector3) -> Color:
				var w: Color = c.under.lerp(c.flight, smoothstep(0.35, 0.6, along)) if under else c.wing.lerp(c.flight, maxf(smoothstep(0.38, 0.52, along), smoothstep(0.55, 0.75, across)))
				w = w.lerp(c.tip, smoothstep(0.86, 1.0, along))
				# The coin.
				return w.lerp(c.coin, smoothstep(1.0, 0.72, Vector2((along - 0.68) / 0.13, (across - 0.55) / 0.42).length())), 11 if not under else 8, 5 if not under else 4, 0.55)
		Plumage.leg(a, s, Vector3(0.0155, 0.0260, -0.010), Vector3(0.0175, 0, -0.002), 0.0034, 0.0180, c.feet, 0.0110, c.belly.lerp(c.breast, 0.5))
	m.glow = SMOOTH
	Plumage.tail(a, Vector3(0, 0.0380, -0.056), Vector3(0, 0.0085, -0.124), 0.024, 0.038, func(x: float, y: float, _p: Vector3) -> Color:
		return c.rump.lerp(c.tail, smoothstep(0.15, 0.50, y)).darkened(0.10 * smoothstep(0.3, 0.9, sin(x * 19.0))), 0.0, 6, 4)


static func _eyes(a: Animal, at: Vector3, size: float, iris: Color) -> void:
	a.eyes(at, size, iris, Vector3(0.84, 0.10, 0.50), 0.62)
	a.on("eyes")
	a.kit.glow = Figure.FACE
	for s: float in [-1.0, 1.0]:  # A brighter glint, for an eye in a black stripe.
		a.kit.ball(Vector3(s * (at.x + size * 0.82), at.y + size * 0.52, at.z + size * 0.48), size * 0.25, Figure.GLINT, 5, 3)
	a.kit.glow = SMOOTH
	a.on("head")


## What it has caught, held across the tip of the bill: a bee, or a cicada for the dollarbird.
static func _prey(a: Animal, at: Vector3, body: Color, stripe: Color, big: float) -> void:
	a.joint("bee", at, "head")
	a.loft([at + Vector3(-0.0085, 0, 0) * big, at + Vector3(0, 0.0004, 0) * big, at + Vector3(0.0080, 0, 0) * big], [0.0032 * big, 0.0038 * big, 0.0020 * big],
			func(_u: float, v: float, _p: Vector3) -> Color: return body.lerp(stripe, float(v < 0.30 or roundi(v * 10.0) % 2 == 0)), 7, 6, Vector3.BACK)
	for z: float in [-1.0, 1.0]:
		a.sheet(2, 2, func(u: float, v: float) -> Vector3: return at + Vector3(-0.002 + 0.010 * v, 0.0030 + 0.0035 * v, z * (0.001 + 0.0045 * v + (u - 0.5) * 0.004)) * big, Color("cdd3cf"))


## A spread wing cut like a triangle: a straight stiff front edge, and a hind edge that runs out to a point.
static func _triangle(a: Animal, s: float, root: Vector3, span: float, chord: float, color: Variant, nu := 9, nv := 4, blunt := 0.25) -> void:
	var side := "l" if s < 0.0 else "r"
	var at := Vector3(root.x * s, root.y, root.z)
	a.joint("wing_" + side, at, "body")
	a.joint("tip_" + side, at + Vector3(s * span * 0.45, 0, 0), "wing_" + side)
	a.share("wing_" + side, "tip_" + side, func(p: Vector3) -> float: return smoothstep(0.36, 0.56, absf(p.x - at.x) / span))
	a.sheet(nu, nv, func(u: float, v: float) -> Vector3:
		var wide := chord * lerpf(1.0, blunt, smoothstep(0.15, 1.0, u)) * sqrt(maxf(1.0 - pow(u, 9.0), 0.0009))
		var front := chord * (0.40 + 0.20 * sin(clampf(u / 0.6, 0.0, 1.0) * PI * 0.8) - 0.55 * pow(maxf(u - 0.40, 0.0) / 0.60, 1.6))
		return at + Vector3(s * u * span, (0.08 * sin(u * PI) - 0.10 * v * v) * chord, front - v * wide), color)


static func act(a: Animal, what: String, t: float) -> void:
	var stout := a.kind == 3
	match what:
		"habit":  # Taps what it caught on the branch, one side and the other, tosses it up, and has it.
			a.open_wings(0.0)
			var u := fposmod(t, 6.0)
			a.breathe()
			if u < 4.62:
				a.show_part("bee", smoothstep(0.0, 0.15, u))
			var tap := Animal.during(u, 0.7, 1.9, 0.18) + Animal.during(u, 2.2, 3.3, 0.18)
			var side := sin(u * 13.0)
			a.tilt("body", Vector3((0.50 if stout else 0.42) * tap, 0.12 * side * tap, 0))
			a.tilt("head", Vector3((0.10 + 0.26 * absf(side)) * tap, 0.62 * side * tap, 0.10 * side * tap))
			a.tilt("tail", Vector3((0.10 + 0.12 * absf(side)) * tap, 0, 0))
			a.tilt("head", Vector3(0.04, 0.5 * a.chance(3.0), 0) * Animal.during(u, 1.95, 2.25, 0.1))
			# Up it goes, end over end, and down again into the open bill.
			var up := clampf((u - 3.75) / 0.62, 0.0, 1.0)
			var high := Animal.arc(up)
			var eat := Animal.during(u, 3.5, 5.0, 0.24)
			a.tilt("head", Vector3(-0.62 * eat, 0, 0))
			a.tilt("jaw", Vector3(0.42 * Animal.during(u, 3.70, 4.62, 0.10), 0, 0))
			a.slide("bee", Vector3(0, 0.055 * high, -0.022 * smoothstep(0.4, 1.0, up) - 0.030 * smoothstep(4.36, 4.60, u) + 0.035 * high))
			a.tilt("bee", Vector3(0, 0, TAU * up))
			if u > 5.0:  # Pleased, and a wag of the tail.
				a.tilt("tail", Vector3(0.18 * sin((u - 5.0) * 14.0) * smoothstep(6.0, 5.6, u), 0, 0))
		"gentle":  # Shuffles along sideways to make room, and looks at the place beside it, and at you.
			a.open_wings(0.0)
			a.breathe()
			var along := smoothstep(0.2, 1.1, t) * smoothstep(4.0, 3.3, t)
			var busy := maxf(Animal.during(t, 0.2, 1.1, 0.1), Animal.during(t, 3.3, 4.0, 0.1))
			var step := absf(sin(t * 11.0)) * busy
			a.slide("all", Vector3(0.085 * along, 0.007 * step, 0))
			a.tilt("all", Vector3(0, 0, 0.07 * sin(t * 11.0) * busy))
			a.tilt("leg_l", Vector3(0, 0, 0.16 * maxf(sin(t * 11.0), 0.0) * busy))
			a.tilt("leg_r", Vector3(0, 0, -0.16 * maxf(-sin(t * 11.0), 0.0) * busy))
			var beside := Animal.during(t, 1.15, 2.05, 0.2)
			var you := Animal.during(t, 2.0, 3.4, 0.25)
			a.tilt("head", Vector3(0.38 * beside, -1.0 * beside, 0))
			a.watch("head", 0.6 * you)
			a.tilt("head", Vector3(-0.06 * you, 0, 0.20 * you))
			a.swell("body", Vector3(1.0 + 0.05 * you, 1.0, 1.0 + 0.05 * you))
		"fly":  # A few quick beats and then a long glide, leaning as it turns.
			a.usual(what, t)
			for leg: String in ["leg_l", "leg_r"]:  # Feet drawn up into the feathers.
				a.swell(leg, Vector3.ONE * 0.6)
				a.slide(leg, Vector3(0, 0.018, -0.006))
				a.tilt(leg, Vector3(0.35, 0, 0))
			a.tilt("body", Vector3(0.78, 0, 0.16 * sin(a.clock * 0.9)))
			a.tilt("head", Vector3(-0.62, 0, 0))
			a.tilt("tail", Vector3(-0.22, 0, 0))
			for wing: String in ["wing_l", "wing_r"]:
				a.tilt(wing, Vector3(-0.72, 0, 0))
		"sleep":
			a.shut = true
			a.open_wings(0.0)
			a.breathe("body", 0.03, 0.22)
			a.swell("body", Vector3(1.09, 0.97, 1.09))
			a.slide("head", Vector3(0, -0.009, 0))
			a.tilt("head", Vector3(0.18, 0, 0.06))
		"go", "run", "wary":
			a.usual(what, t)
		_:  # Watches the air, quick turns of the head, tail gently up and down.
			a.usual(what, t)
			a.tilt("head", Vector3(-0.07, 0, 0))
			var on := float(a.chance(floorf(a.clock / 2.3)) > -0.1)
			a.tilt("tail", Vector3((0.05 if stout else 0.09) * (0.5 + 0.5 * sin(a.clock * 5.0)) * on, 0, 0))
