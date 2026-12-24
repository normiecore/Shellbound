extends RefCounted
## A ghost crablet: a pale button of a crab, mostly eyes. Four of them have a name and something of their own to be known by:
## Pim and Bo a neckerchief, and Bo one claw much larger; Dilly a petal over her head; Tuck a limpet shell pulled low.
## Whoever moves them sets Animal.raised, how high each claw is held, because they copy somebody else.

const FROM := ["walter"]
const Crab := preload("res://look/models/animals/walter.gd")
const KINDS := [{"id": "crablet", "name": "Ghost crablet"},
	{"id": "pim", "name": "Pim", "iris": "6b4a2e"}, {"id": "bo", "name": "Bo", "iris": "4f7a52"},
	{"id": "dilly", "name": "Dilly", "iris": "5d6fa8"}, {"id": "tuck", "name": "Tuck", "iris": "7a6a78"}]
const ABOUT := {"size": 0.34, "speed": 0.75, "stride": 0.16, "gait": "walk", "reach": 0.4, "shadow": true, "acts": [],
	"face": {"yaw": 0.30, "top": 0.06, "smile": 0.04}}

const SAND := Color("fdf0dc")
const PALE := Color("fffaf0")
const WARM := Color("f3cfa6")
const MID := Vector3(0, 0.125, 0)
const WIDE := Vector3(0.140, 0.090, 0.112)


static func build(a: Animal, kind: int) -> void:
	var m := a.kit
	var who: String = KINDS[kind].id
	var hat := who == "tuck"
	m.stuff = "smooth"
	a.joint("body", Vector3(0, 0.09, 0))
	a.joint("head", Vector3(0, 0.12, 0.0), "body")
	m.glow = Figure.FACE
	m.ball(MID, WIDE, func(_u: float, _v: float, p: Vector3) -> Color:
		var up := (p.y - MID.y) / WIDE.y
		return PALE.lerp(SAND, smoothstep(-0.5, 0.2, up)).lerp(WARM, 0.45 * smoothstep(0.35, 1.0, up)), 16, 10)
	for s: float in [-1.0, 1.0]:  # Cheeks.
		m.ball(Crab.on_ball(MID, WIDE, Vector3(s * 0.62, 0.02, 0.78)) - Vector3(s * 0.005, 0, 0.005), Vector3(0.018, 0.011, 0.008), Color("eda58c"), 7, 4)
	var high := -0.035 if hat else 0.0
	Crab.stalks(a, [Vector3(0.045, 0.190, 0.050), Vector3(0.050, 0.235 + high * 0.6, 0.066), Vector3(0.054, 0.272 + high, 0.074)], [0.021, 0.015, 0.022], SAND)
	Face.eyes(a, Vector3(0.055, 0.293 + high, 0.080), 0.0410, {"lid": SAND.lerp(WARM, 0.45), "iris": Color(KINDS[kind].get("iris", "5a4636")), "yaw": ABOUT.face.yaw, "pupil": 0.72})
	a.on("head")
	m.stuff = "smooth"
	var line := func(x: float, y: float) -> Vector3: return Crab.on_front(MID, WIDE, x, y, 0.0012)
	Face.mouth(a, line.call(0.0, 0.1250), [line.call(0.012, 0.1225), line.call(0.024, 0.1240), line.call(0.034, 0.1290)], 0.0044, Color("7c4238"), Vector3(0.014, 0.012, 0.008))
	m.glow = 0.0
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var k := i % 3
		Crab.leg(a, Crab.LEGS[i], Vector3(s * 0.095, 0.105, 0.030 - 0.045 * k), Vector3(s * (0.172 + 0.010 * (k % 2)), 0.150, 0.045 - 0.075 * k), Vector3(s * (0.204 + 0.010 * (k % 2)), 0.004, 0.060 - 0.095 * k), [0.021, 0.018, 0.013, 0.005], WARM.lerp(SAND, 0.4), WARM.darkened(0.12), PALE)
	for s: float in [-1.0, 1.0]:
		var big := 1.7 if who == "bo" and s > 0.0 else 1.0  # The one he waves with.
		var wrist := Vector3(s * 0.158, 0.105, 0.120)
		Crab.arm(a, s, Vector3(s * 0.100, 0.115, 0.062), Vector3(s * 0.156, 0.108, 0.080), wrist, 0.020 * lerpf(1.0, big, 0.4), WARM, SAND)
		Crab.claw(a, s, wrist, Vector3(-s * 0.30, 0.02, 0.92), 0.098 * big, 0.034 * big, PALE.lerp(WARM, 0.25), PALE, 0.60)
	_own(a, who)
	m.stuff = ""


static func _own(a: Animal, who: String) -> void:
	var m := a.kit
	match who:
		"pim", "bo":
			a.on("body")
			var cloth := Color("bf3b30") if who == "pim" else Color("f0b51f")
			m.stuff = "cloth"
			var round_it := []
			var thick := []
			for i in 13:  # Low across the front, under the chin, and up over the back.
				var turn := TAU * i / 12.0
				var up := -0.42 * sin(turn)
				var out := sqrt(1.0 - up * up)
				round_it.append(MID + Vector3(cos(turn) * out, up, sin(turn) * out) * (WIDE + Vector3.ONE * 0.004))
				thick.append(0.0165)
			m.tube(round_it, thick, cloth, 6, 24)
			var knot := MID + Vector3(0, -0.44, 0.93) * WIDE + Vector3(0, 0, 0.012)
			m.ball(knot, Vector3(0.022, 0.018, 0.016), cloth.darkened(0.12), 7, 5)
			var long := 0.066 if who == "pim" else 0.050  # Two ends that are a bit too long.
			for s: float in [-1.0, 1.0]:
				m.blade(knot + Vector3(s * 0.008, 0, 0.006), Vector3(s * 0.040, -long, 0.022), 0.044, cloth, cloth.lightened(0.12), 0.1, 0.0)
		"dilly":
			a.on("head")
			m.stuff = "petal"
			var pink := Color("ea5a9d")
			# One petal, a good deal too large, lying over her from the back of the shell to between the eyes.
			m.surf(10, 10, func(u: float, v: float) -> Vector3:
				var wide := 0.165 * sin(PI * pow(v * 0.94 + 0.04, 0.75))
				var x := (u * 2.0 - 1.0) * wide
				return Vector3(x, 0.212 + 0.135 * sin(v * PI * 0.80) - 2.4 * x * x, -0.175 + 0.235 * v),
				func(u: float, v: float, _p: Vector3) -> Color: return pink.lerp(Color("fff0c8"), 0.75 * smoothstep(0.35, 0.0, v) + 0.12 * absf(u * 2.0 - 1.0)), false, false)
		"tuck":
			a.on("head")
			m.stuff = "spiral_shell"
			var shell := Color("8c7f86")
			m.surf(21, 7, func(u: float, v: float) -> Vector3:
				var r := 0.150 * pow(v, 0.8) * (1.0 + 0.05 * cos(u * TAU * 7.0) * v)
				var at := Vector3(cos(u * TAU) * r, -0.115 * v, sin(u * TAU) * r * 0.94)
				return Vector3(0, 0.392, 0.010) + Basis(Vector3.RIGHT, -0.16) * at,
				func(u: float, v: float, _p: Vector3) -> Color: return shell.lerp(Color("e9dcc8"), 0.35 + 0.3 * cos(u * TAU * 7.0) - 0.2 * v), true)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":
			var k := a.way / ABOUT.stride * TAU
			Crab.steps(a, ABOUT.stride, 0.34, 0.24)
			a.slide("body", Vector3(0, 0.006 * absf(cos(k)), 0))
			a.tilt("body", Vector3(0, 0.05 * sin(k), 0.05 * sin(k)))
		"sleep":
			a.shut = true
			Crab.squat(a, 0.035)
			a.breathe("body", 0.030, 0.25)
			a.tilt("head", Vector3(0.10, 0, 0.08))
		"wary":
			Crab.squat(a, 0.030)
			a.watch("head", 0.5, 0.4)
		"gentle":
			a.breathe("body", 0.020, 0.4)
			a.watch("head", 0.5, 0.4)
			a.tilt("head", Vector3(-0.04, 0, 0.10 * sin(t * 3.0)))
		_:
			a.breathe("body", 0.016, 0.35)
			a.glance("head", 0.22, 3.1, 0.05)
	for s: float in [-1.0, 1.0]:
		var up := a.raised.x if s < 0.0 else a.raised.y
		var out := -0.15 if KINDS[a.kind].id == "bo" and s > 0.0 else 0.18  # The large one in front of him, clear of his neighbour.
		Crab.hand(a, s, 1.0 * up, out * up, 0.35 * up, 0.40 * up * absf(sin(a.clock * 5.0)))
