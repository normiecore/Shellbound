extends RefCounted
## A peacock spider: a jumping spider no bigger than a grain of rice, square in front, with two eyes like headlamps and a
## painted sheet folded down round its tail end that it puts up like a fan. The female is plain, and larger behind.

const KINDS := [
	{"id": "volans", "name": "Rainbow peacock spider", "coat": "6b5a4c", "stripe": "a0563f", "pale": "d9cdb2", "face": "c98f62", "leg": "8a7460", "ring": "d3c6ab", "brush": "2c2830", "sock": "f0e8d8",
			"fold": "5d9a94", "edge": "d8d2b2", "belly": "bfae92"},
	{"id": "speciosus", "name": "Coastal peacock spider", "coat": "57483f", "stripe": "8d6a4a", "pale": "cdbb9b", "face": "c9a67e", "leg": "6e594a", "ring": "bda988", "brush": "221e27", "sock": "221e27",
			"fold": "4c78ad", "edge": "dd8436", "belly": "a98f74"},
	{"id": "nigromaculatus", "name": "Black-spotted peacock spider", "coat": "6f6358", "stripe": "8c7b6a", "pale": "e2dac8", "face": "e3d9c6", "leg": "847567", "ring": "d8cebb", "brush": "39323a", "sock": "ece4d6",
			"fold": "4f8fc4", "edge": "ded8ca", "belly": "b7a993"},
	{"id": "female", "name": "Brown female", "coat": "8a715a", "stripe": "a58a6c", "pale": "d8c6a6", "face": "d9c3a0", "leg": "a48b6e", "ring": "7b6350", "brush": "a48b6e", "sock": "8a715a",
			"fold": "8f7760", "edge": "c9b492", "belly": "c9b492"},
]
const ABOUT := {"size": 0.11, "speed": 0.16, "gait": "hop", "stride": 0.085, "leap": 0.030, "hidden": ["fan"], "reach": 0.25}

const UP := 0.024  ## The middle of the body.
const FUR := -1.9  ## Set kit.glow to this for fur, which has no shine.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var m := a.kit
	m.stuff = "skin"
	var she: bool = k.id == "female"
	var coat := Color(k.coat)
	var stripe := Color(k.stripe)
	var pale := Color(k.pale)
	a.joint("body", Vector3(0, UP, 0))
	# The front half: a tall, square-shouldered box with a flat face.
	m.glow = FUR
	a.loft([Vector3(0, UP - 0.001, -0.014), Vector3(0, UP + 0.002, 0.004), Vector3(0, UP + 0.003, 0.022), Vector3(0, UP + 0.0025, 0.033)],
			[Vector3(0.0165, 0.0110, 0.0120), Vector3(0.0215, 0.0165, 0.0135), Vector3(0.0215, 0.0175, 0.0140), Vector3(0.0195, 0.0145, 0.0135)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := coat
				if up > 0.95:  # Dark down the middle, with a coloured stripe either side.
					c = coat if v < 0.75 else stripe
				elif up > 0.80:
					c = stripe if v > 0.30 else coat.lerp(stripe, 0.5)
				elif up > 0.35:
					c = coat.darkened(0.12) if v < 0.75 else stripe
				elif up > -0.20:  # A pale line low along each side.
					c = pale
				else:
					c = coat.darkened(0.25)
				return c, 12, 7, Vector3.RIGHT, 0.45)
	_face(a, k)
	# The tail end, on its own joint so that it can be tipped up.
	a.joint("tail", Vector3(0, UP, -0.013), "body")
	m.glow = FUR
	var fat := 1.18 if she else 1.0
	var fold := Color(k.fold)
	var edge := Color(k.edge)
	a.loft([Vector3(0, UP + 0.001, -0.014), Vector3(0, UP + 0.002, -0.030), Vector3(0, UP, -0.044 - (0.004 if she else 0.0)), Vector3(0, UP - 0.003, -0.056 - (0.006 if she else 0.0))],
			[Vector3(0.0125, 0.0100, 0.0110) * fat, Vector3(0.0185, 0.0140, 0.0150) * fat, Vector3(0.0165, 0.0130, 0.0130) * fat, Vector3(0.0070, 0.0060, 0.0060) * fat],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := -Figure.up_of(u)  # It is drawn from front to back, which turns it over.
				if up < -0.35:
					return Color(k.belly)
				if she:  # Chevrons down the middle.
					return pale.lerp(coat, 0.25) if up > 0.8 and roundi(v * 11.0) % 3 == 0 else (coat if up > 0.2 else coat.lerp(pale, 0.45))
				# The painted plate, with its flaps wrapped down round the sides.
				if up > 0.80:
					return fold.lerp(stripe, 0.55 if k.id == "volans" and roundi(v * 11.0) % 3 == 0 else 0.0)
				return fold.darkened(0.12) if up > 0.25 else edge, 11, 7, Vector3.RIGHT, 0.6)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.003, UP - 0.004, -0.055 - (0.006 if she else 0.0)), Vector3(s * 0.004, UP - 0.005, -0.063 - (0.006 if she else 0.0))], [0.0022, 0.0012], coat.darkened(0.2), 4, 1)
	m.glow = 0.0
	_fan(a, k)
	_legs(a, k)


static func _face(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	var face := Color(k.face)
	a.joint("head", Vector3(0, UP + 0.002, 0.014), "body")
	m.glow = Figure.FACE
	# A furry brow and cheeks round the big eyes.
	m.ball(Vector3(0, UP + 0.0015, 0.0335), Vector3(0.0205, 0.0140, 0.0062), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color(k.stripe).lerp(face, smoothstep(0.012, 0.006, p.y - UP)).lerp(Color(k.pale), smoothstep(-0.003, -0.009, p.y - UP)), 11, 7)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.0079, UP + 0.0040, 0.0365)
		m.ball(at, Vector3(0.0078, 0.0078, 0.0058), Color("231d27"), 10, 6)
		m.ball(at + Vector3(s * 0.0004, -0.0018, 0.0036), Vector3(0.0050, 0.0044, 0.0024), Color("4a5c63"), 7, 4)  # Light in the depths of it.
		m.ball(at + Vector3(s * 0.0002, 0.0002, 0.0044), Vector3(0.0046, 0.0044, 0.0021), Color("1b161f"), 7, 4)
		m.ball(at + Vector3(-0.0022, 0.0032, 0.0052), 0.0018, Figure.GLINT, 5, 3)
		var side := Vector3(s * 0.0186, UP + 0.0068, 0.0320)
		m.ball(side, 0.0040, Color("231d27"), 7, 4)
		m.ball(side + Vector3(s * 0.0010, 0.0018, 0.0029), 0.0010, Figure.GLINT, 4, 2)
		m.ball(Vector3(s * 0.0178, UP + 0.0125, 0.0120), 0.0032, Color("231d27"), 6, 4)
	# Two furry feelers held in front of the mouth.
	for s: float in [-1.0, 1.0]:
		a.joint("palp_l" if s < 0.0 else "palp_r", Vector3(s * 0.0085, UP - 0.007, 0.034), "head")
		m.glow = FUR
		m.tube([Vector3(s * 0.0090, UP - 0.0060, 0.0335), Vector3(s * 0.0085, UP - 0.0075, 0.0425), Vector3(s * 0.0068, UP - 0.0145, 0.0445)], [0.0026, 0.0032, 0.0024], Color(k.pale), 5, 4)
	m.glow = 0.0


## The fan, drawn as it stands when it is up: a rounded sheet across the body, seen from in front. The colours face forward.
static func _fan(a: Animal, k: Dictionary) -> void:
	if k.id == "female":
		return
	var id: String = k.id
	a.joint("fan", Vector3(0, UP + 0.004, -0.012), "body")
	var nu := 16
	var nv := 8
	a.sheet(nu, nv, func(u: float, v: float) -> Vector3: return _on_fan(id, u * 2.0 - 1.0, v), func(u: float, v: float, _p: Vector3) -> Color:
		var i := absi(roundi(u * nu) - nu / 2)  # 0 in the middle, 8 at the edge.
		var j := roundi(v * nv)
		if id == "volans":  # Green-blue ground with red bars down it, blue in the middle, and pale flaps.
			if i >= 7:
				return Color("d5cfac")
			if j == nv:
				return Color("b04a38")
			if i in [2, 5]:
				return Color("b8483a")
			if i <= 1:
				return Color("3f6fa8") if j > 1 else Color("b8483a")
			return Color("6fa58c") if i in [3, 4] else Color("8fb48e")
		if id == "speciosus":  # Blue with dark red bars, and a deep orange fringe down both sides.
			if i >= 7:
				return Color("e08a36") if i == 7 else Color("eaa14c")
			if i in [2, 5]:
				return Color("8a3340")
			return Color("3f78b5") if j < nv else Color("5b93c2")
		if i == 8 or j == nv:  # Shining blue, with a cream fringe.
			return Color("e8e0cf")
		return Color("3f86c6").lerp(Color("5f6fc0"), 0.7 * float(i) / 7.0))
	if id == "nigromaculatus":  # Black spots, in two arcs.
		for at: Vector2 in [Vector2(0.0, 0.56), Vector2(0.19, 0.80), Vector2(0.34, 0.52), Vector2(0.52, 0.78), Vector2(0.80, 0.70)]:
			for s: float in ([-1.0, 1.0] if at.x > 0.0 else [1.0]):
				a.sheet(7, 1, func(u: float, v: float) -> Vector3:
					return _on_fan(id, at.x * s + cos(u * TAU) * 0.050 / at.y * v, at.y + sin(u * TAU) * 0.085 * v) + Vector3(0, 0.0004, 0.0016), Color("241f2a"))


## `x` is -1 to 1 across, `v` 0 at the root and 1 at the top.
static func _on_fan(id: String, x: float, v: float) -> Vector3:
	# Rounded all over, with the root low in the middle and the flaps reaching out and a little down at the sides.
	var wide := 0.046 if id != "speciosus" else 0.041
	var high := 0.048 if id != "speciosus" else 0.053
	var flat := 2.5 if id != "nigromaculatus" else 2.15
	var way := Vector2(sin(x * 1.90), cos(x * 1.90))
	way /= pow(pow(absf(way.x), flat) + pow(absf(way.y), flat), 1.0 / flat)
	return Vector3(way.x * wide * v, UP + 0.012 + way.y * high * v, -0.0140 - 0.007 * v * maxf(way.y, 0.0) + 0.004 * way.x * way.x * v)


static func _legs(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	var leg := Color(k.leg)
	var ring := Color(k.ring)
	var she: bool = k.id == "female"
	m.glow = FUR
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.joint("legs_" + side, Vector3(s * 0.014, UP - 0.006, 0.006), "all")
		for j in 4:
			var z: float = [0.022, 0.014, 0.001, -0.007][j]
			var ahead: float = [0.024, 0.008, -0.018, -0.034][j]
			var out: float = [0.017, 0.024, 0.030, 0.022][j]
			var fat: float = [0.0052, 0.0044, 0.0040, 0.0044][j]
			var third := j == 2
			if third:
				a.joint("wave_" + side, Vector3(s * 0.016, UP - 0.006, z), "all")
			else:
				a.on("legs_" + side)
			var last := Vector3(s * (0.018 + out), 0.0018, z + ahead)
			m.tube([Vector3(s * 0.013, UP - 0.007, z), Vector3(s * (0.017 + out * 0.45), UP + 0.001, z + ahead * 0.40), Vector3(s * (0.018 + out * 0.88), 0.0085, z + ahead * 0.85), last],
					[fat, fat, fat * 0.72, fat * 0.42], func(_u: float, v: float, _p: Vector3) -> Color:
						var row := roundi(v * 8.0)
						if third and not she:
							return Color(k.sock) if row >= 7 else (Color(k.brush) if row >= 5 else leg)
						return ring if row in [3, 6] else leg, 5, 6)
	m.glow = 0.0


## Little steps on the spot or sideways: the feet of each side go in turn.
static func _patter(a: Animal, much: float) -> void:
	for s: float in [-1.0, 1.0]:
		var b := sin(a.clock * TAU * 3.4 + (0.0 if s < 0.0 else PI))
		a.slide("legs_l" if s < 0.0 else "legs_r", Vector3(0.0025 * b, 0.0035 * maxf(b, 0.0), 0) * much)


## The third legs: 0 on the ground, 1 straight up with the feet in the air.
static func _raise(a: Animal, l: float, r: float) -> void:
	a.tilt("wave_l", Vector3(-0.10 * l, 0.62 * l, -1.42 * l))
	a.tilt("wave_r", Vector3(-0.10 * r, -0.62 * r, 1.42 * r))
	a.swell("wave_l", Vector3.ONE * (1.0 + 0.30 * l))
	a.swell("wave_r", Vector3.ONE * (1.0 + 0.30 * r))


static func _feel(a: Animal, much := 1.0) -> void:
	var on := smoothstep(-0.1, 0.4, a.chance(floorf(a.clock * 0.9)))
	for s: float in [-1.0, 1.0]:
		a.tilt("palp_l" if s < 0.0 else "palp_r", Vector3(0.28 * sin(a.clock * 17.0 + s) * on * much, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	var she: bool = KINDS[a.kind].id == "female"
	match what:
		"go", "run":  # Stops, gathers itself, and is somewhere else.
			var k := fposmod(a.way / float(ABOUT.stride), 1.0)
			_leap(a, k, 1.0)
		"habit":
			if she:  # She has no fan. She looks one way, turns, and looks the other.
				_patter(a, 0.7 * absf(cos(t * 1.1)))
				a.tilt("all", Vector3(0, 0.9 * sin(t * 1.1), 0))
				a.tilt("body", Vector3(-0.20 - 0.05 * sin(t * 2.3), 0, 0.10 * sin(t * 1.7)))
				_feel(a, 2.0)
				return
			var up := smoothstep(0.0, 0.9, t)
			var side := sin(t * 1.25)  # Along one way, a stop, along the other.
			var at := signf(side) * pow(absf(side), 0.7)
			a.show_part("fan", smoothstep(0.0, 0.8, t))
			a.slide("all", Vector3(0.034 * at * up, 0, 0))
			_patter(a, absf(cos(t * 1.25)) * up)
			var beat := sin(a.clock * TAU * 1.5)
			_raise(a, up * (0.86 + 0.16 * beat), up * (0.86 + 0.16 * beat))
			a.tilt("fan", Vector3(0.06 * sin(a.clock * 26.0) * Animal.during(fposmod(t, 3.1), 2.0, 2.8, 0.15), 0, 0.20 * sin(t * 2.5)) * up)
			a.tilt("tail", Vector3(1.15 * up, 0, 0))  # The fan is the top of its tail end, so the rest stands behind it.
			a.slide("tail", Vector3(0, 0, -0.008 * up))
			a.swell("tail", Vector3(1.0 - 0.20 * up, 1.0 - 0.45 * up, 1.0 - 0.25 * up))
			a.tilt("body", Vector3(-0.10 * up, -0.10 * at * up, 0.05 * at * up))
			_feel(a, 1.4)
		"gentle":  # Turns to see you properly with its best eyes, first one way, then the other, and hops once nearer.
			var k := Animal.during(t, 0.0, 3.8, 0.5)
			var to_ := 0.32 * Animal.during(t, 0.4, 1.1, 0.2) - 0.32 * Animal.during(t, 1.0, 1.8, 0.2)
			a.tilt("body", Vector3(-0.26 * k, 0, to_))
			a.watch("body", 0.7 * k, 0.8)
			var hop := clampf((t - 2.0) / 0.32, 0.0, 1.0)
			var back := smoothstep(3.3, 3.9, t)
			_leap(a, hop * 0.72, 1.0 if hop > 0.0 and hop < 1.0 else 0.0)
			a.slide("all", Vector3(0, 0, 0.055 * hop * (1.0 - back)))
			_patter(a, back * (1.0 - smoothstep(3.7, 3.95, t)))
			_feel(a, 1.8 * k)
		"sleep":  # Legs drawn in all round, and down flat.
			for s: float in [-1.0, 1.0]:
				for part: String in ["legs_", "wave_"]:
					a.swell(part + ("l" if s < 0.0 else "r"), Vector3(0.80, 1.0, 0.84))
			a.slide("body", Vector3(0, -0.0065, 0))
			for palp: String in ["palp_l", "palp_r"]:
				a.tilt(palp, Vector3(0.35, 0, 0))
			a.breathe("tail", 0.025, 0.25)
		"wary":
			a.slide("body", Vector3(0, -0.003, 0))
			a.tilt("body", Vector3(-0.12, 0, 0))
			a.watch("body", 0.8, 0.6)
		_:  # Its big eyes can't turn, so it turns all of itself: a quick swivel, then quite still.
			a.breathe("tail", 0.018, 0.8)
			var beat := a.clock / 1.9
			var n := floorf(beat)
			var move := smoothstep(0.0, 0.10, beat - n)
			a.tilt("all", Vector3(0, 0.55 * lerpf(a.chance(n), a.chance(n + 1.0), move), 0))
			a.tilt("body", Vector3(-0.10 + 0.12 * lerpf(a.chance(n + 0.5), a.chance(n + 1.5), move), 0, 0))
			_patter(a, sin(move * PI))
			_feel(a)


## One jump: crouch, a long low arc with the front legs out and the back legs trailing, and down.
static func _leap(a: Animal, k: float, much: float) -> void:
	var up := Animal.arc(clampf(k / 0.72, 0.0, 1.0))
	var down := smoothstep(0.72, 0.80, k) * smoothstep(1.0, 0.90, k)
	a.slide("all", Vector3(0, float(ABOUT.leap) * up, 0) * much)
	a.slide("body", Vector3(0, -0.005 * down, 0) * much)
	a.tilt("body", Vector3(-0.30 * sin(clampf(k / 0.72, 0.0, 1.0) * TAU + 0.5) * up, 0, 0) * much)
	for side: String in ["l", "r"]:
		a.swell("legs_" + side, Vector3(1.0 - 0.18 * up * much, 1.0, 1.0 + 0.22 * up * much))
		a.tilt("wave_" + side, Vector3(-0.25 * up * much, 0, 0))
