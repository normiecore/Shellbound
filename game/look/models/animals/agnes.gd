extends RefCounted
## Agnes, a sea turtle, and an old one: a pale worn shell with a piece out of its edge, barnacles and a little weed on it, a
## creased neck, heavy lids and a dry mouth. Drawn and moved like the others (sea_turtle.gd), only slower. "swim", "habit"
## and "nod" may be in the water; everything else is on the sand, where she lies at y = 0.

const FROM := ["sea_turtle"]
const KINDS := [{"id": "agnes", "name": "Agnes", "shell": "b9ae92", "streak": "d8cfb2", "dark": "837a64", "seam": "5c5646", "scale": "7d765f", "line": "d8cfae", "belly": "efe5c8", "beak": "c4b791",
	"long": 0.372, "wide": 0.292, "high": 0.122, "taper": 0.12, "point": 0.04, "head": 0.205, "broad": 0.076, "sides": 4, "brows": 1, "both": true}]
const ABOUT := {"size": 1.05, "coat": "scale", "speed": 0.17, "stride": 0.24, "gait": "swim", "swims": true, "reach": 0.5,
	"face": {"yaw": 0.66, "top": -0.36, "low": 0.16, "slant": 0.10, "nod": 0.0},
	"acts": ["swim", "raise", "haul", "nest", "nod"]}
const CHIP := 1.02  ## Where on the edge of the shell the piece is missing, in radians from the front towards +x.
const WET := ["swim", "habit"]
const LIP := 104.0  ## How far round the head the line of the mouth is, in degrees.


static func _kind() -> GDScript:
	return Animal.code("sea_turtle")


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind].duplicate()
	k.id = "green"  # Whose plates and way of moving she has.
	var t := _kind()
	var belly := Color(k.belly)
	var scale := Color(k.scale)
	var line := Color(k.line)
	var tone := Color(k.shell)
	var m := a.kit
	var first := m.points.size()
	a.joint("body", Vector3.ZERO)
	m.surf(24, 3, func(u: float, v: float) -> Vector3:
		var q := sin(v * PI * 0.5)
		return t.shell(k, sin(u * TAU) * q, cos(u * TAU) * q, -0.002), Color(k.seam), true)
	m.surf(24, 3, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 3.0)
		var q: float = [1.0, 0.86, 0.66, 0.0][row]
		var p: Vector3 = t.shell(k, sin(u * TAU) * q, cos(u * TAU) * q)
		return Vector3(p.x, t.shell(k, sin(u * TAU), cos(u * TAU)).y - 0.002 if row == 0 else [0.0, -0.046, -0.080, -0.086][row], p.z), func(_u: float, v: float, _p: Vector3) -> Color: return belly.lerp(tone, 0.45 if v == 0.0 else 0.0), true)
	t._plates(a, k)
	# The piece that is missing: everything near it is drawn in towards the middle.
	var edge: Vector3 = t.shell(k, sin(CHIP), cos(CHIP))
	var inward := Vector3(-edge.x, 0, -0.045 - edge.z).normalized()
	for i in range(first, m.points.size()):
		var d := m.points[i] - edge
		var along := absf(Vector3(d.x, 0, d.z).dot(inward.cross(Vector3.UP)))
		var deep := lerpf(0.0, 0.046, smoothstep(0.062, 0.012, along)) - Vector3(d.x, 0, d.z).dot(inward)
		if deep > 0.0 and along < 0.062:
			m.points[i] += inward * deep + Vector3(0, deep * 0.10, 0)
	_on_shell(a, k, t)
	# Neck: loose skin in rings.
	var from := float(k.long) - 0.095
	var to := float(k.long) - 0.015
	var b: float = k.broad
	a.joint("neck", Vector3(0, -0.030, from), "body")
	m.glow = Figure.FACE * 0.6
	var neck := []
	var sizes := []
	for i in 9:
		var x := i / 8.0
		var ring := 1.0 + (0.075 if i % 2 == 1 else -0.045) * smoothstep(0.1, 0.4, x)
		neck.append(Vector3(0, lerpf(-0.036, -0.010, x), lerpf(from - 0.08, to + 0.040, x)))
		sizes.append(Vector2(lerpf(0.130, b * 0.92, sqrt(x)) * ring, lerpf(0.042, b * 0.82, x) * ring))
	a.loft(neck, sizes, func(u: float, v: float, _p: Vector3) -> Color:
		var c := belly.lerp(scale.lerp(line, 0.42), smoothstep(-0.35, 0.10, Figure.up_of(u)))
		return c.darkened(0.20 * (0.5 + 0.5 * cos(v * 0.86 * TAU * 4.0 + 0.5))), 9, 12)
	a.joint("head", Vector3(0, -0.012, to), "neck")
	_head(a, k, t, Vector3(0, -0.004, to))
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var wide: float = k.wide
		var front := [Vector3(s * wide * 0.52, -0.040, 0.165), Vector3(s * (wide + 0.035), -0.040, 0.215), Vector3(s * (wide + 0.170), -0.052, 0.130), Vector3(s * (wide + 0.255), -0.064, -0.020), Vector3(s * (wide + 0.285), -0.072, -0.135)]
		a.bend("arm_" + side, [front[0], front[1].lerp(front[2], 0.35), front[4]], "body")
		t._flipper(a, front, [Vector3(0, 0, 1), Vector3(s * 0.25, 0, 1), Vector3(s * 0.70, 0, 0.75), Vector3(s * 0.95, 0, 0.35), Vector3(s, 0, 0.25)], [0.064, 0.069, 0.066, 0.048, 0.014], [0.036, 0.030, 0.018, 0.012, 0.005], s, k, 8,
				[[0.27, 0.39], [0.41, 0.52], [0.54, 0.64], [0.66, 0.76], [0.78, 0.87]])
		a.joint("leg_" + side, Vector3(s * wide * 0.44, -0.046, -0.255), "body")
		var hind := [Vector3(s * wide * 0.36, -0.046, -0.215), Vector3(s * wide * 0.62, -0.052, -0.315), Vector3(s * wide * 0.80, -0.064, -0.400), Vector3(s * wide * 0.86, -0.072, -0.462)]
		t._flipper(a, hind, [Vector3(s, 0, 0.6), Vector3(s, 0, 0.45), Vector3(s, 0, 0.30), Vector3(s, 0, 0.25)], [0.046, 0.044, 0.056, 0.022], [0.028, 0.020, 0.011, 0.004], s, k, 6, [[0.42, 0.62], [0.65, 0.82]])
	a.on("body")
	a.loft([Vector3(0, -0.050, -0.340), Vector3(0, -0.054, -0.415), Vector3(0, -0.062, -0.475)], [0.028, 0.018, 0.005], scale.lerp(belly, 0.4), 6, 3)


## What the years have left on it: barnacles in two places, and a little weed towards the back.
static func _on_shell(a: Animal, k: Dictionary, t: GDScript) -> void:
	var m := a.kit
	m.stuff = "smooth"
	for each: Array in [[0.46, 0.44, 0.019], [0.58, 0.33, 0.014], [0.37, 0.57, 0.012], [0.56, 0.52, 0.011], [-0.52, -0.16, 0.017], [-0.61, -0.29, 0.012], [-0.42, -0.30, 0.011]]:
		var at: Vector3 = t.shell(k, each[0], each[1], 0.0)
		var r: float = each[2] * 1.2
		var up := (at - Vector3(0, -0.22, -0.045)).normalized()
		m.tube([at - up * 0.004, at + up * r * 0.72, at + up * r * 0.45], [r * 1.15, r * 0.52, r * 0.30], func(u: float, v: float, _p: Vector3) -> Color:
			if v > 0.74:
				return Color("6b5f50")
			return Color("e6d6ac").darkened(0.26 * (0.5 + 0.5 * cos(u * TAU * 4.0)) * (1.0 - v)), 8, 2)
	m.stuff = ""
	for i in 5:
		var x := -0.42 + i * 0.13 + 0.03 * (i % 2)
		var root: Vector3 = t.shell(k, x, -0.62 - 0.08 * (i % 2), 0.001)
		var long := 0.066 + 0.009 * (i * 3 % 4)
		var bend_ := 0.02 * sin(i * 2.2)
		var green := Color("4f6632").lerp(Color("75803f"), (i * 2 % 5) / 4.0)
		m.surf(2, 4, func(u: float, v: float) -> Vector3:
			var p: Vector3 = root + Vector3(bend_ * sin(v * PI) + (u - 0.5) * 0.022 * (1.0 - v * 0.8), 0, -long * v)
			var on: float = (t.shell(k, p.x / 0.27, clampf((p.z + 0.045) / 0.372, -1.0, 1.0), 0.0) as Vector3).y
			return Vector3(p.x, maxf(on, -0.018) + 0.008 + 0.004 * sin(v * 7.0 + i) + 0.003 * float(u == 0.5), p.z), green, false, true)


static func _head(a: Animal, k: Dictionary, t: GDScript, at: Vector3) -> void:
	var m := a.kit
	var l: float = k.head
	var line := Color(k.line)
	var scale := Color(k.scale)
	var belly := Color(k.belly)
	var beak := Color(k.beak)
	m.glow = Figure.FACE
	m.surf(14, 11, func(u: float, v: float) -> Vector3:
		var along := lerpf(-0.20, 1.0, clampf((v * 11.0 - 1.0) / 8.0, 0.0, 1.0))
		var p: Vector3 = t._face(k, along, (u - 0.5) * 360.0)
		var mid: float = (t._face(k, along, 0.0).y + t._face(k, along, 180.0).y) * 0.5
		if v > 0.86:
			var f: float = 0.72 if v < 0.95 else 0.02
			p = Vector3(p.x * f, mid + (p.y - mid) * f, p.z + l * (0.045 if v < 0.95 else 0.062))
		elif v < 0.04:
			p = Vector3(p.x * 0.02, mid, p.z)
		return at + p, func(u: float, v: float, _p: Vector3) -> Color:
			var up := Figure.up_of(u)
			return belly.lerp(line, smoothstep(-0.65, -0.25, up)).lerp(beak, smoothstep(0.74, 0.84, v)), true)
	for each: Array in [[0.505, 0.655, -23, 23], [0.255, 0.485, -31, 31], [0.02, 0.235, 3, 40], [0.27, 0.43, 37, 58], [0.02, 0.235, 45, 74], [0.02, 0.26, 79, 104], [0.24, 0.36, 96, 112], [0.675, 0.86, 3, 40]]:
		for s: float in [-1.0, 1.0]:
			if each[2] < 0 and s < 0.0:
				continue
			t._lay(m, 2, 2, func(u: float, v: float) -> Vector3:
				return at + t._face(k, lerpf(each[0], each[1], v), lerpf(each[2], each[3], u) * s, 0.0016 + 0.0010 * float(u == 0.5)), func(u: float, v: float, _p: Vector3) -> Color: return scale.lightened(0.05).darkened(0.14 if u != 0.5 or v != 0.5 else 0.0), at + Vector3(0, 0, l * 0.4))
	# The mouth is level on one side and goes up at the corner on the other, and has done for years.
	var ink := scale.darkened(0.58)
	for s: float in [-1.0, 1.0]:
		var up := 15.0 if s > 0.0 else -3.0
		var path := []
		for q: Vector2 in [Vector2(0.48, LIP - 6.0 - up), Vector2(0.60, LIP + 2.0 - up * 0.45), Vector2(0.76, LIP + 5.0), Vector2(0.90, LIP + 2.0), Vector2(1.0, LIP - 4.0)]:
			path.append(at + t._face(k, q.x, q.y * s, 0.0008))
		path.append(at + t._face(k, 1.0, 180.0) * Vector3(0, 0.22, 1) + Vector3(0, 0, l * 0.053))
		m.tube(path, [0.0010, 0.0024, 0.0028, 0.0028, 0.0027, 0.0026], ink, 4, 9)
		m.ball(at + t._face(k, 1.0, 26.0 * s) + Vector3(0, -0.002, l * 0.032), Vector3(0.0040, 0.0036, 0.0034), Figure.DARK, 5, 3)
	# Under it the lower beak, on a hinge, with the dark of the mouth above.
	m.ball(at + Vector3(0, -0.030, l * 0.86), Vector3(0.026, 0.010, 0.034), Color("4a2024"), 8, 4)
	a.joint("jaw", at + Vector3(0, -0.030, l * 0.50), "head")
	a.loft([at + Vector3(0, -0.034, l * 0.56), at + Vector3(0, -0.0335, l * 0.82), at + Vector3(0, -0.0270, l * 0.995)], [Vector3(0.046, 0.004, 0.021), Vector3(0.036, 0.004, 0.017), Vector3(0.019, 0.004, 0.011)],
			func(_u: float, v: float, _p: Vector3) -> Color: return belly.lerp(beak, smoothstep(0.35, 0.7, v)), 9, 4)
	a.on("head")
	# Eyes that have seen it before: two folds under each, and lids that hang.
	var eye: Vector3 = at + t._face(k, 0.625, 58.0, -0.012)
	var fold := scale.lerp(line, 0.55)
	for s: float in [-1.0, 1.0]:
		var on := Basis(Vector3.UP, float(ABOUT.face.yaw) * s)
		for i in 2:
			var r := 0.0315 + 0.0070 * i
			var path := []
			for j in 6:
				var turn := lerpf(-2.55, -0.60, j / 5.0)
				path.append(Vector3(eye.x * s, eye.y, eye.z) + on * Vector3(cos(turn) * r, sin(turn) * r, 0.012 - 0.010 * i))
			m.tube(path, [0.0010, 0.0034, 0.0042, 0.0042, 0.0034, 0.0010], fold.darkened(0.10 + 0.08 * i), 4, 6)
	m.glow = 0.0
	Face.eyes(a, eye, 0.0270, {"lid": scale.lerp(line, 0.50), "iris": Color("74603a"), "white": Color("ece0c2"), "yaw": ABOUT.face.yaw, "pupil": 0.62})


# --- Moving -------------------------------------------------------------------------------------------------------


static func act(a: Animal, what: String, t: float) -> void:
	var k := _kind()
	if what in WET:
		a.set_meta("wet", true)
	elif what not in ["gentle", "wary", "nod"]:
		a.set_meta("wet", false)
	var wet: bool = a.get_meta("wet", false)
	match what:
		"go", "run", "haul":  # A heave, and then a good long stop before the next.
			var strides := a.way / float(ABOUT.stride) if what != "haul" else t * 0.42
			var beat := floorf(strides) + minf(1.0, fposmod(strides, 1.0) * 1.35)
			k._ashore(a)
			k._heave(a, beat, true)
			if what == "haul":
				a.tilt("body", Vector3(-0.05, 0, 0))
				a.tilt("neck", Vector3(-0.08, 0, 0))
		"swim":  # Three slow strokes and a long glide.
			var glide := Animal.during(fposmod(a.clock * 0.09, 1.0), 0.45, 0.95, 0.12)
			k._wings(a, 0.9, 0.30, glide)
			a.tilt("body", Vector3(clampf(-a.climb * 0.6, -0.45, 0.45), 0, 0))
			a.glance("neck", 0.16, 5.0, 0.05)
		"raise":  # Up comes the head, and she looks at you for as long as she likes.
			var up := smoothstep(0.0, 1.8, t)
			_lie(a, wet)
			_lift(a, up)
			a.watch("head", 0.55 * up, 0.7)
			a.lids = 0.9 * Animal.during(fposmod(t, 6.0), 3.6, 4.8, 0.45)
		"nod":  # Once. It has been thought about.
			var s := fposmod(t, 4.4)
			_lie(a, wet)
			_lift(a, 0.55)
			a.watch("head", 0.35, 0.6)
			a.tilt("head", Vector3(0.30 * Animal.during(s, 0.7, 2.1, 0.55), 0, 0))
			a.lids = Animal.during(s, 0.9, 2.2, 0.4)
		"nest":  # The hind flippers take it in turns to lift out the sand, and the front of her keeps still.
			k._ashore(a)
			k._settle(a)
			var beat := t * 0.30
			for s: float in [-1.0, 1.0]:
				var on := fposmod(beat + (0.0 if s < 0.0 else 0.5), 1.0)
				var in_ := Animal.during(on, 0.02, 0.26, 0.08)
				var out := Animal.during(on, 0.24, 0.46, 0.07)
				a.tilt("leg_l" if s < 0.0 else "leg_r", Vector3(0.30 * out, -s * 0.55 * in_ + s * 0.40 * out, s * (0.30 * out - 0.06 * in_)))
				a.slide("leg_l" if s < 0.0 else "leg_r", Vector3(0, 0.012 * out, 0))
				a.tilt("body", Vector3(0, 0, s * 0.030 * in_))
			a.slide("body", Vector3(0, 0.008, 0))
			a.breathe("body", 0.010, 0.25)
			a.tilt("neck", Vector3(-0.08, 0, 0))
			a.lids = 0.25
		"gentle":  # Looks, shuts her eyes slowly, opens them again.
			var up := Animal.during(t, 0.0, 3.8, 1.0)
			_lie(a, wet)
			_lift(a, 0.7 * up)
			a.tilt("head", Vector3(0, 0.10 * up, 0.10 * up))
			a.lids = Animal.during(t, 1.5, 3.0, 0.5)
		"wary":  # Nothing much. She has only stopped.
			_lie(a, wet)
			a.tilt("neck", Vector3(-0.10, 0, 0))
			a.watch("head", 0.35, 0.5)
		"habit", "sleep":
			k.act(a, what, t)
		_:
			_lie(a, false)
			var sigh := Animal.during(fposmod(a.clock, 11.0), 7.0, 10.0, 1.0)
			a.tilt("neck", Vector3(-0.10 - 0.12 * sigh, 0, 0))
			a.glance("head", 0.20, 5.5, 0.04)
			a.watch("head", 0.35 * a.ease_, 0.5)


static func _lie(a: Animal, wet: bool) -> void:
	var k := _kind()
	if wet:
		k._wings(a, 0.35, 0.25, 0.7)
	else:
		k._ashore(a)
		k._settle(a)
		a.breathe("body", 0.010, 0.18)


## Head up and out.
static func _lift(a: Animal, up: float) -> void:
	a.tilt("neck", Vector3(-0.64 * up, 0, 0))
	a.slide("neck", Vector3(0, 0.022, 0.024) * up)
	a.tilt("head", Vector3(0.60 * up, 0, 0))
