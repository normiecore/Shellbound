extends RefCounted
## A dragonfly: two huge eyes, a deep chest that leans back, a long thin tail and four stiff glassy wings that are never folded.

const KINDS := [
	{"id": "scarlet", "name": "Scarlet percher", "chest": "a63e32", "chest_low": "8d3d33", "tail": "b83e2e", "mark": "8f2c24", "tip": "a83226", "eye": "7e3029", "eye_low": "a8634c", "face": "9c4436",
			"wing": "d9ddd3", "vein": "6b5148", "base": "cf9a52", "spot": "8a6a3c", "long": 0.092, "fat": 1.0},
	{"id": "straw", "name": "Scarlet percher, female", "chest": "b09a5e", "chest_low": "cdbb86", "tail": "c9ac5c", "mark": "5a4a34", "tip": "8a744a", "eye": "7b5a48", "eye_low": "bcae8c", "face": "d2c290",
			"wing": "dcdfd2", "vein": "70604c", "base": "d6b468", "spot": "9a7f48", "long": 0.090, "fat": 1.05},
	{"id": "blue", "name": "Blue skimmer", "chest": "7990a6", "chest_low": "66798c", "tail": "8ba4bb", "mark": "8ba4bb", "tip": "2c2c36", "eye": "3a4552", "eye_low": "7a868a", "face": "a9a48e",
			"wing": "dbe0de", "vein": "4a4a50", "base": "b9b196", "spot": "4c4038", "long": 0.100, "fat": 1.12},
	{"id": "emperor", "name": "Australian emperor", "chest": "8d9a72", "chest_low": "a3a888", "tail": "c8ae58", "mark": "3c322c", "tip": "463a30", "eye": "7f8a50", "eye_low": "aaa468", "face": "c0ae62",
			"wing": "dcdfd2", "vein": "574c3c", "base": "d3c288", "spot": "a88c4a", "long": 0.112, "fat": 0.92},
	{"id": "graphic", "name": "Graphic flutterer", "chest": "3d4a40", "chest_low": "35403a", "tail": "33363a", "mark": "33363a", "tip": "2a2a30", "eye": "5a3230", "eye_low": "7d5648", "face": "4e5c4a",
			"wing": "d6a83e", "vein": "8a6530", "base": "4a2f24", "spot": "4a2f24", "long": 0.076, "fat": 0.95},
]
const ABOUT := {"size": 0.17, "coat": "smooth", "speed": 1.6, "gait": "walk", "only_flies": true, "perch": true, "reach": 0.4}

const UP := 0.030  ## How high it stands.
const ACROSS := [0.0, 0.12, 0.32, 0.36, 0.40, 0.64, 0.68, 0.72, 1.0]  ## Lines from the front edge of a wing to the back.
const VEINS := [0, 3, 6]
const ALONG := [0.0, 0.14, 0.30, 0.455, 0.48, 0.505, 0.68, 0.80, 0.83, 0.89, 0.92, 0.97, 1.0]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var chest := Color(k.chest)
	var low := Color(k.chest_low)
	var fat: float = k.fat
	var long: float = k.long
	var m := a.kit
	a.joint("body", Vector3(0, UP, 0.018))
	# The chest leans back, so that the legs come out in front and the wings behind.
	a.loft([Vector3(0, UP + 0.002, -0.008), Vector3(0, UP + 0.003, 0.012), Vector3(0, UP + 0.001, 0.034), Vector3(0, UP + 0.001, 0.044)],
			[Vector2(0.0070, 0.0085) * fat, Vector2(0.0108, 0.0138) * fat, Vector2(0.0088, 0.0100) * fat, 0.0045], func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := low.lerp(chest, smoothstep(-0.5, 0.1, up))
				if id in ["emperor", "straw"]:  # A dark slanting stripe on each side.
					c = c.lerp(Color(k.mark), 0.55 * smoothstep(0.22, 0.05, absf(up - 0.15 + (v - 0.5) * 1.6)))
				return c, 8, 6)
	# Tail in ten rings, with the marks of its kind.
	var tail_ := Color(k.tail)
	var path := [Vector3(0, UP + 0.003, -0.002), Vector3(0, UP + 0.003, -0.002 - long * 0.26), Vector3(0, UP + 0.001, -0.002 - long * 0.62), Vector3(0, UP, -0.002 - long)]
	var sizes := [Vector2(0.0060, 0.0062), Vector2(0.0062, 0.0050), Vector2(0.0062, 0.0046), Vector2(0.0028, 0.0026)]
	if id == "emperor":  # A thin waist and an even tail.
		sizes = [Vector2(0.0072, 0.0070), Vector2(0.0040, 0.0044), Vector2(0.0050, 0.0046), Vector2(0.0036, 0.0030)]
	a.bend("tail", path, "body")
	a.loft(path, sizes.map(func(r: Vector2) -> Vector2: return r * fat), func(u: float, v: float, _p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var ring := roundi(v * 18.0)
		var c := tail_.lerp(Color(k.tip), smoothstep(0.80, 0.88, v))
		if id == "emperor":
			c = c.lerp(Color(k.mark), 0.92 * (smoothstep(0.55, 0.95, up) if ring % 3 != 0 else 0.8) * smoothstep(0.06, 0.16, v))
		elif id == "straw":
			c = c.lerp(Color(k.mark), 0.8 * smoothstep(0.40, 0.15, absf(up - 0.40)) * smoothstep(0.08, 0.2, v))
		elif ring % 3 == 0:
			c = c.darkened(0.13)
		return c, 6, 14)
	m.glow = Figure.FACE
	a.joint("head", Vector3(0, UP + 0.001, 0.044), "body")
	m.ball(Vector3(0, UP - 0.0030, 0.0535), Vector3(0.0100, 0.0088, 0.0088), Color(k.face), 8, 6)
	var eye := Color(k.eye)
	var eye_low := Color(k.eye_low)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.0060, UP + 0.0024, 0.0505)
		m.ball(at, Vector3(0.0094, 0.0098, 0.0094), func(_u: float, _v: float, p: Vector3) -> Color:
			return eye_low.lerp(eye, smoothstep(-0.0060, 0.0010, p.y - at.y)), 9, 6)
		m.ball(at + Vector3(s * 0.0042, 0.0054, 0.0060), 0.0017, Figure.GLINT, 5, 3)
	m.glow = 0.0
	# The hind wings are broader at the root. Each pair beats by itself.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.joint("wing_" + side, Vector3(s * 0.006, UP + 0.0135 * fat, 0.018), "body")
		_wing(a, k, s, Vector3(s * 0.004, UP + 0.0130 * fat, 0.018), 0.101 if id != "graphic" else 0.094, false)
		a.joint("tip_" + side, Vector3(s * 0.006, UP + 0.0120 * fat, 0.002), "body")
		_wing(a, k, s, Vector3(s * 0.004, UP + 0.0115 * fat, 0.002), 0.096 if id != "graphic" else 0.088, true)
	a.joint("legs", Vector3(0, UP - 0.006, 0.026), "all")
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var z := 0.034 - j * 0.007
			m.tube([Vector3(s * 0.004, UP - 0.007, z), Vector3(s * (0.015 + 0.002 * j), UP * 0.62, z + 0.010 - 0.008 * j), Vector3(s * (0.012 + 0.003 * j), 0.0010, z + 0.017 - 0.014 * j)],
					[0.0014, 0.0011, 0.0008], Color("37302e") if id != "scarlet" else Color("7a3a30"), 3, 3)


## One wing: a pale sheet with its veins drawn as narrow lines, a dark front edge and the mark near the tip.
static func _wing(a: Animal, k: Dictionary, s: float, root: Vector3, span: float, hind: bool) -> void:
	var clear := Color(k.wing)
	var vein := Color(k.vein)
	var base := Color(k.base)
	var spot := Color(k.spot)
	var id: String = k.id
	var wide := 0.0265 if not hind else 0.0310
	if id == "graphic":
		wide *= 1.28
		a.kit.glow = -1.9  # Matt, or the sky in them hides the gold.
	a.sheet(ALONG.size() - 1, ACROSS.size() - 1, func(u: float, v: float) -> Vector3:
		var x: float = ALONG[roundi(u * (ALONG.size() - 1))]
		var w: float = ACROSS[roundi(v * (ACROSS.size() - 1))]
		var round_ := sqrt(maxf(1.0 - pow(x, 6.0), 0.012))
		var deep := wide * (lerpf(0.42, 1.0, smoothstep(0.0, 0.42, x)) if not hind else lerpf(0.80, 1.0, smoothstep(0.0, 0.24, x)) * lerpf(1.0, 0.84, smoothstep(0.4, 1.0, x))) * round_
		var front := 0.0045 + 0.0035 * sin(PI * x * 0.9) - 0.0060 * pow(x, 3.0) - 0.38 * wide * (1.0 - round_)
		return root + Vector3(s * span * x, 0.0045 * sin(PI * x * 0.8) + 0.0004 * sin(w * PI * 5.0), front - deep * w), func(u: float, v: float, _p: Vector3) -> Color:
			var i := roundi(u * (ALONG.size() - 1))
			var j := roundi(v * (ACROSS.size() - 1))
			var c := clear
			if id == "graphic":  # Gold, with brown laid over it in patches.
				if (i <= 1 and j > 1) or (i in [3, 4, 5] and j <= 4) or (i in [3, 4] and j > 4 and hind) or (i in [7, 8] and j > 2) or i >= 10:
					c = base
			elif i == 0 or (i == 1 and hind and j > 2):
				c = clear.lerp(base, 0.85)
			if i in [8, 9] and j <= 1:
				return spot
			if j == 0:
				return vein if id != "emperor" else Color("c9ad4c")
			if j in VEINS:
				return c.lerp(vein, 0.95)
			return c.lerp(vein, 0.75 if (i == 4 and id != "graphic") or i == 12 else (0.4 if j == 8 else 0.0)))
	a.kit.glow = 0.0


## Sets all four wings: `up` lifts the tips and `ahead` swings them forward. `up2` and `ahead2` are for the back pair.
static func _hold(a: Animal, up: float, ahead: float, up2: float, ahead2: float) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("wing_l" if s < 0.0 else "wing_r", Vector3(0, -s * ahead, s * up))
		a.tilt("tip_l" if s < 0.0 else "tip_r", Vector3(0, -s * ahead2, s * up2))


## Front and back pairs beat in turn, which is how it can stand still in the air.
static func _beat(a: Animal, k := 1.0) -> void:
	var turns := a.clock * TAU * 13.0
	_hold(a, (0.10 + 0.42 * sin(turns)) * k, 0.05 * k, (0.10 + 0.42 * sin(turns - 2.4)) * k, 0.0)
	a.tilt("legs", Vector3(0.9 * k, 0, 0))
	a.slide("legs", Vector3(0, 0.006, -0.004) * k)
	a.swell("legs", Vector3.ONE * lerpf(1.0, 0.65, k))


static func act(a: Animal, what: String, t: float) -> void:
	var look_ := func(much: float) -> void:  # Quick turns of the head, like a small lamp being aimed.
		var beat := a.clock / 1.1
		var n := floorf(beat)
		var turn := lerpf(a.chance(n), a.chance(n + 1.0), smoothstep(0.0, 0.10, beat - n))
		a.tilt("head", Vector3(0.12 * turn, 0.55 * turn, 0.30 * a.chance(n + 0.5) * smoothstep(0.0, 0.10, beat - n)) * much)
	match what:
		"fly", "go", "run":  # Hangs dead still, darts, and hangs dead still somewhere else.
			_beat(a)
			var beat := a.clock / 1.7
			var n := floorf(beat)
			var from := Vector3(a.chance(n) * 0.07, a.chance(n + 0.3) * 0.035, a.chance(n + 0.6) * 0.06)
			var to := Vector3(a.chance(n + 1.0) * 0.07, a.chance(n + 1.3) * 0.035, a.chance(n + 1.6) * 0.06)
			var dart := smoothstep(0.0, 0.13, beat - n)
			a.slide("all", from.lerp(to, dart))
			var hard := sin(PI * dart)
			a.tilt("all", Vector3(0.30 * hard, 0.5 * lerpf(a.chance(n + 0.4), a.chance(n + 1.4), dart), clampf((from.x - to.x) * 5.0, -0.5, 0.5) * hard))
			a.curl("tail", Vector3(-0.06 - 0.12 * hard, 0, 0))
		"habit":  # On guard: wings swung forward, tail up in the air, and nothing moving but its head.
			var up := smoothstep(0.0, 0.8, t)
			var notch := 0.5 * (smoothstep(1.2, 1.3, t) + smoothstep(2.3, 2.4, t))
			_hold(a, -0.12 * up - 0.05 * notch, (0.36 + 0.20 * notch) * up, -0.09 * up - 0.05 * notch, (0.28 + 0.18 * notch) * up)
			a.tilt("body", Vector3(0.24 * up, 0, 0))
			a.slide("body", Vector3(0, 0.004, 0) * up)
			a.curl("tail", Vector3(0.85 * up + 0.05 * sin(a.clock * 1.3), 0, 0))
			a.tilt("head", Vector3(-0.22 * up, 0, 0))
			look_.call(up)
		"gentle":  # Hangs level with your eyes, looks at you, then settles on your side of the stalk.
			var air := smoothstep(0.0, 0.35, t) * smoothstep(2.3, 1.9, t)
			var down := Animal.during(t, 2.3, 3.75, 0.35)
			if air > 0.0:
				_beat(a, air)
			else:
				_hold(a, -0.16 * down, 0.34 * down, -0.12 * down, 0.26 * down)
			var side := 0.0
			if a.near != Vector3.INF:
				side = clampf(atan2(a.near.x, a.near.z), -1.2, 1.2)
			a.slide("all", Vector3(sin(side) * 0.05, 0.13, cos(side) * 0.05) * air)
			a.tilt("all", Vector3(-0.10 * air, side * smoothstep(0.1, 0.5, t) * smoothstep(4.0, 3.6, t), 0))
			a.tilt("head", Vector3(0, 0, 0.38 * down * (1.0 if t < 3.0 else -1.0) * smoothstep(0.0, 0.12, absf(t - 3.0))))
		"sleep":  # Hangs its tail and its wings.
			_hold(a, -0.16, -0.10, -0.14, -0.14)
			a.curl("tail", Vector3(-0.22, 0, 0))
			a.tilt("head", Vector3(0.22, 0, 0))
			a.breathe("body", 0.012, 0.2)
		"wary":
			_hold(a, 0.16, 0.0, 0.14, 0.0)
			a.watch("head", 0.8, 0.8)
		_:
			var flick := maxf(0.0, a.chance(floorf(a.clock * 0.7))) * 0.16
			_hold(a, 0.02 - flick * 0.5, 0.10 + flick, 0.02 - flick * 0.4, 0.05 + flick)
			a.curl("tail", Vector3(0.05 * sin(a.clock * 1.5), 0, 0))  # Pumps its tail as it breathes.
			look_.call(1.0)
