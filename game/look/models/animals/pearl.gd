extends RefCounted
## Pearl: a slim, upright crab in pale rose and cream, with long claws, long feelers swept back, and eyes that give little away.
## She wears one pearl.

const FROM := ["walter"]
const Crab := preload("res://look/models/animals/walter.gd")
const KINDS := [{"id": "pearl", "name": "Pearl"}]
const ABOUT := {"size": 0.38, "speed": 0.30, "stride": 0.17, "gait": "walk", "reach": 0.4, "shadow": true, "acts": ["sing", "sit", "listen", "turn_away"],
	"face": {"yaw": 0.36, "top": -0.22, "low": 0.24, "slant": 0.02, "smile": -0.06, "nod": -0.05}}

const ROSE := Color("e2a9a6")
const CREAM := Color("f6e7d8")
const DEEP := Color("b0616f")
const MID := Vector3(0, 0.168, -0.022)
const WIDE := Vector3(0.108, 0.082, 0.100)
const HEAD := Vector3(0, 0.205, 0.028)
const FACE := Vector3(0.086, 0.070, 0.072)


static func build(a: Animal, _kind: int) -> void:
	var m := a.kit
	m.stuff = "smooth"
	a.joint("body", Vector3(0, 0.130, -0.020))
	m.ball(MID, WIDE, func(_u: float, _v: float, p: Vector3) -> Color: return _glaze(p, (p.y - MID.y) / WIDE.y), 16, 10)
	for i in 3:  # Fine ridges over her back, like the growth lines of a shell.
		var z := -0.052 - 0.020 * i
		var path := []
		for j in 7:
			var x := (j - 3) / 3.0 * (0.066 - 0.012 * i)
			var high := sqrt(maxf(0.0, 1.0 - pow(x / WIDE.x, 2.0) - pow((z - MID.z) / WIDE.z, 2.0)))
			path.append(Vector3(x, MID.y + WIDE.y * high - 0.0022, z))
		m.tube(path, [0.0012, 0.0032, 0.0036, 0.0036, 0.0036, 0.0032, 0.0012], CREAM, 4, 6)
	a.joint("head", Vector3(0, 0.180, 0.005), "body")
	m.glow = Figure.FACE
	m.ball(HEAD, FACE, func(_u: float, _v: float, p: Vector3) -> Color: return _glaze(p, (p.y - HEAD.y) / FACE.y), 16, 9)
	for s: float in [-1.0, 1.0]:
		m.ball(Crab.on_ball(HEAD, FACE, Vector3(s * 0.62, -0.16, 0.77)) - Vector3(s * 0.0045, 0, 0.0045), Vector3(0.014, 0.0085, 0.0070), Color("dc8f93"), 7, 4)
	Crab.stalks(a, [Vector3(0.033, 0.255, 0.036), Vector3(0.036, 0.292, 0.036), Vector3(0.041, 0.324, 0.042)], [0.0155, 0.0110, 0.0150], ROSE.lerp(CREAM, 0.4))
	Face.eyes(a, Vector3(0.042, 0.338, 0.045), 0.0275, {"lid": ROSE.lerp(DEEP, 0.30), "iris": Color("73868f"), "yaw": ABOUT.face.yaw, "pupil": 0.56})
	a.on("head")
	m.stuff = "smooth"
	var line := func(x: float, y: float) -> Vector3: return Crab.on_front(HEAD, FACE, x, y, 0.0012)
	Face.mouth(a, line.call(0.0, 0.1830), [line.call(0.009, 0.1812), line.call(0.018, 0.1822), line.call(0.026, 0.1852)], 0.0036, Color("8c3f4c"), Vector3(0.011, 0.010, 0.007))
	for s: float in [-1.0, 1.0]:  # Feelers, up and over and a long way back.
		m.tube([Vector3(s * 0.056, 0.236, 0.066), Vector3(s * 0.076, 0.276, 0.074), Vector3(s * 0.100, 0.304, 0.030), Vector3(s * 0.122, 0.298, -0.050), Vector3(s * 0.146, 0.262, -0.128)], [0.0068, 0.0054, 0.0044, 0.0034, 0.0014],
				func(_u: float, v: float, _p: Vector3) -> Color: return ROSE.lerp(DEEP, smoothstep(0.3, 1.0, v)), 5, 9)
	# The pearl, in a small gold cup on her brow, between the stalks.
	var brow := Crab.on_ball(HEAD, FACE, Vector3(0, 0.80, 0.60))
	var up := Vector3(0, 0.72, 0.69)
	m.tube([brow - up * 0.004, brow + up * 0.008], [0.0095, 0.0142], Color("d9b56a"), 9, 1)
	m.stuff = "eye"
	m.ball(brow + up * 0.0125, 0.0135, func(_u: float, _v: float, p: Vector3) -> Color: return Color("fbf6ef").lerp(Color("e3d3e2"), smoothstep(brow.y + 0.014, brow.y, p.y)), 11, 7)
	m.ball(brow + up * 0.0230 + Vector3(-0.004, 0.003, 0), 0.0032, Figure.GLINT * 1.3, 5, 3)
	m.stuff = "smooth"
	m.glow = 0.0
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var k := i % 3
		Crab.leg(a, Crab.LEGS[i], Vector3(s * 0.070, 0.135, 0.014 - 0.040 * k), Vector3(s * (0.138 + 0.010 * (k % 2)), 0.176, 0.030 - 0.062 * k), Vector3(s * (0.176 + 0.012 * (k % 2)), 0.004, 0.046 - 0.088 * k), [0.0165, 0.0140, 0.0105, 0.0035], ROSE.lerp(CREAM, 0.30), DEEP, DEEP)
	for s: float in [-1.0, 1.0]:
		var wrist := Vector3(s * 0.112, 0.128, 0.104)
		Crab.arm(a, s, Vector3(s * 0.062, 0.156, 0.028), Vector3(s * 0.124, 0.136, 0.058), wrist, 0.0165, ROSE, CREAM)
		Crab.claw(a, s, wrist, Vector3(-s * 0.50, -0.16, 0.86), 0.122, 0.0250, CREAM.lerp(ROSE, 0.35), DEEP, 0.48)
	m.stuff = ""


## Rose above and cream below, with a bloom of lilac and gold where the light would turn on a shell.
static func _glaze(p: Vector3, up: float) -> Color:
	var c := CREAM.lerp(ROSE, smoothstep(-0.55, 0.55, up))
	return c.lerp(Color("d6b8dc"), 0.45 * smoothstep(0.2, 1.0, sin(p.x * 34.0 + p.y * 40.0))).lerp(Color("fbe6c0"), 0.40 * smoothstep(0.3, 1.0, sin(p.z * 38.0 - p.x * 21.0 + 1.4)))


static func act(a: Animal, what: String, t: float) -> void:
	var sway := sin(a.clock * 1.3)
	match what:
		"go", "run":  # On the points of her toes, claws folded.
			var k := a.way / ABOUT.stride * TAU
			Crab.steps(a, ABOUT.stride, 0.30, 0.16)
			a.slide("body", Vector3(0, 0.004 + 0.003 * cos(k * 2.0), 0))
			a.tilt("body", Vector3(0.03, 0.03 * sin(k), 0.02 * sin(k)))
			_folded(a, 0.03 * sin(k))
		"sing":  # Up tall, eyes nearly closed. The long notes open the claws.
			var note := 0.5 + 0.5 * sin(t * 1.15 - 1.2)
			var trill := 0.5 + 0.5 * sin(t * 6.2)
			var k := smoothstep(0.0, 0.9, t)
			a.slide("body", Vector3(0, (0.006 + 0.008 * note) * k, 0))
			a.swell("body", Vector3.ONE * (1.0 + 0.025 * note * k))
			a.tilt("body", Vector3(-0.10 - 0.06 * note, 0.05 * sway, 0.05 * sway) * k)
			a.tilt("head", Vector3(-0.12 - 0.10 * note, 0, 0.07 * sin(a.clock * 0.8)) * k)
			a.lids = (0.45 + 0.35 * note) * k
			_sound(a, (0.30 + 0.55 * note + 0.15 * trill) * k)
			for s: float in [-1.0, 1.0]:
				Crab.hand(a, s, (0.30 + 0.40 * note) * k, (0.20 + 0.45 * note) * k, 0.12 * k, (0.08 + 0.30 * note) * k)
		"sit":
			Crab.squat(a, 0.050)
			a.breathe("body", 0.014, 0.26)
			a.glance("head", 0.45, 4.6, 0.04)
			a.watch("head", 0.35 * a.ease_)
			_folded(a, 0.02 * sway)
		"listen":  # Leans to it and forgets to be careful.
			a.breathe("body", 0.008, 0.2)
			var k := smoothstep(0.0, 1.2, t)
			a.watch("head", 0.3)
			a.tilt("body", Vector3(0.07, 0.05, -0.04) * k)
			a.tilt("head", Vector3(-0.04, 0.12, -0.20) * k)
			Crab.hand(a, -1.0, 0.42 * k, 0.10 * k, 0.15 * k, 0.05)
			Crab.hand(a, 1.0, 0.04)
			a.lids = 0.10 * k
		"turn_away":  # A shoulder, and her chin up. After a moment she looks back to see if you noticed.
			a.breathe("body", 0.012, 0.25)
			var k := smoothstep(0.0, 0.8, t)
			var back := Animal.during(fposmod(t, 7.0), 3.4, 5.0, 0.35)
			a.tilt("body", Vector3(-0.05, -0.42, 0) * k)
			a.tilt("head", Vector3(-0.12, -0.55 + 0.75 * back, 0.06) * k)
			a.lids = 0.42 * k * (1.0 - back)
			_folded(a, 0.12 * k)
		"gentle":
			a.breathe("body", 0.016, 0.28)
			var k := Animal.during(t, 0.0, 3.7, 0.8)
			a.watch("head", 0.7 * k)
			a.tilt("head", Vector3(0.05, 0, 0.13) * k)
			Crab.hand(a, 1.0, 0.40 * k, 0.05, 0.10 * k, 0.10 * k)
			Crab.hand(a, -1.0, 0.06 * k)
		"sleep":
			a.shut = true
			Crab.squat(a, 0.052)
			a.breathe("body", 0.026, 0.2)
			a.tilt("head", Vector3(0.22, 0.10, 0.08))
			_folded(a, -0.04)
		"wary":  # Taller, and a step further off without moving.
			a.slide("body", Vector3(0, 0.005, -0.008))
			a.tilt("body", Vector3(-0.09, 0, 0))
			a.watch("head", 0.85)
			_folded(a, 0.22)
		_:
			a.breathe("body", 0.012, 0.26)
			a.tilt("body", Vector3(0, 0, 0.012 * sway))
			a.glance("head", 0.5, 3.6, 0.05)
			a.watch("head", 0.5 * a.ease_)
			_folded(a, 0.02 * sway)


## Her claws one before the other in front of her, as one folds one's hands.
static func _folded(a: Animal, up: float) -> void:
	Crab.hand(a, -1.0, 0.05 + up, -0.10)
	Crab.hand(a, 1.0, 0.20 + up, -0.10)


## Opens her mouth for a note. `k` is how wide.
static func _sound(a: Animal, k: float) -> void:
	if not a._face.is_empty():
		a._face[Face.GAPE] = k
