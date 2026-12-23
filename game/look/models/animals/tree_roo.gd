extends RefCounted
## A tree-kangaroo: a small bear of a kangaroo with long strong arms, short round ears and a rope of a tail, longer than
## itself. It sits on a bough at y = 0, so the tail hangs down below that. On the ground the tail is carried up behind.

const KINDS := [
	{"id": "lumholtz", "name": "Lumholtz's", "back": "6d655c", "rump": "8b8274", "belly": "cfc3a4", "crown": "5a5049", "face": "4c423d", "nose": "332c2b",
		"band": "cdc3a8", "ear": "4a413a", "in": "8d7467", "arm": "5b5148", "hand": "2c2625", "leg": "958a76", "foot": "2c2625", "tail": "857c6e", "under": "2f2826"},
	{"id": "goodfellow", "name": "Goodfellow's", "back": "7c4d38", "rump": "88573d", "belly": "e0cba0", "crown": "85503a", "face": "a08676", "nose": "6d5650",
		"cheek": "d6ac60", "ear": "8a6250", "in": "cda090", "arm": "9a6038", "hand": "cfa254", "leg": "93573a", "foot": "cfa254", "tail": "87523a", "under": "9a6846",
		"stripe": "e0b45c", "ring": "dcb670"},
	{"id": "bennett", "name": "Bennett's", "back": "4d3c32", "rump": "78624f", "belly": "3a2e29", "crown": "8a5844", "face": "a39a90", "nose": "8b8279",
		"cheek": "a5703f", "ear": "5d4a40", "in": "a38376", "arm": "977853", "hand": "2a2423", "leg": "745f4f", "foot": "2a2423", "tail": "b8936c", "under": "2c2523"},
	{"id": "golden", "name": "Golden-mantled", "back": "86482f", "rump": "7d432f", "belly": "e6cfa4", "crown": "d3a35e", "face": "e0b3a0", "nose": "d49c8c",
		"cheek": "e3b05c", "mantle": "d3a35e", "ear": "f1e8d8", "in": "ecc5b6", "arm": "9c5a38", "hand": "dba85a", "leg": "894a31", "foot": "dba85a", "tail": "84482f", "under": "93583c",
		"stripe": "e2b55e", "ring": "ecdcb8"},
	{"id": "dingiso", "name": "Dingiso", "back": "2e2829", "rump": "332c2c", "belly": "f1ebe0", "crown": "2e2829", "face": "332c2c", "nose": "3a3232",
		"star": "f1ebe0", "ear": "2e2829", "in": "7d6660", "arm": "302a2a", "hand": "292324", "leg": "332c2c", "foot": "292324", "tail": "302a2a", "under": "302a2a"},
]
const ABOUT := {"size": 0.70, "coat": "fur", "speed": 0.7, "stride": 0.42, "gait": "hop", "perch": true, "hidden": ["leaf"], "reach": 0.7}

const TRUNK := [Vector3(0, 0.150, -0.135), Vector3(0, 0.225, -0.105), Vector3(0, 0.345, -0.050), Vector3(0, 0.455, 0.020), Vector3(0, 0.520, 0.070)]
const GIRTH := [Vector2(0.140, 0.108), Vector2(0.192, 0.158), Vector2(0.192, 0.162), Vector2(0.162, 0.132), Vector2(0.116, 0.092)]
const TAIL := [Vector3(0, 0.135, -0.205), Vector3(0, -0.060, -0.265), Vector3(0, -0.300, -0.275), Vector3(0, -0.560, -0.265)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var rump := Color(k.rump)
	var belly := Color(k.belly)
	var crown := Color(k.crown)
	var face := Color(k.face)
	var m := a.kit
	# A heavy ball, low in the hips, in one curve from the tail to the crown.
	a.joint("body", Vector3(0, 0.14, -0.10))
	a.loft(TRUNK, GIRTH, func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := rump.lerp(back, smoothstep(0.15, 0.55, v))
		if k.has("mantle"):
			c = c.lerp(Color(k.mantle), smoothstep(0.62, 0.80, v))
		elif k.id == "bennett":
			c = c.lerp(crown, smoothstep(0.66, 0.90, v))
		c = c.lightened(0.05 * sin(p.y * 90.0 + p.x * 60.0) * sin(p.z * 80.0) + 0.03)
		return belly.lerp(c, smoothstep(-0.45, -0.05, up)), 14, 9)
	if k.has("stripe"):  # Two gold lines, one each side of the backbone.
		for s: float in [-1.0, 1.0]:
			var line := []
			for i in 5:
				line.append(_on_skin(TRUNK, GIRTH, lerpf(0.02, 0.84, i / 4.0), 0.5 + s * lerpf(0.040, 0.066, sin(i / 4.0 * PI))))
			a.loft(line, [0.007, 0.015, 0.017, 0.015, 0.007], Color(k.stripe), 4, 6)
	# Head: short and broad, bear-like, with a blunt nose, held a little down.
	a.joint("head", Vector3(0, 0.525, 0.055), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.592, 0.010), Vector3(0, 0.596, 0.090), Vector3(0, 0.577, 0.160), Vector3(0, 0.560, 0.205), Vector3(0, 0.554, 0.226)],
			[Vector2(0.092, 0.078), Vector2(0.118, 0.094), Vector3(0.098, 0.074, 0.074), Vector3(0.066, 0.049, 0.054), Vector3(0.054, 0.038, 0.044)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var ahead := p.z + (p.y - 0.60) * -0.25
				var c := crown.lerp(face, smoothstep(0.100, 0.135, ahead)).lerp(Color(k.nose), smoothstep(0.185, 0.22, ahead))
				if k.has("cheek"):
					c = c.lerp(Color(k.cheek), smoothstep(0.05, -0.55, up) * smoothstep(0.185, 0.14, p.z))
				if k.has("band"):  # A pale bonnet edge, over the brow, down the cheeks and under the chin.
					c = c.lerp(Color(k.band), smoothstep(0.022, 0.012, absf(ahead - 0.108)))
				if k.has("star"):
					c = c.lerp(Color(k.star), maxf(smoothstep(0.018, 0.009, absf(p.z - 0.188)), smoothstep(-0.55, -0.85, up)))
				return c, 14, 10)
	if k.has("star"):
		m.ball(Vector3(0, 0.672, 0.128), Vector3(0.020, 0.012, 0.022), Color(k.star), 7, 5)
	m.ball(Vector3(0, 0.577, 0.256), Vector3(0.028, 0.018, 0.014), Color("8d5f58") if k.id == "golden" else Figure.DARK, 7, 4)
	m.tube([Vector3(-0.056, 0.545, 0.222), Vector3(-0.026, 0.529, 0.258), Vector3(0, 0.537, 0.268), Vector3(0.026, 0.529, 0.258), Vector3(0.056, 0.545, 0.222)],
			[0.003, 0.004, 0.004, 0.004, 0.003], Color("4a3530") if k.id != "lumholtz" else Color("17120f"), 4, 7)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		a.joint("ear_l" if s < 0 else "ear_r", Vector3(s * 0.080, 0.655, 0.050), "head")
		m.ball(Vector3(s * 0.096, 0.672, 0.048), Vector3(0.036, 0.040, 0.020), Color(k.ear), 8, 5)
		m.ball(Vector3(s * 0.098, 0.669, 0.060), Vector3(0.024, 0.027, 0.012), Color(k["in"]), 6, 4)
	a.on("head")
	a.eyes(Vector3(0.079, 0.612, 0.160), 0.0215, null, Vector3(0.66, 0.16, 0.72))
	# Long thick arms, the hands on the bough between the feet.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0 else "r"
		a.joint("arm_" + side, Vector3(s * 0.125, 0.440, 0.050), "body")
		a.joint("fore_" + side, Vector3(s * 0.160, 0.290, 0.120), "arm_" + side)
		a.share("arm_" + side, "fore_" + side, func(p: Vector3) -> float: return smoothstep(0.330, 0.250, p.y))
		a.loft([Vector3(s * 0.110, 0.450, 0.040), Vector3(s * 0.152, 0.370, 0.090), Vector3(s * 0.156, 0.285, 0.130), Vector3(s * 0.124, 0.185, 0.180), Vector3(s * 0.090, 0.105, 0.210)],
				[0.066, 0.061, 0.052, 0.046, 0.036], func(_u: float, v: float, _p: Vector3) -> Color:
					var c := Color(k.arm)
					if k.has("mantle"):
						c = Color(k.mantle).lerp(c, smoothstep(0.1, 0.35, v))
					return c.lerp(Color(k.hand), smoothstep(0.76, 0.84, v)), 7, 8)
		a.on("fore_" + side)
		m.ball(Vector3(s * 0.082, 0.078, 0.222), Vector3(0.036, 0.040, 0.030), Color(k.hand), 6, 4)
		for i in 3:
			m.ball(Vector3(s * 0.082 + (i - 1) * 0.021, 0.044, 0.240), Vector3(0.0065, 0.024, 0.0075), Color("3a3130"), 5, 3)
	a.joint("leaf", Vector3(0.082, 0.070, 0.235), "fore_r")
	a.sheet(3, 5, func(u: float, v: float) -> Vector3: return Vector3(0.076 + (u - 0.5) * 0.090 * sin(PI * clampf(v + 0.04, 0.0, 1.0)), 0.085 - v * 0.115, 0.245 + v * 0.115 - absf(u - 0.5) * 0.02), Color("7b9446"))
	# Knees up beside the belly and broad short feet flat on the bough.
	for s: float in [-1.0, 1.0]:
		a.joint("leg_l" if s < 0 else "leg_r", Vector3(s * 0.125, 0.140, -0.090), "all")
		a.loft([Vector3(s * 0.130, 0.135, -0.105), Vector3(s * 0.158, 0.170, -0.010), Vector3(s * 0.165, 0.200, 0.075)], [0.098, 0.102, 0.068], Color(k.leg).lerp(rump, 0.35), 9, 4)
		a.loft([Vector3(s * 0.166, 0.195, 0.080), Vector3(s * 0.166, 0.110, 0.045), Vector3(s * 0.160, 0.045, 0.010)], [0.060, 0.050, 0.042], func(_u: float, v: float, _p: Vector3) -> Color: return Color(k.leg).lerp(Color(k.foot), smoothstep(0.6, 0.85, v)), 6, 3)
		a.loft([Vector3(s * 0.158, 0.038, -0.020), Vector3(s * 0.160, 0.034, 0.080), Vector3(s * 0.156, 0.026, 0.160)], [Vector2(0.042, 0.038), Vector2(0.050, 0.031), Vector2(0.043, 0.023)], Color(k.foot), 7, 3)
	# An even furry rope, not a kangaroo's taper.
	a.bend("tail", TAIL, "body")
	a.loft(TAIL, [0.048, 0.041, 0.039, 0.036], func(u: float, v: float, _p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var c := Color(k.tail)
		if k.has("ring"):
			return c.lerp(Color(k.ring), smoothstep(-0.1, 0.35, sin(v * TAU * 6.0 - 0.6)) * smoothstep(0.08, 0.16, v))
		if k.id == "bennett":
			c = Color("8f5a3c").lerp(Color(k.under), smoothstep(0.16, 0.20, v)).lerp(c, smoothstep(0.32, 0.37, v))
		return Color(k.under).lerp(c, smoothstep(-0.25, 0.10, up) * smoothstep(0.80, 0.66, v)), 6 if k.has("ring") else 7, 20 if k.has("ring") else 11)


## A place on the skin of a loft: `t` along it and `u` round it.
static func _on_skin(path: Array, sizes: Array, t: float, u: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(x), path.size() - 2)
	var last := path.size() - 1
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	var c := a.cubic_interpolate(b, path[i - 1] if i > 0 else a * 2.0 - b, path[i + 2] if i + 2 <= last else b * 2.0 - a, x - i)
	var r := (sizes[i] as Vector2).cubic_interpolate(sizes[i + 1], sizes[maxi(i - 1, 0)], sizes[mini(i + 2, last)], x - i)
	var n := (b - a).normalized().cross(Vector3.RIGHT)
	return c + Vector3.RIGHT * sin(u * TAU) * r.x + n * Figure.up_of(u) * r.y


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # A slow heavy hop, leaning forward, the tail up and clear of the ground.
			var k := fposmod(a.way / ABOUT.stride, 1.0)
			var up := Animal.arc(clampf(k / 0.7, 0.0, 1.0))
			a.slide("all", Vector3(0, 0.085 * up, 0))
			a.tilt("body", Vector3(0.34 - 0.13 * sin(k * TAU), 0, 0))
			a.tilt("head", Vector3(-0.28 + 0.10 * sin(k * TAU), 0, 0))
			for side: String in ["l", "r"]:
				a.tilt("leg_" + side, Vector3(0.55 * up, 0, 0))
				a.tilt("arm_" + side, Vector3(-0.42 - 0.20 * up, 0, 0))
				a.tilt("fore_" + side, Vector3(-0.35, 0, 0))
			a.curl("tail", Vector3(1.75 + 0.25 * up, 0, 0))
		"habit":  # A leaf in one hand, eaten slowly, while it looks at nothing much.
			a.breathe()
			var bite := smoothstep(0.35, 0.6, sin(t * 1.5 - 0.6)) * 0.35
			var chew := sin(a.clock * 17.0) * (1.0 - bite)
			a.tilt("arm_r", Vector3(-0.30, 0, 0))
			a.tilt("fore_r", Vector3(-1.86 + bite, -0.42, 0))
			a.tilt("head", Vector3(0.05 + 0.022 * chew, 0.10, 0.02 * chew))
			a.tilt("tail_1", Vector3(0, 0, 0.05 * sin(a.clock * 0.9)))
			a.show_part("leaf")
		"gentle":  # Leans down over the edge of the bough and turns its head to have a look at you.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			a.tilt("body", Vector3(0.52 * k, 0, 0))
			a.watch("head", 0.4 * k)
			a.tilt("head", Vector3(0.12 * k, 0, 0.75 * k * smoothstep(0.6, 1.4, t)))
			for side: String in ["l", "r"]:
				a.tilt("arm_" + side, Vector3(-1.34 * k, 0, 0))  # Elbows bend, so that the hands stay on the bough.
				a.tilt("fore_" + side, Vector3(1.05 * k, 0, 0))
				a.tilt("ear_" + side, Vector3(0, 0, 0.15 * k * a.chance(floorf(a.clock * 1.5))))
		"sleep":  # Folded forward with its nose on its chest.
			a.shut = true
			a.breathe("body", 0.03, 0.2)
			a.tilt("body", Vector3(0.16, 0, 0))
			a.tilt("head", Vector3(0.62, 0, 0.08))
			for side: String in ["l", "r"]:
				a.tilt("arm_" + side, Vector3(-0.16, 0, 0))
				a.tilt("ear_" + side, Vector3(0.2, 0, -0.45 if side == "r" else 0.45))
		_:
			a.usual(what, t)
			a.tilt("tail_1", Vector3(0, 0, 0.05 * sin(a.clock * 0.7)))
			a.tilt("tail_2", Vector3(0, 0, 0.06 * sin(a.clock * 0.7 - 0.8)))
			for side: String in ["l", "r"]:
				a.tilt("ear_" + side, Vector3(0, 0.3 * a.chance(floorf(a.clock * 0.7) + (0.5 if side == "l" else 0.0)), 0))
