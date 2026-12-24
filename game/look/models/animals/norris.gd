extends RefCounted
## Norris: a little penguin on his way somewhere. Pear-shaped and rumpled, with a grey scarf and a tuft that won't lie flat.
## "swim" has the water's surface at y = 0.

const KINDS := [{"id": "norris", "name": "Norris", "back": "5d6c80", "crown": "506075", "face": "9aa5ac", "bill": "3a3b44", "feet": "e0b09c", "eye": "8a7a52", "scarf": "a39d95", "stripe": "e8dfca"}]
const ABOUT := {"size": 0.44, "coat": "feather", "speed": 0.34, "stride": 0.14, "gait": "waddle", "reach": 0.45, "hidden": ["parcel"],
	"face": {"yaw": 0.66, "top": -0.30, "slant": 0.10, "nod": 0.03}, "acts": ["swim", "sigh", "check", "complain", "carry", "stand"]}
const WHITE := Color("f0eadd")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.
const NECK := Vector3(0, 0.285, 0.016)
const BIG := 1.16  ## His head, beside that of others of his kind.


static func build(a: Animal, _kind: int) -> void:
	var k: Dictionary = KINDS[0]
	var back := Color(k.back)
	var crown := Color(k.crown)
	var face := Color(k.face)
	var feet := Color(k.feet)
	var m := a.kit
	m.glow = CALM
	a.joint("body", Vector3(0, 0.070, -0.010))
	a.joint("head", NECK, "body")
	var bend := func(p: Vector3) -> float: return 0.9 * smoothstep(0.235, 0.325, p.y)
	a.share("body", "head", bend)
	# All his weight is low down, and his shoulders slope.
	a.loft([Vector3(0, 0.040, -0.050), Vector3(0, 0.086, -0.018), Vector3(0, 0.146, 0.006), Vector3(0, 0.226, 0.010), Vector3(0, 0.288, 0.014), Vector3(0, 0.344, 0.020)],
			[Vector3(0.056, 0.040, 0.050), Vector3(0.096, 0.070, 0.088), Vector3(0.105, 0.079, 0.102), Vector3(0.080, 0.070, 0.080), Vector3(0.061, 0.061, 0.058), Vector3(0.054, 0.060, 0.052)],
			func(u: float, v: float, p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var c := WHITE.lerp(back, smoothstep(-0.14, 0.12, b)).lerp(crown, 0.5 * smoothstep(0.24, 0.32, p.y) * smoothstep(0.0, 0.3, b))
				return c.darkened(0.05 * smoothstep(0.7, 1.0, b) + 0.07 * maxf(0.0, sin(v * 62.0 + 2.0 * sin(u * 25.0))) * smoothstep(0.0, 0.4, b)), 16, 12)
	# Feathers that stick out where he has slept on them.
	for f: Array in [[Vector3(0.076, 0.215, -0.020), Vector3(0.030, 0.012, -0.020)], [Vector3(-0.092, 0.130, -0.032), Vector3(-0.028, 0.004, -0.020)], [Vector3(0.094, 0.118, -0.026), Vector3(0.022, -0.012, -0.024)], [Vector3(-0.040, 0.196, -0.056), Vector3(-0.012, 0.014, -0.026)], [Vector3(0.030, 0.150, -0.070), Vector3(0.012, 0.010, -0.026)]]:
		m.tube([f[0] - f[1] * 0.4, f[0] + f[1] * 0.4, f[0] + f[1] + Vector3(0, -0.006, 0)], [0.011, 0.008, 0.0015], back.lightened(0.10), 5, 3)
	# Head: a cap down to the eye, a grey cheek and a white throat.
	a.on("head")
	m.glow = Figure.FACE
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3(0, 0.325, 0.016) * (1.0 - BIG))
	a.loft([Vector3(0, 0.356, -0.014), Vector3(0, 0.364, 0.024), Vector3(0, 0.360, 0.066), Vector3(0, 0.354, 0.090)],
			[Vector3(0.045, 0.042, 0.042), Vector3(0.060, 0.052, 0.056), Vector3(0.041, 0.034, 0.039), Vector3(0.020, 0.0165, 0.0185)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var c := face.lerp(crown, smoothstep(0.02, 0.32, b + 0.30 * smoothstep(0.35, 0.05, v)))
				return WHITE.lerp(c, maxf(smoothstep(-0.55, -0.15, b), smoothstep(0.38, 0.22, v))), 16, 10)
	var bill := Color(k.bill)
	a.loft([Vector3(0, 0.3560, 0.078), Vector3(0, 0.3560, 0.114), Vector3(0, 0.3455, 0.138)], [Vector3(0.0165, 0.0155, 0.004), Vector3(0.0118, 0.0115, 0.003), Vector3(0.0045, 0.0052, 0.003)], bill, 8, 5)
	a.joint("jaw", m.xf * Vector3(0, 0.3515, 0.068), "head")
	a.loft([Vector3(0, 0.3515, 0.076), Vector3(0, 0.3500, 0.110), Vector3(0, 0.3450, 0.132)], [Vector3(0.0148, 0.004, 0.0115), Vector3(0.0102, 0.003, 0.0076), Vector3(0.0036, 0.002, 0.0028)],
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("b99a94").lerp(bill, smoothstep(0.15, 0.6, v)), 6, 4)
	a.on("head")
	var lid := crown.lightened(0.10)
	Face.eyes(a, Vector3(0.0325, 0.3750, 0.0555), 0.0190, {"lid": lid, "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.60})
	m.glow = Figure.FACE
	for s: float in [-1.0, 1.0]:  # Bags under his eyes, from getting up early.
		m.tube([Vector3(0.022 * s, 0.3560, 0.0730), Vector3(0.036 * s, 0.3510, 0.0660), Vector3(0.049 * s, 0.3560, 0.0500)], [0.0012, 0.0034, 0.0012], face.darkened(0.16), 5, 5)
	# The tuft. It was combed this morning.
	a.joint("tuft", m.xf * Vector3(0, 0.412, 0.020), "head")
	for f: Array in [[-0.007, Vector3(-0.024, 0.026, 0.012), Vector3(-0.052, 0.018, 0.020)], [-0.002, Vector3(-0.012, 0.040, 0.002), Vector3(-0.042, 0.050, 0.004)], [0.006, Vector3(0.008, 0.042, -0.004), Vector3(0.002, 0.070, -0.012)], [0.002, Vector3(0.012, 0.022, -0.022), Vector3(0.030, 0.018, -0.046)]]:
		var root := Vector3(f[0], 0.408, 0.020)
		m.tube([root, root + f[1], root + f[2]], [0.0100, 0.0068, 0.0012], crown.lightened(0.06), 5, 5)
	m.xf = Transform3D.IDENTITY
	# The scarf, once round and one end down the front.
	m.glow = 0.0
	m.stuff = "cloth"
	var wool := Color(k.scarf)
	var stripe := Color(k.stripe)
	a.share("body", "head", bend)
	m.surf(18, 6, func(u: float, v: float) -> Vector3:
		var r := 1.0 + 0.22 * cos(v * TAU)
		return Vector3(cos(u * TAU) * 0.0685 * r, 0.2780 - 0.012 * sin(u * TAU) + 0.0185 * sin(v * TAU) + 0.003 * sin(u * TAU * 5.0), 0.0135 + sin(u * TAU) * 0.0680 * r), func(u: float, _v: float, _p: Vector3) -> Color: return wool.darkened(0.08 * absf(sin(u * TAU * 5.0))), true)
	a.joint("scarf", Vector3(0.026, 0.268, 0.088), "body")
	m.ball(Vector3(0.026, 0.265, 0.088), Vector3(0.022, 0.020, 0.014), wool.darkened(0.06), 8, 5)
	var path := [Vector3(0.026, 0.262, 0.094), Vector3(0.030, 0.224, 0.104), Vector3(0.034, 0.176, 0.114), Vector3(0.036, 0.134, 0.118)]
	a.loft(path, [Vector2(0.015, 0.005), Vector2(0.021, 0.005), Vector2(0.023, 0.005), Vector2(0.024, 0.005)], func(_u: float, v: float, _p: Vector3) -> Color:
		return stripe if v > 0.58 and v < 0.70 or v > 0.80 and v < 0.92 else wool, 6, 10)
	for i in 4:
		m.tube([Vector3(0.018 + 0.012 * i, 0.133, 0.118), Vector3(0.017 + 0.0125 * i, 0.114, 0.119)], [0.0030, 0.0018], wool, 4, 1)
	m.stuff = ""
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var top := Vector3(s * 0.064, 0.248, 0.008)
		a.joint("fin_" + side, top, "body")
		a.loft([top, top + Vector3(s * 0.037, -0.040, 0.002), top + Vector3(s * 0.057, -0.105, -0.004), top + Vector3(s * 0.062, -0.164, -0.014)], [Vector2(0.021, 0.0150), Vector2(0.0295, 0.0085), Vector2(0.0270, 0.0066), Vector2(0.0110, 0.0042)],
				func(u: float, _v: float, _p: Vector3) -> Color:
					var c := WHITE.lerp(back.darkened(0.06), smoothstep(-0.35, 0.05, Figure.up_of(u) * -s))
					return c.lerp(WHITE, 0.9 * smoothstep(0.72, 0.92, -sin(u * TAU))), 9, 7, Vector3.BACK)
		# Flat feet, turned out.
		var ankle := Vector3(s * 0.042, 0.019, 0.006)
		a.joint("leg_" + side, Vector3(s * 0.040, 0.070, -0.004), "all")
		m.ball(Vector3(s * 0.041, 0.048, -0.004), Vector3(0.031, 0.034, 0.034), WHITE, 8, 5)
		var out := Vector3(s * 0.46, 0, 1).normalized()
		var wide := Vector3(out.z, 0, -out.x)
		m.surf(12, 4, func(u: float, v: float) -> Vector3:
			var e := cos(u * TAU)
			var toe := absf(cos(e * PI))
			var reach := 0.084 * (0.94 - 0.10 * e * e) * lerpf(1.0, 0.84 + 0.16 * toe, v)
			return ankle + out * (v * reach - 0.020) + wide * e * lerpf(0.013, 0.037, sqrt(v)) + Vector3(0, -0.010 * v - 0.003 + sin(u * TAU) * lerpf(0.010, 0.005, v) * (0.02 if v > 0.99 or v < 0.01 else 1.0), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return feet.darkened(0.10 * absf(sin(cos(u * TAU) * PI)) * v + 0.55 * smoothstep(0.85, 1.0, v) * smoothstep(0.75, 1.0, absf(cos(cos(u * TAU) * PI)))), true)
	a.joint("tail", Vector3(0, 0.052, -0.070), "body")
	a.loft([Vector3(0, 0.060, -0.054), Vector3(0, 0.040, -0.088), Vector3(0, 0.022, -0.112)], [Vector2(0.032, 0.020), Vector2(0.024, 0.010), Vector2(0.010, 0.004)], back.darkened(0.08), 8, 4)
	# Something in brown paper, for under his left flipper.
	a.joint("parcel", Vector3(-0.124, 0.142, 0.022), "body")
	m.glow = 0.0
	m.stuff = "smooth"
	m.box(Vector3(-0.124, 0.150, 0.022), Vector3(0.044, 0.062, 0.094), Color("a8937a"), Vector3(0, 0, -0.10), 0.006)
	var string := Color("efe3c8")
	m.box(Vector3(-0.124, 0.150, 0.022), Vector3(0.0465, 0.0645, 0.005), string, Vector3(0, 0, -0.10), 0.001)
	m.box(Vector3(-0.124, 0.150, 0.022), Vector3(0.0465, 0.005, 0.0965), string, Vector3(0, 0, -0.10), 0.001)
	m.stuff = ""


static func act(a: Animal, what: String, t: float) -> void:
	a.tilt("tuft", Vector3(0.10 * sin(a.clock * 1.7), 0, 0.10 * sin(a.clock * 2.3) - 0.25 * a.pace))
	match what:
		"go", "run":  # Small quick steps, bent forward, late for something.
			a.usual(what, t)
			var side := sin(a.way / ABOUT.stride * TAU)
			a.tilt("body", Vector3(0.24, 0.08 * side, 0))
			a.tilt("head", Vector3(-0.12, -0.08 * side, -0.07 * side))
			a.tilt("scarf", Vector3(-0.30 - 0.10 * side, 0, 0.14 * side))
			_fins(a, 0.26 + 0.10 * side, 0.26 - 0.10 * side, -0.30)
		"swim":
			var beat := sin(a.clock * 8.0)
			a.slide("all", Vector3(0, -0.110 + 0.006 * sin(a.clock * 2.2), 0))
			a.tilt("body", Vector3(1.38, 0, 0))
			a.slide("body", Vector3(0, 0.020, -0.07))
			a.tilt("head", Vector3(-1.10, 0, 0))
			a.tilt("scarf", Vector3(0.15 * sin(a.clock * 3.0), 0, 0.2 * sin(a.clock * 2.0)))
			a.tilt("tail", Vector3(-0.6, 0, 0))
			_fins(a, 0.90 + 0.35 * beat, 0.90 + 0.35 * beat, 0.0)
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(2.15 + 0.15 * sin(a.clock * 5.0 + (PI if leg == "leg_r" else 0.0)), 0, 0))
				a.slide(leg, Vector3(0, -0.018, -0.045))
			a.glance("head", 0.25, 2.2, 0.0)
		"sigh":  # Fills right up, holds it, and lets it all go.
			var u := fposmod(t, 5.0)
			var full := Animal.during(u, 0.3, 2.0, 0.9)
			var gone := Animal.during(u, 1.7, 4.6, 0.8)
			a.swell("body", Vector3(1.0 + 0.045 * full - 0.02 * gone, 1.0 + 0.03 * full - 0.02 * gone, 1.0 + 0.06 * full))
			a.tilt("body", Vector3(0.05 - 0.10 * full + 0.14 * gone, 0, 0))
			a.tilt("head", Vector3(-0.22 * full + 0.36 * gone, 0.10 * gone, 0))
			a.slide("head", Vector3(0, -0.010, 0.004) * gone)
			a.tilt("jaw", Vector3(0.20 * Animal.during(u, 1.8, 3.0, 0.3), 0, 0))
			a.lids = 0.75 * Animal.during(u, 1.6, 3.6, 0.5)
			_fins(a, 0.02 + 0.22 * full, 0.02 + 0.22 * full, 0.10 * gone)
		"check":  # Up on his toes to see whether it's coming. It isn't.
			var u := fposmod(t, 5.2)
			var up := Animal.during(u, 0.2, 3.6, 0.5)
			a.breathe()
			a.slide("body", Vector3(0, 0.014, 0.004) * up)
			a.tilt("body", Vector3(0.09 - 0.13 * up, 0, 0))
			a.slide("head", Vector3(0, 0.014, 0.006) * up)
			a.tilt("head", Vector3(-0.10, 0.65 * sin(u * 1.6), 0) * up)
			a.tilt("head", Vector3(0.22 * (1.0 - up), 0, 0))
			a.swell("body", Vector3(1.0 - 0.03 * up, 1.0 + 0.05 * up, 1.0 - 0.02 * up))
			a.tilt("fin_r", Vector3(-0.55, 0, 0.35) * up)
			a.tilt("fin_l", Vector3(0, 0, -0.10 - 0.10 * up))
		"complain":  # Every point has a flipper that goes with it.
			var beat := sin(t * 5.2)
			var point := smoothstep(-0.2, 0.7, beat)
			a.breathe()
			a.tilt("body", Vector3(0.10, 0.12 * sin(t * 1.3), 0.03 * beat))
			a.watch("head", 0.6)
			a.tilt("head", Vector3(-0.05 + 0.10 * point, 0.10 * sin(t * 2.6), 0.08 * sin(t * 1.9)))
			a.tilt("jaw", Vector3(0.28 * maxf(0.0, sin(t * 12.0)) * (1.0 if fposmod(t, 2.1) < 1.7 else 0.0), 0, 0))
			a.tilt("scarf", Vector3(-0.04 * beat, 0, 0.06 * beat))
			if fposmod(t, 4.8) < 2.4:
				_fins(a, 0.10, 0.45 + 0.45 * point, 0.0)
			else:
				_fins(a, 0.40 + 0.45 * point, 0.40 + 0.45 * point, 0.0)
		"carry":  # Walks with it, or stands with it, and won't be asked about it.
			a.show_part("parcel")
			var going := clampf(a.pace * 6.0, 0.0, 1.0)
			if going > 0.05:
				a.legs(Animal.TWO, ABOUT.stride, 0.52, float(ABOUT.stride) * 0.10)
			else:
				a.breathe()
				a.glance("head", 0.5, 2.0)
			var side := sin(a.way / float(ABOUT.stride) * TAU) * going
			a.tilt("all", Vector3(0, 0, 0.11 * side))
			a.tilt("body", Vector3(0.10 + 0.08 * going, 0.06 * side, 0.07))
			a.tilt("head", Vector3(-0.05, 0, -0.07 - 0.07 * side))
			a.tilt("fin_l", Vector3(-0.10, 0, -0.50))
			a.tilt("fin_r", Vector3(0, 0, 0.30 - 0.12 * side))
		"stand":  # Nothing to do with his flippers, or with himself.
			a.breathe("body", 0.012, 0.25)
			a.tilt("body", Vector3(0.12, 0, 0.012 * sin(a.clock * 0.7)))
			a.slide("head", Vector3(0, -0.008, 0.006))
			a.tilt("head", Vector3(0.20, 0.10 * sin(a.clock * 0.5), 0.03))
			_fins(a, -0.05, -0.05, 0.16)
		"sleep":  # On his feet, as on any other morning.
			a.shut = true
			a.breathe("body", 0.028, 0.22)
			a.tilt("body", Vector3(0.10, 0, 0.03 * sin(a.clock * 0.6)))
			a.slide("head", Vector3(0, -0.016, 0.004))
			a.tilt("head", Vector3(0.36, 0.20, 0.10))
			_fins(a, -0.03, -0.03, 0.0)
		_:
			a.usual(what, t)
			a.tilt("body", Vector3(0.11, 0, 0))
			a.slide("head", Vector3(0, -0.005, 0.004))
			var fuss := Animal.during(fposmod(a.clock, 6.7), 1.0, 1.9, 0.25)
			_fins(a, 0.02 + 0.40 * fuss, 0.02 + 0.40 * fuss, -0.06)


## Flippers away from his sides, `l` and `r`, and swung forward.
static func _fins(a: Animal, l: float, r: float, forward: float) -> void:
	a.tilt("fin_l", Vector3(-forward, 0, -l))
	a.tilt("fin_r", Vector3(-forward, 0, r))
