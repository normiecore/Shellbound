extends RefCounted
## A dugong: a smooth heavy barrel of a body with no back fin, two short paddles, a tail like a dolphin's, and a wide bristly
## upper lip that turns straight down, for grazing. Its nostrils are on top of its nose and shut like valves.

const KINDS := [
	{"id": "brown", "name": "Grey-brown", "back": "82776e", "belly": "c3b5a6", "lip": "ae9f94", "bristle": "e6d8bd", "fold": "685c53"},
	{"id": "slate", "name": "Slate grey", "back": "65676a", "belly": "a9a9a6", "lip": "8f8c8a", "bristle": "dcd6c8", "fold": "4e5054"},
	{"id": "old", "name": "Old and scarred", "back": "a29a90", "belly": "d8cfc1", "lip": "c9b3a5", "bristle": "f1e8d4", "fold": "8a8279", "scar": "f4eee2"},
	{"id": "calf", "name": "Pinkish calf", "back": "c4aca1", "belly": "ead9cc", "lip": "cdb1a7", "bristle": "f4e8d6", "fold": "ab877b", "whole": 0.62, "round": 1.13, "face": 1.14},
]
const ABOUT := {"size": 1.7, "coat": "wet_skin", "speed": 0.5, "gait": "swim", "wave": 0.13, "beat": 0.34, "up_down": true, "swims": true, "hidden": ["nose"], "reach": 0.8}

## From the tail to the snout: z, middle height, half width, up, down, and how far the ring leans, its top forward.
const BODY := [
	[-0.790, 0.004, 0.046, 0.026, 0.026, 0.0], [-0.640, 0.006, 0.056, 0.062, 0.058, 0.0], [-0.420, 0.008, 0.112, 0.122, 0.112, 0.0], [-0.130, 0.004, 0.192, 0.186, 0.180, 0.0],
	[0.130, 0.0, 0.228, 0.208, 0.212, 0.0], [0.350, 0.0, 0.206, 0.184, 0.192, 0.0], [0.500, 0.004, 0.158, 0.146, 0.158, 0.0], [0.600, 0.006, 0.134, 0.130, 0.146, 0.012], [0.690, -0.014, 0.121, 0.106, 0.138, 0.036], [0.752, -0.062, 0.124, 0.078, 0.112, 0.064],
]
const SMOOTH := -2.52  ## For kit.glow: plain wet skin, without the clay specks that pots have.
const PATH := [Vector3(0, 0, 0.02), Vector3(0, 0, -0.24), Vector3(0, 0, -0.47), Vector3(0, 0, -0.68), Vector3(0, 0, -0.92)]


static func _row(v: float) -> Array:
	var x := clampf(v, 0.0, 1.0) * (BODY.size() - 1)
	var i := mini(int(x), BODY.size() - 2)
	var out := []
	for j in 6:
		var a: float = BODY[i][j]
		var b: float = BODY[i + 1][j]
		out.append(cubic_interpolate(a, b, BODY[i - 1][j] if i > 0 else a * 2.0 - b, BODY[i + 2][j] if i + 2 < BODY.size() else b * 2.0 - a, x - i))
	return out


## A place on the skin. `angle` is degrees from the top of the back, + towards +x.
static func skin(k: Dictionary, v: float, angle: float, proud := 0.0) -> Vector3:
	var r := _row(v)
	var d := deg_to_rad(angle)
	var up := cos(d)
	var ahead := smoothstep(0.55, 0.80, v)
	var fat := lerpf(k.get("round", 1.0), k.get("face", 1.0), ahead)
	return Vector3(sin(d) * (float(r[2]) * fat + proud), float(r[1]) + up * (float(r[3] if up > 0.0 else r[4]) * fat + proud), float(r[0]) + up * float(r[5]))


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var back := Color(k.back)
	var belly := Color(k.belly)
	var lip := Color(k.lip)
	var fold := Color(k.fold)
	var m := a.kit
	m.glow = SMOOTH
	a.joint("body", Vector3(0, 0, 0.10))
	a.bend("spine", PATH, "body")
	a.joint("head", Vector3(0, 0, 0.48), "body")
	var row := PackedInt32Array([a.names["body"], a.names["spine_1"], a.names["spine_2"], a.names["spine_3"], a.names["spine_4"]])
	var head := float(a.names["head"])
	var hang := func(p: Vector3) -> PackedVector2Array:
		if p.z > 0.30:
			var x := smoothstep(0.38, 0.60, p.z)
			return PackedVector2Array([Vector2(row[0], 1.0 - x), Vector2(head, x)])
		return Figure._along(Vector3(0, 0, p.z), PATH, row)
	a._from_here(hang)
	# One skin from tail to lip. The lip is a broad flat pad, looking down and forward.
	var rows := 25
	m.surf(18, rows, func(u: float, v: float) -> Vector3:
		var j := roundi(v * rows)
		var angle := (u - 0.5) * 360.0
		var p := skin(k, clampf((j - 1.0) / 20.0, 0.0, 1.0), angle)
		if j == 0 or j > 21:
			var r := _row(0.0 if j == 0 else 1.0)
			var f: float = 0.02 if j == 0 else [0.94, 0.78, 0.44, 0.02][j - 22]
			var out: float = 0.0 if j == 0 else [0.018, 0.030, 0.036, 0.036][j - 22]
			p = Vector3(p.x * f, float(r[1]) + (p.y - float(r[1])) * f - out * 0.45, float(r[0]) + (p.z - float(r[0])) * f + out)
		return p, func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var j := v * rows
		var c := belly.lerp(back, smoothstep(-0.62, 0.25, up + 0.10 * sin(p.z * 9.0)))
		if id == "old":  # Pale worn patches along the back.
			c = c.lerp(Color(k.scar), 0.65 * smoothstep(0.15, 0.75, sin(p.z * 13.0 + 1.0) * sin(p.x * 15.0 + 0.9)) * smoothstep(-0.1, 0.5, up))
		if j < 17.0:
			return c.darkened(0.05 * smoothstep(0.5, 1.0, up))
		c = c.lerp(fold, 0.30 * float(roundi(j) == 15))
		return c.lerp(lip, smoothstep(20.0, 22.0, j)), true)
	m.glow = Figure.FACE
	a.on("head")
	var face: float = k.get("face", 1.0)
	var pad := func(x: float, y: float, proud: float) -> Vector3:  # On the lip: x and y are -1 to 1.
		var r := _row(1.0)
		var tall: float = float(r[3] if y > 0.0 else r[4]) * face
		var bulge := sqrt(maxf(1.0 - x * x - y * y, 0.0))
		return Vector3(x * float(r[2]) * face, float(r[1]) + y * tall, float(r[0]) + y * float(r[5])) + Vector3(0, -0.45, 1) * (0.036 * minf(1.0, bulge * 1.35) + proud)
	# The groove down the middle of the lip, and stiff bristles either side.
	_strip(m, [pad.call(0.0, 0.55, 0.003), pad.call(0.0, 0.10, 0.003), pad.call(0.0, -0.40, 0.003)], [0.0025, 0.0055, 0.0030], lip.darkened(0.28))
	for s: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(0.22, 0.42), Vector2(0.45, 0.30), Vector2(0.67, 0.12), Vector2(0.24, 0.08), Vector2(0.48, -0.06), Vector2(0.76, -0.22), Vector2(0.26, -0.28), Vector2(0.54, -0.42)]:
			var at: Vector3 = pad.call(q.x * s, q.y, -0.002)
			m.tube([at, at + Vector3(s * 0.006 * q.x, -0.013, 0.017)], [0.0036, 0.0012], Color(k.bristle), 3, 1)
	# The mouth, a long line under the edge of the lip and back along the cheek, turned up at its end.
	for s: float in [-1.0, 1.0]:
		_strip(m, [skin(k, 1.0, 180, 0.002), skin(k, 0.985, 148 * s, 0.002), skin(k, 0.945, 122 * s, 0.0025), skin(k, 0.900, 108 * s, 0.0025), skin(k, 0.872, 100 * s, 0.002)], [0.0035, 0.0042, 0.0042, 0.0038, 0.0020], fold.darkened(0.25))
		# A shut nostril is a curved line. Open, it is a round hole.
		var hole := skin(k, 0.965, 24.0 * s)
		_strip(m, [hole + Vector3(-0.015, 0.0010, -0.007), hole + Vector3(0, 0.0035, 0.008), hole + Vector3(0.015, 0.0010, -0.007)], [0.0020, 0.0034, 0.0020], fold.darkened(0.35))
	a.joint("nose", skin(k, 0.965, 0.0, -0.01), "head")
	for s: float in [-1.0, 1.0]:
		var hole := skin(k, 0.965, 24.0 * s)
		m.ball(hole + Vector3(0, -0.002, 0), Vector3(0.0225, 0.0135, 0.0210), lip.lerp(back, 0.35), 9, 4)
		m.ball(hole + Vector3(0, 0.0045, 0.0085), Vector3(0.0150, 0.0110, 0.0140), Figure.DARK, 8, 4)
	a.on("head")
	# Small dark eyes in a ring of folds.
	var eye := skin(k, 0.840, 72.0, -0.012)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(eye.x * s, eye.y, eye.z), Vector3(0.0170, 0.0265, 0.0300), back.lerp(fold, 0.45), 9, 5)
	m.glow = SMOOTH
	a.eyes(eye + Vector3(0.0050, 0.0, 0.002), 0.0205, null, Vector3(0.90, 0.16, 0.42))
	# Folds round the neck.
	a._from_here(hang)
	for v: float in [0.690, 0.735]:
		_strip(m, range(13).map(func(i: int) -> Vector3: return skin(k, v + 0.003 * sin(i * 1.3), -120.0 + i * 20.0, 0.0008)), range(13).map(func(i: int) -> float: return 0.0034 - 0.0024 * pow(absf(i - 6.0) / 6.0, 3.0)), back.lerp(fold, 0.22), 12)
	if k.has("scar"):  # Pairs of lines, the way tusks leave them, and one old nick.
		for q: Array in [[0.44, 0.60, -8.0, 22.0], [0.455, 0.605, -18.0, 11.0], [0.30, 0.42, 46.0, 28.0], [0.315, 0.43, 57.0, 38.0], [0.30, 0.44, -28.0, -52.0], [0.565, 0.67, -50.0, -75.0], [0.60, 0.68, 40.0, 58.0]]:
			_strip(m, range(4).map(func(i: int) -> Vector3: return skin(k, lerpf(q[0], q[1], i / 3.0), lerpf(q[2], q[3], i / 3.0) + 3.0 * sin(i * 1.6), 0.0014)), [0.0016, 0.0060, 0.0052, 0.0014], Color(k.scar), 3)
	# Short round-ended paddles.
	var plump: float = k.get("round", 1.0)
	for s: float in [-1.0, 1.0]:
		a.joint("fin_l" if s < 0.0 else "fin_r", Vector3(0.150 * s * plump, -0.105, 0.410), "body")
		a.loft([Vector3(0.115 * s * plump, -0.085, 0.420), Vector3(0.205 * s * plump, -0.150, 0.375), Vector3(0.262 * s * plump, -0.200, 0.290), Vector3(0.285 * s * plump, -0.222, 0.215)], [Vector2(0.062, 0.036), Vector2(0.056, 0.024), Vector2(0.056, 0.017), Vector2(0.036, 0.010)],
				func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(back, smoothstep(-0.6, 0.0, -Figure.up_of(u) * s)).darkened(0.08 * v), 10, 7, Vector3(0, 0, 1), 1.0)
	# The tail: two points and a notch.
	a.on("spine_4")
	m.surf(10, 14, func(u: float, v: float) -> Vector3:
		var x := v * 2.0 - 1.0
		var w := absf(x)
		var front := -0.690 - 0.200 * pow(w, 1.5)
		var end := -0.848 - 0.050 * smoothstep(0.0, 0.16, w) + 0.022 * sin(w * PI) - 0.006 * w
		var c := (1.0 - cos(u * TAU)) * 0.5
		var thick := 0.022 * (1.0 - 0.80 * w) * sqrt(1.0 - w * w * 0.9)
		return Vector3(x * 0.285, 0.004 - 0.010 * w * w + sin(u * TAU) * thick * (1.25 - 0.6 * c), lerpf(front, minf(end, front - 0.004), c)), func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(back, smoothstep(-0.5, 0.2, sin(u * TAU))).darkened(0.05), true)


## A thin line laid on the skin.
static func _strip(m: MeshKit, path: Array, radii: Array, color: Color, segments := 5) -> void:
	m.tube(path, radii, color, 3, segments)


## Long slow strokes up and down, the body answering a little.
static func _swim(a: Animal, much: float, rate: float) -> void:
	a.ripple("spine", 0.62 * much, rate, 0.62, true, 0.42)
	a.tilt("body", Vector3(0.32 * much * sin(a.clock * TAU * rate + 0.5), 0, 0))
	a.tilt("head", Vector3(-0.25 * much * sin(a.clock * TAU * rate + 0.3), 0, 0))
	a.slide("body", Vector3(0, 0.10 * much * sin(a.clock * TAU * rate - 0.9), 0))
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0, s * 0.10, s * (0.02 + 0.06 * sin(a.clock * 0.9 + s))))


static func act(a: Animal, what: String, t: float) -> void:
	var k: Dictionary = KINDS[a.kind]
	a.swell("all", Vector3.ONE * float(k.get("whole", 1.0)))
	var quick := 1.25 if k.has("whole") else 1.0
	match what:
		"habit":  # Over on its back on the sand, a good wriggle from side to side, and on round again.
			var s := fposmod(t, 9.0)
			var turn := PI * (smoothstep(0.3, 2.6, s) + smoothstep(6.0, 8.4, s))
			var there := Animal.during(s, 1.8, 6.8, 0.8)
			var rub := sin(t * 3.6) * there
			_swim(a, 0.16 * (1.0 - 0.7 * there), 0.30)
			a.tilt("all", Vector3(0, 0, turn if turn < PI else turn - TAU))
			a.slide("all", Vector3(0.030 * rub, 0, 0))
			a.tilt("body", Vector3(0, 0.10 * rub, 0.10 * rub))
			a.tilt("head", Vector3(-0.10 * there, -0.20 * rub, 0))
			for i in range(1, 5):
				a.tilt("spine_%d" % i, Vector3(0.05 * there, -0.11 * sin(t * 3.6 - i * 0.7) * there, 0))
			for side: float in [-1.0, 1.0]:  # Its paddles out to steady it.
				a.tilt("fin_l" if side < 0.0 else "fin_r", Vector3(0, 0, side * (0.45 + 0.18 * sin(t * 3.6 + side)) * there))
		"gentle":  # Rises until its nose is out, opens two round nostrils, breathes, and has a look at you.
			var up := Animal.during(t, 0.0, 3.8, 0.9)
			var open := Animal.during(t, 0.8, 2.7, 0.35)
			_swim(a, 0.14 * (1.0 - 0.6 * up), 0.30)
			a.slide("all", Vector3(0, 0.10 * up, 0))
			a.tilt("body", Vector3(-0.30 * up, 0, 0))
			a.tilt("spine_1", Vector3(-0.16 * up, 0, 0))
			a.tilt("spine_2", Vector3(-0.14 * up, 0, 0))
			a.tilt("head", Vector3(-0.10 * up - 0.05 * open, 0.26 * Animal.during(t, 1.5, 3.6, 0.6), 0.10 * Animal.during(t, 1.5, 3.6, 0.6)))
			a.show_part("nose", open)
			a.breathe("body", 0.02 * open, 0.5)
		"sleep":  # Hangs level in the water with its eyes shut.
			a.shut = true
			_swim(a, 0.035, 0.12)
			a.tilt("head", Vector3(0.12, 0, 0))
			a.curl("spine", Vector3(-0.10, 0, 0))
		"wary":
			_swim(a, 0.06, 0.3)
			a.watch("head", 0.5, 0.35)
		"go", "run":
			var hard := 1.0 if what == "go" else 1.25
			_swim(a, 0.32 * hard, 0.42 * hard * quick)
			a.tilt("body", Vector3(clampf(-a.climb * 0.5, -0.4, 0.4), 0, 0))
		_:  # Two or three strokes and a long glide.
			var glide := Animal.during(fposmod(a.clock * 0.09, 1.0), 0.50, 0.95, 0.12)
			_swim(a, lerpf(0.24, 0.05, glide), 0.30 * quick)
			a.tilt("body", Vector3(clampf(-a.climb * 0.5, -0.4, 0.4), 0, 0.03 * sin(a.clock * 0.5)))
			a.glance("head", 0.18, 3.6, 0.05)
