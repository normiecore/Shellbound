extends RefCounted
## Keith: a little penguin who stands very straight and would rather not. Lids like shop blinds, and one feather straight up.
## He is well, and he has seen you. "swim" has the water's surface at y = 0.
## "turn_away" turns him where he stands and he keeps his back to you: leave him in it, or turn his node and play "ignore".

const KINDS := [{"id": "keith", "name": "Keith", "back": "48525c", "crown": "39424c", "face": "c9c0b0", "bill": "2b2b31", "feet": "cf9f94", "eye": "93a08a", "lid": "8b929c"}]
const ABOUT := {"size": 0.45, "coat": "feather", "speed": 0.30, "stride": 0.13, "gait": "waddle", "reach": 0.45,
	"face": {"yaw": 0.64, "top": -0.66, "low": 0.10, "slant": -0.18, "smile": -0.10, "nod": 0.02, "look": -0.85}, "acts": ["swim", "turn_away", "ignore", "stand"]}
const WHITE := Color("efe8da")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.
const UP := Vector3(0, 0.026, -0.004)  ## His head, above where others of his kind have theirs.


static func build(a: Animal, _kind: int) -> void:
	var k: Dictionary = KINDS[0]
	var back := Color(k.back)
	var crown := Color(k.crown)
	var face := Color(k.face)
	var feet := Color(k.feet)
	var m := a.kit
	m.glow = CALM
	a.joint("body", Vector3(0, 0.070, -0.010))
	a.joint("head", Vector3(0, 0.311, 0.010), "body")
	a.share("body", "head", func(p: Vector3) -> float: return 0.9 * smoothstep(0.262, 0.350, p.y))
	# Straight up and down, with his chest out.
	a.loft([Vector3(0, 0.040, -0.044), Vector3(0, 0.088, -0.022), Vector3(0, 0.160, -0.002), Vector3(0, 0.236, 0.012), Vector3(0, 0.306, 0.010), Vector3(0, 0.366, 0.014)],
			[Vector3(0.048, 0.036, 0.044), Vector3(0.074, 0.058, 0.066), Vector3(0.081, 0.066, 0.080), Vector3(0.081, 0.068, 0.086), Vector3(0.056, 0.057, 0.056), Vector3(0.048, 0.054, 0.046)],
			func(u: float, v: float, p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var c := WHITE.lerp(back, smoothstep(-0.10, 0.10, b)).lerp(crown, 0.6 * smoothstep(0.26, 0.34, p.y) * smoothstep(0.0, 0.3, b))
				return c.darkened(0.05 * smoothstep(0.7, 1.0, b) + 0.04 * maxf(0.0, sin(v * 62.0)) * smoothstep(0.0, 0.4, b)), 18, 13)
	# Head: long rather than round. The dark cap ends in a straight line at the eye.
	a.on("head")
	m.glow = Figure.FACE
	m.xf = Transform3D(Basis.IDENTITY, UP)
	a.loft([Vector3(0, 0.358, -0.016), Vector3(0, 0.366, 0.022), Vector3(0, 0.360, 0.066), Vector3(0, 0.354, 0.090)],
			[Vector3(0.043, 0.046, 0.042), Vector3(0.056, 0.056, 0.056), Vector3(0.039, 0.034, 0.039), Vector3(0.020, 0.0165, 0.0185)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var c := face.lerp(crown, smoothstep(0.04, 0.20, b + 0.45 * smoothstep(0.35, 0.05, v)))
				return WHITE.lerp(c, maxf(smoothstep(-0.62, -0.20, b), smoothstep(0.38, 0.22, v))), 18, 11)
	# A long bill that turns down at the end.
	var bill := Color(k.bill)
	a.loft([Vector3(0, 0.3565, 0.078), Vector3(0, 0.3565, 0.116), Vector3(0, 0.3520, 0.137), Vector3(0, 0.3420, 0.146)], [Vector3(0.0160, 0.0150, 0.004), Vector3(0.0112, 0.0110, 0.003), Vector3(0.0074, 0.0078, 0.003), Vector3(0.0026, 0.0030, 0.002)], bill, 8, 7)
	a.joint("jaw", UP + Vector3(0, 0.3515, 0.068), "head")
	a.loft([Vector3(0, 0.3525, 0.076), Vector3(0, 0.3530, 0.110), Vector3(0, 0.3500, 0.132)], [Vector3(0.0142, 0.004, 0.0110), Vector3(0.0096, 0.003, 0.0072), Vector3(0.0034, 0.002, 0.0026)],
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("b99a94").lerp(bill, smoothstep(0.10, 0.5, v)), 6, 4)
	a.on("head")
	Face.eyes(a, Vector3(0.0325, 0.3770, 0.0550), 0.0200, {"lid": Color(k.lid), "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.56})
	# The feather. Nobody has mentioned it.
	m.glow = Figure.FACE
	a.joint("tuft", UP + Vector3(0, 0.416, 0.016), "head")
	a.loft([Vector3(0, 0.410, 0.016), Vector3(0.001, 0.436, 0.012), Vector3(-0.002, 0.462, 0.008), Vector3(-0.012, 0.480, 0.012)], [Vector2(0.0070, 0.0060), Vector2(0.0100, 0.0050), Vector2(0.0085, 0.0040), Vector2(0.0012, 0.0010)],
			func(_u: float, v: float, _p: Vector3) -> Color: return crown.lerp(face, 0.55 * smoothstep(0.45, 0.95, v)), 7, 8)
	m.xf = Transform3D.IDENTITY
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var top := Vector3(s * 0.066, 0.272, 0.006)
		a.joint("fin_" + side, top, "body")
		a.loft([top, top + Vector3(s * 0.024, -0.042, 0.002), top + Vector3(s * 0.034, -0.108, -0.004), top + Vector3(s * 0.034, -0.168, -0.014)], [Vector2(0.021, 0.0150), Vector2(0.0285, 0.0085), Vector2(0.0260, 0.0066), Vector2(0.0110, 0.0042)],
				func(u: float, _v: float, _p: Vector3) -> Color:
					var c := WHITE.lerp(back.darkened(0.06), smoothstep(-0.35, 0.05, Figure.up_of(u) * -s))
					return c.lerp(WHITE, 0.9 * smoothstep(0.72, 0.92, -sin(u * TAU))), 9, 7, Vector3.BACK)
		# Heels together, toes out.
		var ankle := Vector3(s * 0.032, 0.019, 0.000)
		a.joint("leg_" + side, Vector3(s * 0.033, 0.070, -0.006), "all")
		m.ball(Vector3(s * 0.033, 0.050, -0.006), Vector3(0.027, 0.034, 0.031), WHITE, 8, 5)
		var out := Vector3(s * 0.60, 0, 1).normalized()
		var wide := Vector3(out.z, 0, -out.x)
		m.surf(12, 4, func(u: float, v: float) -> Vector3:
			var e := cos(u * TAU)
			var toe := absf(cos(e * PI))
			var reach := 0.078 * (0.94 - 0.10 * e * e) * lerpf(1.0, 0.84 + 0.16 * toe, v)
			return ankle + out * (v * reach - 0.018) + wide * e * lerpf(0.012, 0.034, sqrt(v)) + Vector3(0, -0.010 * v - 0.003 + sin(u * TAU) * lerpf(0.010, 0.005, v) * (0.02 if v > 0.99 or v < 0.01 else 1.0), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return feet.darkened(0.10 * absf(sin(cos(u * TAU) * PI)) * v + 0.55 * smoothstep(0.85, 1.0, v) * smoothstep(0.75, 1.0, absf(cos(cos(u * TAU) * PI)))), true)
	a.joint("tail", Vector3(0, 0.052, -0.064), "body")
	a.loft([Vector3(0, 0.060, -0.048), Vector3(0, 0.040, -0.080), Vector3(0, 0.022, -0.104)], [Vector2(0.030, 0.020), Vector2(0.023, 0.010), Vector2(0.010, 0.004)], back.darkened(0.08), 8, 4)


static func act(a: Animal, what: String, t: float) -> void:
	a.tilt("tuft", Vector3(0.05 * sin(a.clock * 1.4) - 0.30 * a.pace, 0, 0.05 * sin(a.clock * 1.9)))
	match what:
		"go", "run":  # In no hurry, and not because of you.
			a.usual(what, t)
			var side := sin(a.way / float(ABOUT.stride) * TAU)
			a.tilt("body", Vector3(0.02, 0.10 * side, 0))
			a.tilt("head", Vector3(-0.10, -0.10 * side, -0.12 * side))
			a.tilt("tuft", Vector3(0, 0, -0.18 * side))
			_behind(a, 1.0)
		"swim":
			var beat := sin(a.clock * 6.0)
			a.slide("all", Vector3(0, -0.112 + 0.006 * sin(a.clock * 2.2), 0))
			a.tilt("body", Vector3(1.38, 0, 0))
			a.slide("body", Vector3(0, 0.020, -0.07))
			a.tilt("head", Vector3(-1.22, 0, 0))
			a.tilt("tail", Vector3(-0.6, 0, 0))
			_fins(a, 0.90 + 0.35 * beat, 0.90 + 0.35 * beat, 0.0)
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(2.15 + 0.15 * sin(a.clock * 4.0 + (PI if leg == "leg_r" else 0.0)), 0, 0))
				a.slide(leg, Vector3(0, -0.018, -0.045))
			a.glance("head", 0.20, 3.4, 0.0)
		"turn_away":  # One long look, one slow blink, and round he goes in five small steps. Later he looks to see whether you've gone.
			a.breathe("body", 0.012, 0.25)
			var round_ := clampf((t - 1.5) / 1.7, 0.0, 1.0)
			var steps := round_ * 5.0
			var turned := (floorf(steps) + smoothstep(0.0, 0.7, fposmod(steps, 1.0))) / 5.0
			var first := smoothstep(1.6, 1.2, t)
			a.watch("head", first)
			a.lids = Animal.during(t, 0.7, 1.5, 0.3)
			a.tilt("all", Vector3(0, 2.55 * turned, 0))
			a.tilt("head", Vector3(-0.10 * turned, 0.45 * Animal.during(t, 1.3, 2.6, 0.3), 0))
			if round_ > 0.0 and round_ < 1.0:
				var lift := absf(sin(steps * PI))
				var one := int(steps) % 2 == 0
				a.slide("leg_l" if one else "leg_r", Vector3(0, 0.012 * lift, 0))
				a.tilt("all", Vector3(0, 0, 0.06 * lift * (1.0 if one else -1.0)))
				a.tilt("tuft", Vector3(0, 0, 0.25 * lift * (1.0 if one else -1.0)))
			_behind(a, smoothstep(2.9, 3.5, t))
			var peek := Animal.during(fposmod(t - 3.2, 7.0), 2.6, 4.2, 0.35) if t > 3.2 else 0.0
			var huff := Animal.during(fposmod(t - 3.2, 7.0), 4.0, 5.4, 0.4) if t > 3.2 else 0.0
			a.tilt("body", Vector3(0, -0.45 * peek, 0))
			a.tilt("head", Vector3(0.12 * peek - 0.16 * huff, -1.35 * peek, 0))
			a.lids = maxf(a.lids, 0.8 * huff)
		"ignore":  # The sky; then the end of his flipper. His eyes are shut whenever his head has to pass you.
			a.breathe("body", 0.012, 0.25)
			var u := fposmod(t, 11.0)
			var other := smoothstep(4.6, 5.5, u) * smoothstep(11.0, 10.1, u)
			var passing := maxf(Animal.during(u, 4.5, 5.6, 0.25), Animal.during(u, 10.0, 11.0, 0.25))
			var shown := Animal.during(u, 5.6, 9.9, 0.5)
			a.tilt("body", Vector3(-0.05, lerpf(0.10, -0.10, other), 0))
			a.tilt("head", Vector3(-0.24, lerpf(0.88, -0.80, other), 0))
			a.tilt("head", Vector3(0.40, 0, 0.08) * shown)
			a.tilt("fin_l", Vector3(-0.55, 0, -0.80) * shown)
			a.tilt("fin_l", Vector3(0, 0.50 * sin(t * 2.4), 0) * shown)
			a.tilt("fin_r", Vector3(0.40, 0, 0.0))
			a.lids = passing
		"stand":  # Flippers behind his back, back on his heels, looking at the sea.
			a.breathe("body", 0.012, 0.25)
			var rock := maxf(0.0, sin(t * 1.5)) * Animal.during(fposmod(t, 9.0), 1.0, 7.0, 1.0)
			a.tilt("body", Vector3(-0.07 + 0.05 * rock, 0, 0))
			a.slide("body", Vector3(0, 0.006, 0) * rock)
			a.tilt("head", Vector3(-0.06, 0.50 * a.chance(floorf(a.clock / 7.0)) * Animal.during(fposmod(a.clock, 7.0), 1.0, 6.0, 0.8), 0))
			_behind(a, 1.0)
		"sleep":  # Standing to attention.
			a.shut = true
			a.breathe("body", 0.026, 0.20)
			a.slide("head", Vector3(0, -0.012, 0))
			a.tilt("head", Vector3(0.20, 0, 0))
			a.tilt("tuft", Vector3(0.12 * sin(a.clock * TAU * 0.20), 0, 0))
			_fins(a, 0.0, 0.0, 0.0)
		"wary":  # You have been seen. That is all that is going to happen.
			a.breathe("body", 0.012, 0.25)
			a.tilt("body", Vector3(-0.05, 0, 0))
			a.watch("head", 0.75)
			a.lids = 0.35 * smoothstep(0.8, 1.4, t)
			_fins(a, 0.0, 0.0, 0.0)
		_:
			a.breathe()
			a.glance("head", 0.55, 4.0, 0.06)
			_fins(a, 0.02, 0.02, -0.06)


## Flippers away from his sides, `l` and `r`, and swung forward.
static func _fins(a: Animal, l: float, r: float, forward: float) -> void:
	a.tilt("fin_l", Vector3(-forward, 0, -l))
	a.tilt("fin_r", Vector3(-forward, 0, r))


## Both flippers behind his back, as somebody does who is only looking.
static func _behind(a: Animal, k: float) -> void:
	a.tilt("fin_l", Vector3(0.62, -0.55, 0.10) * k)
	a.tilt("fin_r", Vector3(0.62, 0.55, -0.10) * k)
