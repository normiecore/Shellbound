extends RefCounted
## Button: a very young ringtail possum. All head, eyes and ears, a tail with a kink in it that never does what it's told, and
## a big blue button on a string. He can't keep still.
## "swim" has the water's surface at y = 0. "climb" has the trunk standing at z = 0, in front of him.

const KINDS := [
	{"id": "button", "name": "Button", "back": "8d7867", "belly": "f3e8d6", "face": "a08a78", "snout": "b39c88", "limb": "8f7462", "hand": "d3a898", "ear": "8b7060", "tail": "6f5a4d", "root": "96755f", "tip": "f7f1e6"},
]
const ABOUT := {"size": 0.24, "coat": "fur", "speed": 0.50, "stride": 0.17, "gait": "trot", "perch": true, "reach": 0.35, "hidden": ["splint"],
	"acts": ["habit", "gentle", "climb", "sit", "swim", "lie", "limp", "ask"],
	"face": {"yaw": 0.42, "top": 0.20, "low": -0.16, "slant": 0.08, "smile": 0.06, "ears": 0.08}}
const BLUE := Color("2f74c8")
const HANG := Vector3(0, 0.098, 0.0745)  ## Where the string holds the button.


static func build(a: Animal, _kind: int) -> void:
	var k: Dictionary = KINDS[0]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var limb := Color(k.limb)
	var hand := Color(k.hand)
	var m := a.kit
	# A small round body, with a pot belly.
	a.joint("body", Vector3(0, 0.062, -0.062))
	a.loft([Vector3(0, 0.072, -0.096), Vector3(0, 0.082, -0.048), Vector3(0, 0.088, 0.010), Vector3(0, 0.106, 0.048)],
			[Vector2(0.040, 0.040), Vector3(0.054, 0.050, 0.054), Vector3(0.047, 0.045, 0.047), Vector2(0.036, 0.036)],
			func(u: float, _v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return belly.lerp(back, smoothstep(-0.60, -0.05, up)).darkened(0.10 * smoothstep(0.6, 1.0, up)), 13, 8)
	# A head too big for him.
	a.joint("head", Vector3(0, 0.116, 0.044), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.152, 0.030), Vector3(0, 0.157, 0.068), Vector3(0, 0.146, 0.107), Vector3(0, 0.1385, 0.127)],
			[Vector2(0.049, 0.047), Vector3(0.063, 0.055, 0.053), Vector3(0.045, 0.034, 0.036), Vector3(0.0225, 0.0175, 0.0200)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := face.lerp(Color(k.snout), smoothstep(0.100, 0.122, p.z))
				c = c.darkened(0.16 * smoothstep(0.022, 0.0, absf(p.x)) * smoothstep(0.3, 0.8, up) * smoothstep(0.110, 0.080, p.z))
				return belly.lerp(c, smoothstep(-0.50, -0.05, up)), 16, 10)
	m.ball(Vector3(0, 0.1445, 0.1455), Vector3(0.0130, 0.0095, 0.0080), Color("dd9a92"), 8, 5)
	Face.mouth(a, Vector3(0, 0.1305, 0.1450), [Vector3(0.008, 0.1262, 0.1420), Vector3(0.017, 0.1280, 0.1335), Vector3(0.025, 0.1345, 0.1215)], 0.0024, Color("4a3530"), Vector3(0.0105, 0.0080, 0.0070))
	for s: float in [-1.0, 1.0]:  # A few whiskers.
		for i in 2:
			m.tube([Vector3(s * 0.016, 0.137 + 0.004 * i, 0.132), Vector3(s * 0.036, 0.137 + 0.009 * i, 0.134), Vector3(s * 0.052, 0.131 + 0.014 * i, 0.127)], [0.0007, 0.0006, 0.0003], Color("efe6d8"), 3, 2)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		var ear := "ear_l" if s < 0 else "ear_r"
		a.joint(ear, Vector3(s * 0.040, 0.190, 0.052), "head")
		a.loft([Vector3(s * 0.036, 0.182, 0.052), Vector3(s * 0.057, 0.205, 0.051), Vector3(s * 0.071, 0.224, 0.048)], [Vector2(0.019, 0.0080), Vector2(0.027, 0.0075), Vector2(0.015, 0.005)], Color(k.ear), 9, 4)
		a.loft([Vector3(s * 0.041, 0.188, 0.0590), Vector3(s * 0.058, 0.206, 0.0575), Vector3(s * 0.069, 0.220, 0.0530)], [Vector2(0.012, 0.0032), Vector2(0.020, 0.0032), Vector2(0.010, 0.0026)], Color("e0a99c"), 7, 3)
	a.on("head")
	Face.eyes(a, Vector3(0.0350, 0.1610, 0.0930), 0.0255, {"lid": face.lerp(back, 0.4), "iris": Color("7a4c2c"), "yaw": ABOUT.face.yaw, "pupil": 0.76})
	# The string, and the button on it, which swings.
	a.on("body")
	m.stuff = "cloth"
	var ring := []
	for i in 13:
		var w := i * TAU / 12.0
		ring.append(Vector3(sin(w) * 0.0415, 0.110 - 0.012 * cos(w), 0.042 + cos(w) * 0.033))
	m.tube(ring, range(13).map(func(_i: int) -> float: return 0.0022), Color("e9dcc0"), 4, 14)
	a.joint("button", HANG, "body")
	m.stuff = "smooth"
	var on := Transform3D(Basis(Vector3.RIGHT, 0.32), HANG + Vector3(0, -0.017, 0.0055))
	m.surf(16, 6, func(u: float, v: float) -> Vector3:
		var r: Vector2 = [Vector2(0.0, 0.0022), Vector2(0.0125, 0.0022), Vector2(0.0140, 0.0045), Vector2(0.0180, 0.0042), Vector2(0.0190, 0.0008), Vector2(0.0170, -0.0020), Vector2(0.0, -0.0024)][roundi(v * 6.0)]
		return on * Vector3(cos(u * TAU) * r.x, sin(u * TAU) * r.x, r.y), func(_u: float, v: float, _p: Vector3) -> Color:
			return BLUE.lightened(0.22 if v > 0.3 and v < 0.6 else 0.0), true)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			m.ball(on * Vector3(x * 0.0048, y * 0.0048, 0.0022), Vector3(0.0023, 0.0023, 0.0010), Color("163a69"), 5, 3)
	m.stuff = ""
	# Thin arms with elbows, and pink hands.
	for s: float in [-1.0, 1.0]:
		var leg := "leg_fl" if s < 0 else "leg_fr"
		var fore := "fore_l" if s < 0 else "fore_r"
		a.joint(leg, Vector3(s * 0.031, 0.094, 0.036), "body")
		a.joint(fore, Vector3(s * 0.043, 0.052, 0.030), leg)
		a.share(leg, fore, func(p: Vector3) -> float: return smoothstep(0.063, 0.041, p.y))
		a.loft([Vector3(s * 0.030, 0.097, 0.034), Vector3(s * 0.042, 0.053, 0.032), Vector3(s * 0.039, 0.014, 0.044)], [0.022, 0.0165, 0.0105],
				func(_u: float, v: float, _p: Vector3) -> Color: return limb.lerp(hand, smoothstep(0.78, 0.92, v)), 7, 6)
		a.on(fore)
		m.ball(Vector3(s * 0.039, 0.0085, 0.052), Vector3(0.0115, 0.0080, 0.0140), hand, 7, 4)
		for i in 3:
			m.ball(Vector3(s * 0.039 + (i - 1) * 0.0070, 0.0058, 0.0655), Vector3(0.0034, 0.0040, 0.0070), hand.darkened(0.10), 4, 3)
	for s: float in [-1.0, 1.0]:
		a.joint("leg_bl" if s < 0 else "leg_br", Vector3(s * 0.042, 0.070, -0.062), "all")
		m.ball(Vector3(s * 0.045, 0.053, -0.054), Vector3(0.029, 0.044, 0.044), limb.lerp(back, 0.4), 9, 5)
		a.loft([Vector3(s * 0.052, 0.022, -0.064), Vector3(s * 0.053, 0.0110, -0.040), Vector3(s * 0.055, 0.0085, -0.004)], [Vector2(0.0140, 0.0140), Vector2(0.0135, 0.0100), Vector2(0.0125, 0.0075)],
				func(_u: float, v: float, _p: Vector3) -> Color: return limb.lerp(hand, smoothstep(0.3, 0.6, v)), 7, 4)
	# A teaspoon with its bowl at his toes, and a strip of cloth wound round it and the foot.
	a.joint("splint", Vector3(0.053, 0.012, -0.036), "leg_br")
	var silver := Color("cfd6da")
	m.stuff = "smooth"
	m.tube([Vector3(0.0715, 0.0125, -0.112), Vector3(0.0725, 0.0125, -0.040), Vector3(0.0715, 0.0125, 0.026)], [0.0075, 0.0048, 0.0058], silver, 5, 4)
	m.ball(Vector3(0.0715, 0.0150, 0.044), Vector3(0.0075, 0.0135, 0.0230), silver.lightened(0.12), 7, 4)
	m.stuff = "cloth"
	for z: float in [-0.052, -0.039, -0.022]:
		m.surf(10, 3, func(u: float, v: float) -> Vector3:
			var bulge := 1.0 + 0.10 * sin(v * PI)
			return Vector3(0.0575 + cos(u * TAU) * 0.0185 * bulge, 0.0135 + sin(u * TAU) * 0.0135 * bulge, z + (v - 0.5) * 0.013 + 0.004 * cos(u * TAU)), Color("f6eee0").darkened(0.05 if z == -0.039 else 0.0), true, false)
	m.stuff = ""
	# The tail, with its kink.
	var tail := [Vector3(0, 0.074, -0.118), Vector3(0.010, 0.026, -0.172), Vector3(0.018, 0.0125, -0.236), Vector3(0.070, 0.016, -0.262), Vector3(0.106, 0.040, -0.226)]
	a.bend("tail", [tail[0], tail[1], tail[2], tail[4]], "body")
	a.loft(tail, [0.0170, 0.0135, 0.0125, 0.0115, 0.0085], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color(k.root).lerp(Color(k.tail), smoothstep(0.1, 0.4, v)).lerp(Color(k.tip), smoothstep(0.60, 0.66, v)), 8, 14, Vector3.UP)


## Up on his haunches by `k`, hands together at the button by `hold`.
static func _up(a: Animal, k: float, hold: float, high := 0.78) -> void:
	a.tilt("body", Vector3(-high * k, 0, 0))
	a.tilt("head", Vector3(high * 0.86 * k, 0, 0))
	a.tilt("button", Vector3(high * 0.30 * k, 0, 0))
	a.slide("button", Vector3(0, 0, 0.009 * k))
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0 else "r"
		a.tilt("leg_f" + side, Vector3(lerpf(0.45, -0.25, hold) * k, -s * 0.22 * hold * k, 0))
		a.tilt("fore_" + side, Vector3(lerpf(-0.30, -0.95, hold) * k, 0, s * -0.42 * hold * k))
	a.tilt("tail_1", Vector3((high * 1.05 + 0.28) * k, 0, 0))
	a.tilt("tail_2", Vector3(-0.30 * k, 0, 0))
	a.slide("tail_1", Vector3(0, 0.052 * k * high, -0.006 * k))


## Ears that go their own ways, and a tail end that can't keep still.
static func _fidget(a: Animal, much := 1.0) -> void:
	for i in 2:
		var n := floorf(a.clock * (1.3 + 0.4 * i)) + i * 40.0
		a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0.10 * a.chance(n + 0.3), 0.40 * a.chance(n), 0) * much)
	a.tilt("tail_3", Vector3(0.30 * sin(a.clock * 3.1), 0.35 * sin(a.clock * 2.3), 0) * much)
	a.tilt("button", Vector3(0.05 * sin(a.clock * 4.0), 0, 0.08 * sin(a.clock * 2.9)) * much)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Quick and bouncy, with his tail up behind.
			a.usual(what, t)
			var k := a.way / ABOUT.stride * TAU
			a.slide("all", Vector3(0, 0.006 * absf(sin(k)), 0))
			a.tilt("tail_1", Vector3(0.45, 0.14 * sin(k), 0))
			a.tilt("tail_2", Vector3(0.35, 0, 0))
			a.tilt("button", Vector3(0.20 * sin(k * 2.0), 0, 0.30 * sin(k)))
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(-0.25 + 0.10 * sin(k * 2.0), 0, 0))
		"limp":  # The same on three legs, with a small hop to make up for it.
			var k := fposmod(a.way / (ABOUT.stride * 0.72), 1.0)
			a.legs({"leg_bl": 0.0, "leg_fr": 0.25, "leg_fl": 0.65}, ABOUT.stride * 0.72, 0.42, 0.012)
			var dip := sin(k * TAU) * clampf(a.pace * 4.0, 0.0, 1.0)
			a.slide("all", Vector3(0, 0.008 * maxf(0.0, dip), 0))
			a.tilt("body", Vector3(0.05 * dip, 0, 0.12))
			a.tilt("head", Vector3(-0.08 * dip, 0, -0.10))
			a.slide("leg_br", Vector3(0.004, 0.012, 0.012))
			a.tilt("leg_br", Vector3(-0.20 + 0.10 * dip, 0, 0.12))
			a.show_part("splint", a.get_meta("splint", 1.0))
			a.tilt("button", Vector3(0.15 * dip, 0, 0.10 * dip))
			_fidget(a, 0.5)
		"climb":  # Hand over hand. When he stops he hangs on and looks round.
			a.tilt("all", Vector3(-1.5708, 0, 0))
			a.slide("all", Vector3(0, 0.150, 0))
			a.legs(Animal.TROT, ABOUT.stride * 0.8, 0.50, 0.010)
			var going := clampf(a.pace * 4.0, 0.0, 1.0)
			var side := sin(a.way / (ABOUT.stride * 0.8) * TAU) * going
			a.tilt("body", Vector3(0, 0, 0.10 * side))
			a.tilt("head", Vector3(-0.12, 0, 0))
			a.glance("head", 0.7 * (1.0 - going), 1.6)
			for s: float in [-1.0, 1.0]:
				a.tilt("leg_fl" if s < 0 else "leg_fr", Vector3(-0.30, 0, s * 0.18))
			a.tilt("tail_1", Vector3(-0.55, 0.08 * side, 0))
			a.tilt("button", Vector3(0.9, 0, 0))
			_fidget(a, 0.6)
		"sit":  # On his bottom, turning the button over in his hands.
			a.breathe()
			_up(a, 1.0, 1.0, 0.74)
			var turn := sin(a.clock * 5.0) * smoothstep(-0.2, 0.3, sin(a.clock * 0.9))
			a.tilt("fore_l", Vector3(0.09 * turn, 0, 0))
			a.tilt("fore_r", Vector3(-0.09 * turn, 0, 0))
			_fidget(a)
			a.tilt("button", Vector3(0, 0.25 * turn, 0))
			a.glance("head", 0.45, 1.7)
			a.watch("head", 0.5 * a.ease_)
		"habit":  # Chases the end of his own tail with his eyes, then with all of him, and sits down surprised.
			var c := fposmod(t, 5.0)
			var look := Animal.during(c, 0.2, 1.8, 0.3)
			var spin := smoothstep(1.7, 3.3, c)
			a.breathe()
			a.tilt("all", Vector3(0, TAU * spin, 0))
			var busy := Animal.during(c, 1.6, 3.4, 0.2)
			a.slide("all", Vector3(0, 0.012 * absf(sin(c * 15.0)) * busy, 0))
			a.tilt("body", Vector3(0, 0.30 * maxf(look, busy), 0))
			a.tilt("head", Vector3(0.10, 0.75 * maxf(look, busy), 0))
			a.curl("tail", Vector3(0, -1.0 * maxf(look, busy), 0))
			for i in 4:
				a.tilt(["leg_fl", "leg_fr", "leg_bl", "leg_br"][i], Vector3(0.35 * sin(c * 15.0 + i * PI * 0.75) * busy, 0, 0))
			_up(a, Animal.during(c, 3.5, 5.0, 0.25), 0.3, 0.70)
			_fidget(a, 1.0 - busy)
		"gentle":  # Up on his hind legs to show you his button.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.7, 0.45)
			_up(a, k, 1.0, 0.86)
			a.watch("head", 0.5 * k)
			a.tilt("head", Vector3(0, 0, 0.16 * k * sin(t * 2.2)))
			a.tilt("button", Vector3(-0.45 * k, 0, 0))
			_fidget(a, 0.6)
		"ask":  # As tall as he goes, with his head on one side.
			a.breathe()
			_up(a, 1.0, 0.75, 0.98)
			var side := 1.0 if a.chance(floorf(a.clock / 2.3)) > 0.0 else -1.0
			a.watch("head", 0.35)
			a.tilt("head", Vector3(0.12, 0, 0.30 * side))
			a.slide("all", Vector3(0, 0.004 * maxf(0.0, sin(a.clock * 7.0)) * smoothstep(0.3, 0.8, sin(a.clock * 1.1)), 0))
			_fidget(a)
		"swim":  # All paddle and not much forward, nose held high.
			a.slide("all", Vector3(0, -0.106 + 0.004 * sin(a.clock * 2.6), 0))
			a.tilt("body", Vector3(-0.20, 0, 0.05 * sin(a.clock * 5.0)))
			a.tilt("head", Vector3(0.02, 0.05 * sin(a.clock * 2.5), 0))
			for i in 4:
				a.tilt(["leg_fl", "leg_br", "leg_fr", "leg_bl"][i], Vector3(0.60 * sin(a.clock * 9.0 + i * PI * 0.5) - (0.35 if i % 2 == 0 else -0.2), 0, 0))
			a.tilt("tail_1", Vector3(0.75, 0.15 * sin(a.clock * 3.0), 0))
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(-0.35, 0, 0))
			a.tilt("button", Vector3(-0.6, 0, 0))
		"lie":  # On his side, with one leg kept straight, looking about for something to do.
			a.breathe("body", 0.02, 0.3)
			a.tilt("all", Vector3(0, 0, 1.22))
			a.slide("all", Vector3(0.05, 0.024, 0))
			a.slide("leg_bl", Vector3(0.026, 0, 0.006))
			a.tilt("leg_bl", Vector3(-0.15, 0, 0))
			a.show_part("splint", a.get_meta("splint", 1.0))
			a.tilt("leg_br", Vector3(0.75, 0, -0.35))
			a.tilt("head", Vector3(-0.12, 0, -0.62))
			a.glance("head", 0.22, 2.0)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0 else "r"
				a.tilt("leg_f" + side, Vector3(-0.55, 0, 0))
				a.tilt("fore_" + side, Vector3(-0.55, 0, 0))
			a.curl("tail", Vector3(0.0, 0.80, 0))
			_fidget(a, 0.6)
			a.tilt("button", Vector3(-0.1, 0, -0.5))
		"sleep":  # Curled up small with his tail for a blanket.
			a.shut = true
			a.breathe("body", 0.035, 0.26)
			a.slide("body", Vector3(0, -0.018, 0))
			a.tilt("body", Vector3(0.12, 0, 0))
			a.tilt("head", Vector3(0.22, 0.42, 0.16))
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0 else "r"
				a.tilt("leg_f" + side, Vector3(-0.95, 0, 0))
				a.tilt("fore_" + side, Vector3(-0.35, 0, 0))
				a.tilt("ear_" + side, Vector3(-0.45, 0, 0))
			a.curl("tail", Vector3(0, -1.35, 0))
			a.tilt("button", Vector3(-0.5, 0, 0))
		"wary":  # Small and low, with only his eyes moving.
			a.usual(what, t)
			a.slide("body", Vector3(0, -0.012, 0))
			for leg: String in ["fore_l", "fore_r"]:
				a.slide(leg, Vector3(0, 0.012, 0))
			for ear: String in ["ear_l", "ear_r"]:
				a.tilt(ear, Vector3(-0.35, 0, 0))
			a.curl("tail", Vector3(0, 0.8, 0))
			a.tilt("tail_1", Vector3(0.38, 0, 0))
		_:
			a.usual(what, t)
			var c := fposmod(a.clock, 4.3)  # A shuffle from foot to foot now and then.
			var step := Animal.during(c, 2.2, 3.1, 0.12)
			for i in 4:
				a.tilt(["leg_fl", "leg_fr", "leg_bl", "leg_br"][i], Vector3(0.20 * maxf(0.0, sin(c * 16.0 + i * PI)) * step, 0, 0))
			a.tilt("body", Vector3(0, 0, 0.05 * sin(c * 16.0) * step))
			_fidget(a)
