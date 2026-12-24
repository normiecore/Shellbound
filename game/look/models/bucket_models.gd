class_name BucketModels
extends RefCounted
## What the crab has put by and hands up in the ferry bucket, and the pole the bucket goes down from. Metres, with the
## surface of the water in the bucket at 0.

const HIGH := 0.75  ## Of the bucket.
const WATER := 0.50  ## Height of the water in it.
const WIDE := 0.335  ## And how far that reaches from the middle.
const HANDLE := 1.46 * HIGH
const BUTT := Vector3(-0.42, -2.46, -3.35)  ## The pole, from its tip.
const FANS := [Vector3(0.0, 0.165, 0.02), Vector3(0.14, 0.11, 0.06), Vector3(-0.13, 0.12, 0.07), Vector3(0.05, 0.10, 0.17), Vector3(-0.06, 0.10, -0.15)]
const NESTED := [0.40, 0.22, 0.12]  ## Three more buckets, each inside the one before.
const BRASS := Color("d9a441")

static var _made := {}


static func piece(id: String) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 100)
		_draw(m, id)
		_made[id] = m.mesh()
	return _made[id]


static func _draw(m: MeshKit, id: String) -> void:
	match id:
		"bucket": BoathouseModels.bucket(m, HIGH)
		"water": water(m)
		"pole":
			m.stuff = "wood"
			m.tube([BUTT, BUTT * 0.62 + Vector3(0, 0.45, 0), BUTT * 0.28 + Vector3(0, 0.62, 0), Vector3(0, 0.22, -0.12), Vector3.ZERO], [0.065, 0.055, 0.045, 0.032, 0.022], Color("b08a5a"), 8, 26)
			m.stuff = "rope"
			for at: float in [0.0, 0.06, 0.12]:
				m.ball(Vector3(0, 0.02 + at * 0.6, -at), Vector3(0.045, 0.03, 0.045), Color("e2cfa4"), 8, 5)
		"chalk":
			m.tube([Vector3(-0.115, 0, 0), Vector3(-0.10, 0, 0), Vector3(0.085, 0.004, 0), Vector3(0.115, 0.018, 0)], [0.045, 0.052, 0.050, 0.022], func(u: float, v: float, _p: Vector3) -> Color: return Color("fdf8ea").darkened(0.05 * sin(u * 19.0) * sin(v * 13.0)), 12, 16)
			m.ball(Vector3(-0.115, 0, 0), Vector3(0.006, 0.044, 0.044), Color("efe6d0"), 12, 5)
		"star":
			m.ball(Vector3(0, 0.03, 0), Vector3(0.095, 0.045, 0.095), Color("e8743f"), 14, 7)
			for k in 11:
				var a := k * 2.4
				m.ball(Vector3(cos(a) * 0.022 * sqrt(k), 0.074 - 0.0017 * k, sin(a) * 0.022 * sqrt(k)), 0.009, Color("ffd9a0"), 6, 4)
		"star_arm":  # Along z, from the middle.
			m.tube([Vector3(0, 0.028, 0.03), Vector3(0, 0.030, 0.12), Vector3(0, 0.016, 0.21), Vector3(0, 0.012, 0.255)], [0.062, 0.050, 0.030, 0.008], Color("e8743f"), 9, 14)
			for k in 6:
				m.ball(Vector3(0, 0.082 - 0.0075 * k, 0.07 + 0.027 * k), 0.0105 - 0.0008 * k, Color("ffd9a0"), 6, 4)
		"boot":
			var leather := func(_u: float, v: float, p: Vector3) -> Color: return Color("6f4a35").lerp(Color("8d9a6c"), smoothstep(0.02, -0.08, p.y) * 0.6)
			m.tube([Vector3(0, 0.24, -0.08), Vector3(0, 0.12, -0.085), Vector3(0, 0.0, -0.07), Vector3(0, -0.045, 0.03), Vector3(0, -0.055, 0.14), Vector3(0, -0.055, 0.20)], [0.092, 0.086, 0.088, 0.080, 0.078, 0.045], leather, 14, 26)
			m.tube([Vector3(0, 0.245, -0.08), Vector3(0, 0.262, -0.08)], [0.101, 0.098], Color("a8754e"), 14, 3)
			m.ball(Vector3(0, 0.262, -0.08), Vector3(0.082, 0.006, 0.082), Color("2e1d18"), 14, 4)
			m.ball(Vector3(0, -0.115, 0.07), Vector3(0.09, 0.028, 0.18), Color("3f2a22"), 16, 5)
			for k in 3:
				m.stick(Vector3(-0.05, 0.02 + 0.055 * k, 0.012 - 0.007 * k), Vector3(0.05, 0.035 + 0.055 * k, 0.012 - 0.007 * k), 0.008, Color("f0e2bd"), 5)
		"rock":
			m.stuff = "rock"
			m.ball(Vector3(0, -0.01, 0), Vector3(0.24, 0.10, 0.21), Color("8c8b86"), 16, 9, 0.12)
			m.stuff = ""
			for at: Vector3 in FANS:
				m.tube([Vector3(at.x, at.y - 0.09, at.z), Vector3(at.x, at.y - 0.02, at.z), at], [0.072, 0.052, 0.036], func(u: float, _v: float, _p: Vector3) -> Color: return Color("f4ead6").lerp(Color("c9b3a4"), 0.5 + 0.5 * sin(u * TAU * 7.0)), 14, 6)
				m.ball(at, Vector3(0.031, 0.004, 0.031), Color("4a2f3c"), 10, 4)
		"fan":  # What a barnacle puts out to eat with.
			for k in 7:
				var a := (k - 3) * 0.34
				m.tube([Vector3.ZERO, Vector3(sin(a) * 0.05, 0.055, 0.012), Vector3(sin(a) * 0.10, 0.085 + 0.018 * cos(a * 1.5), 0.045)], [0.0075, 0.006, 0.003], Color("f08fa0").lerp(Color("ffd9cf"), absf(a) * 0.7), 5, 8)
		"bell":
			m.stuff = "brass"
			m.surf(26, 10, func(u: float, v: float) -> Vector3:
				var r := 0.055 + 0.055 * smoothstep(0.0, 0.35, v) + 0.055 * pow(v, 4.0)
				return Vector3(cos(u * TAU) * r * smoothstep(-0.02, 0.10, v), 0.23 - 0.20 * v, sin(u * TAU) * r * smoothstep(-0.02, 0.10, v)),
				func(_u: float, v: float, _p: Vector3) -> Color: return BRASS.lerp(Color("5f9c8c"), smoothstep(0.62, 0.72, 0.5 + 0.5 * sin(v * 27.0)) * 0.45), true, false)
			m.tube([Vector3(-0.035, 0.225, 0), Vector3(-0.03, 0.275, 0), Vector3(0.03, 0.275, 0), Vector3(0.035, 0.225, 0)], [0.011, 0.012, 0.012, 0.011], BRASS, 7, 12)
			m.ball(Vector3(0, 0.03, 0), 0.03, Color("8a6428"), 9, 6)
		"float":
			m.glow = 0.22
			m.ball(Vector3(0, 0.05, 0), Vector3.ONE * 0.165, Color("5fb39a"), 22, 14)
			m.glow = 0.0
			m.stuff = "rope"
			for k in 4:
				var ring := []
				for i in 25:
					var a := i * TAU / 24.0
					var p := Vector3(cos(a), sin(a), 0) * 0.170
					ring.append(p.rotated(Vector3.UP, k * PI / 4.0) + Vector3(0, 0.05, 0))
				m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.0075), Color("e2cfa4"), 5, 36)
			var belt := []
			for i in 25:
				belt.append(Vector3(cos(i * TAU / 24.0) * 0.171, 0.05, sin(i * TAU / 24.0) * 0.171))
			m.tube(belt, belt.map(func(_p: Vector3) -> float: return 0.0085), Color("e2cfa4"), 5, 36)
			m.ball(Vector3(0, 0.225, 0), Vector3(0.03, 0.022, 0.03), Color("e2cfa4"), 8, 5)
		"small_0", "small_1", "small_2": BoathouseModels.bucket(m, NESTED[int(id[-1])])
		"bead": m.ball(Vector3.ZERO, 0.035, Color("fbf3e6"), 12, 8)
		"dot": m.ball(Vector3.ZERO, 0.018, Color("e6f7f2"), 8, 6)


static func water(m: MeshKit) -> void:
	m.ball(Vector3(0, -0.008, 0), Vector3(WIDE, 0.008, WIDE), Color("5aa9a6"), 24, 4)
