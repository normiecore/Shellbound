extends RefCounted
## An oystercatcher: a stout, low-slung shore bird with a bill like a red chisel, a red eye and thick pink legs. The pied one is
## black to a straight line across the breast and white below it. The sooty one is black all over.

const KINDS := [
	{"id": "pied", "name": "Pied", "coat": "26232b", "back": "2a272f", "belly": "f4efe4", "bar": "f4efe4", "bill": "b9543c", "tip": "bd6d4c", "eye": "b03a28", "ring": "b8604a", "legs": "d08a84"},
	{"id": "sooty", "name": "Sooty", "coat": "2b2930", "back": "302d33", "belly": "2f2c32", "bar": "302d33", "bill": "b9503a", "tip": "bd6d4c", "eye": "b03a28", "ring": "b8604a", "legs": "cf9a94"},
	{"id": "young", "name": "Young pied", "coat": "4a4039", "back": "7c6a58", "belly": "efe9dc", "bar": "efe9dc", "bill": "b8705a", "tip": "4c3d38", "eye": "6b4432", "ring": "a07c62", "legs": "a89a92"},
]
const ABOUT := {"size": 0.42, "speed": 0.75, "gait": "strut", "stride": 0.17, "bob": 0.0, "flap": {"rate": 4.6, "high": 0.62, "low": 0.55, "glide": 0.12}, "hidden": ["shell"], "reach": 0.5}
const HEAD := Vector3(0, 0.268, 0.088)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var back := Color(k.back)
	var belly := Color(k.belly)
	var bar := Color(k.bar)
	var bill := Color(k.bill)
	var tip := Color(k.tip)
	var young: bool = k.id == "young"
	var m := a.kit
	m.glow = -2.51  # Without the clay specks, which look like dirt on a white belly.
	# Body and neck in one, from the rump to the nape.
	a.joint("body", Vector3(0, 0.122, -0.012))
	a.joint("neck_1", Vector3(0, 0.186, 0.050), "body")
	a.joint("neck_2", Vector3(0, 0.226, 0.074), "neck_1")
	a.joint("head", HEAD, "neck_2")
	var row := PackedInt32Array([a.names["body"], a.names["body"], a.names["neck_1"], a.names["neck_2"]])
	a._from_here(Figure._along.bind([Vector3(0, 0.140, -0.120), Vector3(0, 0.186, 0.050), Vector3(0, 0.226, 0.074), HEAD], row))
	a.loft([Vector3(0, 0.139, -0.135), Vector3(0, 0.138, -0.070), Vector3(0, 0.152, 0.002), Vector3(0, 0.188, 0.055), Vector3(0, 0.228, 0.076), Vector3(0, 0.268, 0.086)],
			[Vector2(0.024, 0.020), Vector2(0.055, 0.047), Vector2(0.066, 0.059), Vector2(0.049, 0.052), Vector2(0.032, 0.034), Vector2(0.026, 0.026)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := back.lerp(coat, smoothstep(0.02, 0.05, p.z))
				# White below, up to a straight line across the breast, with a small peg of it in front of the wing.
				var line := 0.147 + 0.018 * smoothstep(0.045, 0.025, absf(p.z - 0.040)) * smoothstep(0.030, 0.045, absf(p.x))
				return c.lerp(belly, smoothstep(line + 0.004, line - 0.004, p.y) if p.z > -0.10 else smoothstep(0.75, 0.55, up)), 14, 21)
	# Head: rounded, with a steep brow.
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.280, 0.064), Vector3(0, 0.287, 0.092), Vector3(0, 0.281, 0.124)],
			[Vector2(0.0245, 0.0235), Vector3(0.0290, 0.0275, 0.0275), Vector3(0.0150, 0.0140, 0.0140)], coat, 13, 7)
	# Bill: twice the head, deep and thin from side to side, and blunt.
	a.loft([Vector3(0, 0.2815, 0.122), Vector3(0, 0.2790, 0.160), Vector3(0, 0.2750, 0.207)], [Vector2(0.0095, 0.0098), Vector2(0.0062, 0.0080), Vector2(0.0030, 0.0052)],
			func(_u: float, v: float, _p: Vector3) -> Color: return bill.lerp(tip, smoothstep(0.35, 0.65, v) if young else smoothstep(0.55, 0.95, v)), 8, 7)
	a.eyes(Vector3(0.0216, 0.2907, 0.1018), 0.0083, Color(k.eye), Vector3(0.90, 0.05, 0.42), 0.58)
	a.on("eyes")  # The ring shuts with the eye.
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.0222 * s, 0.2905, 0.1015), Vector3(0.0066, 0.0098, 0.0098), Color(k.ring), 8, 4)
	m.glow = -2.51
	# What it pulls up: a pipi, held across the tip of the bill.
	a.joint("shell", Vector3(0, 0.274, 0.205), "head")
	m.ball(Vector3(0.002, 0.272, 0.211), Vector3(0.0210, 0.0135, 0.0095), func(_u: float, v: float, p: Vector3) -> Color: return Color("cdb894").lerp(Color("9a7d72"), smoothstep(0.2, 0.9, sin(v * 24.0 + p.x * 60.0))), 9, 6)
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.044, 0.184, 0.042), Vector3(0.060, 0.160, -0.012), Vector3(0.045, 0.148, -0.092), Vector3(0.010, 0.139, -0.188)],
				[Vector2(0.014, 0.024), Vector2(0.015, 0.039), Vector2(0.014, 0.028), Vector2(0.004, 0.006)], func(u: float, v: float, _p: Vector3) -> Color:
					var low := 1.0 - absf(u - 0.5) * 2.0  # The path runs backwards, so u is 0 along the upper edge.
					var c := back.lerp(coat, smoothstep(0.62, 0.75, v)).lightened(0.05 * smoothstep(0.3, 0.9, sin(v * 30.0 + low * 3.0)) * (2.2 if young else 1.0))
					return c.lerp(bar, smoothstep(0.80, 0.90, low) * smoothstep(0.24, 0.32, v) * smoothstep(0.62, 0.54, v)), 8, 9)
		Plumage.spread(a, s, Vector3(0.044, 0.180, 0.020), 0.335, 0.125, func(along: float, across: float, _p: Vector3) -> Color:
			return back.lerp(coat, smoothstep(0.5, 0.7, along)).lerp(bar, smoothstep(0.40, 0.50, across) * smoothstep(1.0, 0.75, across + 0.2 * along) * smoothstep(0.70, 0.55, along)), 0.75, 0.55, 0, 11, 5)
		Plumage.leg(a, s, Vector3(0.026, 0.126, -0.012), Vector3(0.028, 0, 0.004), 0.0078, 0.038, Color(k.legs), 0.018, belly)
	# Short square tail, white at the root on a pied bird.
	Plumage.tail(a, Vector3(0, 0.146, -0.105), Vector3(0, 0.137, -0.208), 0.046, 0.054, func(_x: float, y: float, _p: Vector3) -> Color:
		return bar.lerp(coat, smoothstep(0.50, 0.62, y)), 0.15, 5, 6)


static func bow(a: Animal, body: float, one: float, two: float, head: float, k := 1.0) -> void:
	a.tilt("body", Vector3(body * k, 0, 0))
	a.tilt("neck_1", Vector3(one * k, 0, 0))
	a.tilt("neck_2", Vector3(two * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Weight on one leg, the other drawn up into the belly, and the bill laid along the back.
static func tuck(a: Animal, k: float) -> void:
	a.slide("all", Vector3(0.016 * k, 0, 0))
	a.tilt("leg_r", Vector3(0, 0, -0.22 * k))
	a.swell("leg_l", Vector3(1.0 - 0.15 * k, 1.0 - 0.80 * k, 1.0 - 0.45 * k))
	bow(a, -0.10, -0.45, -0.10, 0.30, k)
	a.slide("neck_1", Vector3(0, -0.032, -0.010) * k)
	a.slide("neck_2", Vector3(0, -0.020, -0.004) * k)
	a.slide("head", Vector3(0, -0.012, -0.012) * k)
	a.tilt("head", Vector3(0, 2.75 * k, 0))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # A few quick steps with the head held low and level.
			a.usual(what, t)
			bow(a, 0.06, 0.12, 0.0, -0.14)
		"habit":  # Bill down into the sand, works it round, and comes up with a shell.
			a.open_wings(0.0)
			var u := fposmod(t, 6.0)
			var down := smoothstep(0.2, 0.9, u) * smoothstep(3.7, 3.1, u)
			var deep := down * smoothstep(0.8, 1.7, u)
			var work := deep * smoothstep(1.2, 1.6, u) * smoothstep(3.2, 2.9, u)
			bow(a, 0.72, 0.46, 0.22, 0.14, down)
			a.slide("body", Vector3(0, -0.036 * deep, 0))
			a.tilt("body", Vector3(0.09 * deep - 0.09 * down + 0.035 * work * sin(u * 13.0), 0, 0))
			a.tilt("head", Vector3(0, 0.45 * work * sin(u * 6.5), 0.10 * work * sin(u * 6.5 + 1.0)))
			var up := smoothstep(3.6, 3.9, u)
			if up > 0.0:
				bow(a, 0.0, 0.05, 0.0, 0.16 + 0.10 * sin(u * 9.0) * smoothstep(4.4, 4.7, u), smoothstep(6.0, 5.6, u))
			if u > 2.6 and u < 5.7:
				a.show_part("shell", smoothstep(2.6, 2.8, u) * smoothstep(5.7, 5.45, u))
		"gentle":
			a.open_wings(0.0)
			a.breathe("body", 0.02, 0.3)
			var k := Animal.during(t, 0.0, 3.7, 0.9)
			tuck(a, k)
			a.shut = k > 0.95 and fposmod(t, 1.6) < 0.7
		"sleep":
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.028, 0.22)
			tuck(a, 1.0)
		"fly":
			a.usual(what, t)
			bow(a, 0.08, 0.55, 0.15, -0.72)
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.18, 0, 0))
				a.slide(leg, Vector3(0, 0.012, -0.02))
		"wary":
			a.usual(what, t)
			bow(a, -0.08, -0.12, 0.10, 0.12)
		_:
			a.usual(what, t)
