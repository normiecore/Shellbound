extends RefCounted
## Sea turtles: a low shell of big plates, wide in front and drawn to a point behind, front flippers as long as wings, and a head
## too big to pull in. Drawn with its middle at y = 0, as it is in the sea. "swim" and "habit" are in the water. "rest", "go" and
## "sleep" lift it so that it lies on the sand at y = 0. "gentle" stays in whichever of the two it was in last.
## Greens and flatbacks heave with both flippers at once on land. Hawksbills and loggerheads go one side after the other.

const KINDS := [
	{"id": "green", "name": "Green", "shell": "6b6048", "streak": "a18c66", "dark": "463f33", "seam": "38352a", "scale": "554a3a", "line": "cdc098", "belly": "ece0bb", "beak": "b5a680",
		"long": 0.355, "wide": 0.280, "high": 0.108, "taper": 0.13, "point": 0.05, "head": 0.165, "broad": 0.056, "sides": 4, "brows": 1, "both": true},
	{"id": "hawksbill", "name": "Hawksbill", "shell": "8f6846", "streak": "cba677", "dark": "33231f", "seam": "33231e", "scale": "40332d", "line": "d9c898", "belly": "eadcae", "beak": "b3a27c",
		"long": 0.350, "wide": 0.262, "high": 0.106, "taper": 0.19, "point": 0.08, "head": 0.172, "broad": 0.048, "sides": 4, "brows": 2, "lap": 0.011, "saw": 0.085, "hook": 1.0},
	{"id": "loggerhead", "name": "Loggerhead", "shell": "7a5849", "streak": "967461", "dark": "5a4238", "seam": "bd9c78", "scale": "856a57", "line": "dcc08c", "belly": "ecdcb0", "beak": "ab9473",
		"long": 0.350, "wide": 0.262, "high": 0.122, "taper": 0.17, "point": 0.05, "head": 0.205, "broad": 0.082, "sides": 5, "brows": 2},
	{"id": "flatback", "name": "Flatback", "shell": "8b8874", "streak": "95917c", "dark": "817d6a", "seam": "6d6a5a", "scale": "8b8777", "line": "b9b89c", "belly": "f1e9cf", "beak": "cfc9ab",
		"long": 0.355, "wide": 0.300, "high": 0.066, "taper": 0.08, "point": 0.02, "head": 0.170, "broad": 0.062, "sides": 4, "brows": 1, "curl": 0.022, "both": true},
]
const ABOUT := {"size": 1.0, "coat": "scale", "speed": 0.24, "stride": 0.26, "gait": "swim", "swims": true, "reach": 0.5}
const RIM := -0.018  ## Height of the edge of the shell.
const BELLY := -0.086
const BACK := 0.045  ## The shell sits this far back.

## Half the width of the middle row of plates, going back. They are six-sided, so it goes in and out.
const MIDDLE := [[0.690, 0.40], [0.590, 0.31], [0.460, 0.165], [0.310, 0.30], [0.140, 0.165], [-0.030, 0.30], [-0.200, 0.155], [-0.360, 0.27], [-0.520, 0.125], [-0.640, 0.20], [-0.740, 0.30]]
const HEAD := [[-0.22, 0.66, 0.56, 0.56], [0.12, 0.92, 0.80, 0.74], [0.42, 1.0, 0.88, 0.80], [0.66, 0.84, 0.76, 0.70], [0.86, 0.56, 0.52, 0.52], [1.0, 0.30, 0.24, 0.34]]


## A place on the shell. x and z are on a round seen from above, 1 at the edge.
static func shell(k: Dictionary, x: float, z: float, up := 0.0) -> Vector3:
	var q := minf(Vector2(x, z).length(), 1.0)
	var turn := absf(atan2(x, z))
	var saw := 0.0
	if k.has("saw") and turn > 1.5:
		saw = float(k.saw) * smoothstep(0.86, 1.0, q) * fposmod(turn / PI * 12.0 - 0.001, 1.0) * smoothstep(1.5, 2.2, turn)
	var tip := 1.0 + saw + float(k.point) * smoothstep(-0.75, -1.0, z)
	var y := float(k.high) * (1.0 - pow(q, 2.5)) * (1.0 + 0.10 * z) + float(k.get("curl", 0.0)) * smoothstep(0.78, 1.0, q)
	return Vector3(x * (1.0 + saw) * float(k.wide) * (1.0 + float(k.taper) * z), RIM + y + up, z * tip * float(k.long) - BACK)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var seam := Color(k.seam)
	var belly := Color(k.belly)
	var scale := Color(k.scale)
	var line := Color(k.line)
	var tone := Color(k.shell)
	var m := a.kit
	a.joint("body", Vector3.ZERO)
	# The shell under its plates, which shows as the seams, and the pale belly.
	m.surf(24, 3, func(u: float, v: float) -> Vector3:
		var q := sin(v * PI * 0.5)
		return shell(k, sin(u * TAU) * q, cos(u * TAU) * q, -0.002), seam, true)
	m.surf(24, 3, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 3.0)
		var q: float = [1.0, 0.86, 0.66, 0.0][row]
		var p := shell(k, sin(u * TAU) * q, cos(u * TAU) * q)
		return Vector3(p.x, shell(k, sin(u * TAU), cos(u * TAU)).y - 0.002 if row == 0 else [0.0, -0.046, -0.080, BELLY][row], p.z), func(_u: float, v: float, _p: Vector3) -> Color: return belly.lerp(tone, 0.45 if v == 0.0 else 0.0), true)
	_plates(a, k)
	# Shoulders and neck, soft and creased, then the head.
	var l: float = k.head
	var b: float = k.broad
	var from := float(k.long) - BACK - 0.05
	var to := float(k.long) - BACK + 0.030
	a.joint("neck", Vector3(0, -0.030, from), "body")
	m.glow = Figure.FACE * 0.6
	a.loft([Vector3(0, -0.036, from - 0.09), Vector3(0, -0.034, from), Vector3(0, -0.022, to - 0.01), Vector3(0, -0.012, to + 0.045)], [Vector2(0.135, 0.038), Vector2(0.095, 0.042), Vector2(b * 1.02, b * 0.86), Vector2(b * 0.80, b * 0.66)],
			func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(scale.lerp(line, 0.30), smoothstep(-0.35, 0.10, Figure.up_of(u))).darkened(0.07 * absf(sin(v * 19.0))), 10, 5)
	a.joint("head", Vector3(0, -0.012, to), "neck")
	_head(a, k, Vector3(0, -0.006, to), l, b)
	# Flippers.
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var wide: float = k.wide
		var front := [Vector3(s * wide * 0.52, -0.040, 0.165), Vector3(s * (wide + 0.035), -0.040, 0.215), Vector3(s * (wide + 0.170), -0.052, 0.130), Vector3(s * (wide + 0.255), -0.064, -0.020), Vector3(s * (wide + 0.285), -0.072, -0.135)]
		a.bend("arm_" + side, [front[0], front[1].lerp(front[2], 0.35), front[4]], "body")
		_flipper(a, front, [Vector3(0, 0, 1), Vector3(s * 0.25, 0, 1), Vector3(s * 0.70, 0, 0.75), Vector3(s * 0.95, 0, 0.35), Vector3(s, 0, 0.25)], [0.062, 0.066, 0.064, 0.046, 0.012], [0.034, 0.028, 0.017, 0.011, 0.004], s, k, 9,
				[[0.27, 0.39], [0.41, 0.52], [0.54, 0.64], [0.66, 0.76], [0.78, 0.87], [0.89, 0.96]])
		a.joint("leg_" + side, Vector3(s * wide * 0.44, -0.046, -0.255), "body")
		var hind := [Vector3(s * wide * 0.36, -0.046, -0.215), Vector3(s * wide * 0.62, -0.052, -0.315), Vector3(s * wide * 0.80, -0.064, -0.400), Vector3(s * wide * 0.86, -0.072, -0.462)]
		_flipper(a, hind, [Vector3(s, 0, 0.6), Vector3(s, 0, 0.45), Vector3(s, 0, 0.30), Vector3(s, 0, 0.25)], [0.046, 0.044, 0.056, 0.022], [0.028, 0.020, 0.011, 0.004], s, k, 6, [[0.42, 0.62], [0.65, 0.82]])
	a.on("body")
	a.loft([Vector3(0, -0.050, -0.330), Vector3(0, -0.054, -0.400), Vector3(0, -0.062, -0.455 if id != "hawksbill" else -0.465)], [0.028, 0.018, 0.005], scale.lerp(belly, 0.4), 6, 3)


## Thirteen big plates, or fifteen on a loggerhead, and twelve small ones down each edge.
static func _plates(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	var id: String = k.id
	var tone := Color(k.shell)
	var streak := Color(k.streak)
	var dark := Color(k.dark)
	var lap: float = k.get("lap", 0.0)
	var smooth := id == "flatback"
	var gap := 0.011 if smooth else 0.017
	var strong: float = {"green": 0.75, "hawksbill": 1.0, "loggerhead": 0.55, "flatback": 0.25}[id]
	var paint := func(n: float, out: float, edge: bool) -> Color:  # Streaks that fan out from one corner of a plate.
		var x := _some(n)
		var c := tone.lerp(streak if x > 0.52 else dark, strong * (0.25 + 0.75 * out) * (absf(x - 0.52) * 1.1 + 0.45))
		return c.darkened(0.10 if edge else 0.0)
	for i in 5:
		var z0: float = MIDDLE[i * 2][0]
		var z1: float = MIDDLE[i * 2 + 2][0]
		var rows := 5 if lap > 0.0 else 4
		m.surf(6, rows, func(u: float, v: float) -> Vector3:
			var down := lap > 0.0 and v == 1.0
			var t := (minf(v * 5.0 / 4.0, 1.0) + (0.02 if down else 0.0)) if lap > 0.0 else v
			var half: float = _middle_at(lerpf(z0, z1, t)) - gap
			var x := (u * 2.0 - 1.0) * half
			var top := sqrt(0.815 * 0.815 - x * x) if i == 0 else z0 - gap
			var end := -sqrt(0.815 * 0.815 - x * x) if i == 4 else z1 + gap * (1.0 if lap == 0.0 else -1.2)
			if lap > 0.0 and i < 4:  # The back edge comes to a blunt point.
				end -= 0.06 * (1.0 - absf(u * 2.0 - 1.0))
			return shell(k, x, lerpf(top, end, t), 0.002 + (0.0 if down else lap * t)), func(u: float, v: float, _p: Vector3) -> Color:
				return paint.call(i * 13.0 + roundf(u * 6.0) * 1.7, v, u in [0.0, 1.0] or v in [0.0, 1.0]), false, false)
	var five: bool = k.sides == 5
	var kinks := [[0, 1], [1, 2, 3], [3, 4, 5], [5, 6, 7], [7, 8, 9, 10]] if five else [[0, 1, 2, 3], [3, 4, 5], [5, 6, 7], [7, 8, 9, 10]]
	var turns := [0.52, 0.84, 1.20, 1.66, 2.14, 2.74] if five else [0.52, 1.07, 1.60, 2.12, 2.74]
	for s: float in [-1.0, 1.0]:
		for i in kinks.size():
			var list: Array = kinks[i]
			var n := list.size() - 1
			var nv := n * 2 if n > 1 else 3
			var share := 0.014 / (float(turns[i + 1]) - float(turns[i])) * (1.0 if not smooth else 0.7)
			m.surf(4, nv, func(u: float, v: float) -> Vector3:
				var t := lerpf(share, 1.0 - share, v) if lap == 0.0 else lerpf(share, 1.0 + share, v)
				var at := clampf(t, 0.0, 1.0) * n
				var j := mini(int(at), n - 1)
				var z := lerpf(MIDDLE[list[j]][0], MIDDLE[list[j + 1]][0], at - j)
				var turn := lerpf(turns[i], turns[i + 1], t)
				var inner := Vector2(_middle_at(z) + gap, z)
				var outer := Vector2(sin(turn), cos(turn)) * (0.815 if lap == 0.0 else 0.84)
				var p := inner.lerp(outer, u)
				if lap > 0.0 and v > 0.5:
					p.y -= 0.05 * sin(u * PI) * (v - 0.5) * 2.0
				return shell(k, p.x * s, p.y, 0.002 + lap * (v if v < 1.0 else 0.35)), func(u: float, v: float, _p: Vector3) -> Color:
					return paint.call(i * 17.0 + roundf(v * nv) * 2.3 + 5.0, u, u in [0.0, 1.0] or v in [0.0, 1.0]), false, false)
	for i in 24:
		var a1 := (i + 0.06) / 24.0 * TAU
		var a2 := (i + 0.94) / 24.0 * TAU
		m.surf(2, 1, func(u: float, v: float) -> Vector3:
			var turn := lerpf(a1, a2, u)
			var q := lerpf(0.850, 1.004, v)
			return shell(k, sin(turn) * q, cos(turn) * q, 0.0025), func(u: float, v: float, _p: Vector3) -> Color:
				if smooth:
					return tone.lightened(0.10 * v)
				return tone.lerp(dark if u == 0.5 else streak, strong * (0.35 + 0.45 * v)), false, false)


static func _middle_at(z: float) -> float:
	for i in MIDDLE.size() - 1:
		if z >= float(MIDDLE[i + 1][0]):
			return lerpf(MIDDLE[i + 1][1], MIDDLE[i][1], clampf((z - float(MIDDLE[i + 1][0])) / (float(MIDDLE[i][0]) - float(MIDDLE[i + 1][0])), 0.0, 1.0))
	return MIDDLE[-1][1]


static func _some(n: float) -> float:
	return fposmod(sin(n * 78.233 + 3.7) * 43758.5453, 1.0)


# --- The head -----------------------------------------------------------------------------------------------------


## A place on the head. `t` is 0 at the neck and 1 at the snout, `angle` is degrees from the top, + towards +x.
static func _face(k: Dictionary, t: float, angle: float, proud := 0.0) -> Vector3:
	var i := 0
	while i < HEAD.size() - 2 and t > float(HEAD[i + 1][0]):
		i += 1
	var x := (t - float(HEAD[i][0])) / (float(HEAD[i + 1][0]) - float(HEAD[i][0]))
	var r := []
	for j in range(1, 4):
		var p: float = HEAD[i][j]
		var q: float = HEAD[i + 1][j]
		r.append(cubic_interpolate(p, q, HEAD[i - 1][j] if i > 0 else p * 2.0 - q, HEAD[i + 2][j] if i + 2 < HEAD.size() else q * 2.0 - p, x))
	var b: float = k.broad
	var hook: float = k.get("hook", 0.0)
	var slim := 1.0 - 0.22 * hook * smoothstep(0.55, 0.9, t)
	var d := deg_to_rad(angle)
	var up := cos(d)
	return Vector3(sin(d) * (float(r[0]) * b * slim + proud), up * (float(r[1] if up > 0.0 else r[2]) * b * lerpf(1.0, 0.86, float(k.id == "loggerhead")) + proud) - hook * 0.20 * b * smoothstep(0.70, 1.0, t), t * float(k.head))


static func _head(a: Animal, k: Dictionary, at: Vector3, l: float, b: float) -> void:
	var m := a.kit
	var line := Color(k.line)
	var scale := Color(k.scale)
	var belly := Color(k.belly)
	var beak := Color(k.beak)
	m.glow = Figure.FACE
	m.surf(12, 11, func(u: float, v: float) -> Vector3:
		var t := lerpf(-0.20, 1.0, clampf((v * 11.0 - 1.0) / 8.0, 0.0, 1.0))
		var angle := (u - 0.5) * 360.0
		var p := _face(k, t, angle)
		var mid := (_face(k, t, 0).y + _face(k, t, 180).y) * 0.5
		if v > 0.86:  # The snout rounds off.
			var f: float = 0.72 if v < 0.95 else 0.02
			p = Vector3(p.x * f, mid + (p.y - mid) * f, p.z + l * (0.045 if v < 0.95 else 0.062))
		elif v < 0.04:
			p = Vector3(p.x * 0.02, mid, p.z)
		return at + p, func(u: float, v: float, _p: Vector3) -> Color:
			var up := Figure.up_of(u)
			return belly.lerp(line, smoothstep(-0.65, -0.25, up)).lerp(beak, smoothstep(0.74, 0.84, v)), true)
	# Its scales: big ones laid out on the crown, then the cheeks. One long pair between the eyes and nose, or two short ones.
	var list := [[0.505, 0.655, -23, 23], [0.255, 0.485, -31, 31], [0.02, 0.235, 3, 40], [0.45, 0.70, 28, 50], [0.27, 0.43, 37, 62], [0.02, 0.235, 45, 74], [0.28, 0.42, 67, 91], [0.02, 0.26, 79, 104], [0.30, 0.46, 96, 116]]
	list.append_array([[0.675, 0.86, 3, 44]] if k.brows == 1 else [[0.675, 0.765, 3, 46], [0.78, 0.875, 3, 46]])
	for each: Array in list:
		for s: float in [-1.0, 1.0]:
			if each[2] < 0 and s < 0.0:
				continue
			_lay(m, 2, 2, func(u: float, v: float) -> Vector3:
				return at + _face(k, lerpf(each[0], each[1], v), lerpf(each[2], each[3], u) * s, 0.0016 + 0.0010 * float(u == 0.5)), func(u: float, v: float, _p: Vector3) -> Color: return scale.lightened(0.05).darkened(0.14 if u != 0.5 or v != 0.5 else 0.0), at + Vector3(0, 0, l * 0.4))
	# Mouth and nostrils. A hawksbill's hooks over at the tip.
	var hook: float = k.get("hook", 0.0)
	for s: float in [-1.0, 1.0]:
		var path := []
		for q: Vector2 in [Vector2(0.52, 112), Vector2(0.70, 116), Vector2(0.88, 112), Vector2(1.0, 104)]:
			path.append(at + _face(k, q.x, q.y * s, 0.0004))
		path.append(at + _face(k, 1.0, 180, 0.0) * Vector3(0, 0.35 + 0.35 * hook, 1) + Vector3(0, 0, l * 0.047))
		m.tube(path, [0.0014, 0.0022, 0.0022, 0.0020, 0.0018], scale.darkened(0.45), 3, 6)
		m.ball(at + _face(k, 1.0, 26.0 * s, 0.0) + Vector3(0, -b * 0.03, l * 0.030), Vector3(0.0032, 0.0030, 0.0030), Figure.DARK, 5, 3)
	if hook > 0.0:
		var tip := at + _face(k, 1.0, 180) * Vector3(0, 0.5, 1)
		a.loft([tip + Vector3(0, 0.010, 0.0), tip + Vector3(0, 0.0, 0.011), tip + Vector3(0, -0.014, 0.014)], [0.011, 0.0085, 0.003], beak, 7, 3)
	# Heavy lids round a dark eye.
	var eye := at + _face(k, 0.585, 70.0, -0.0075)
	var size := 0.0155 if k.id != "loggerhead" else 0.0170
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(eye.x * s, eye.y, eye.z) + Vector3(-0.0010 * s, 0.0008, 0), Vector3(0.0125, 0.0190, 0.0215) * (size / 0.0155), scale.lerp(line, 0.45), 8, 4)
	m.glow = 0.0
	a.eyes(eye + Vector3(0.0005, 0, 0), size, Color("5d4836"), Vector3(0.90, 0.16, 0.42), 0.80)


# --- Flippers -----------------------------------------------------------------------------------------------------


static func _curve(list: Array, t: float) -> Variant:
	var x := clampf(t, 0.0, 1.0) * (list.size() - 1)
	var i := mini(int(x), list.size() - 2)
	var p: Variant = list[i]
	var q: Variant = list[i + 1]
	var before: Variant = list[i - 1] if i > 0 else p * 2.0 - q
	var after: Variant = list[i + 2] if i + 2 < list.size() else q * 2.0 - p
	if p is Vector3:
		return (p as Vector3).cubic_interpolate(q, before, after, x - i)
	return maxf(cubic_interpolate(p, q, before, after, x - i), 0.001)


## A flat blade with a thick front edge. `ahead` points to its front edge. `cuts` are where its big scales begin and end.
static func _flipper(a: Animal, path: Array, ahead: Array, wide: Array, thick: Array, s: float, k: Dictionary, rows: int, cuts: Array) -> void:
	var scale := Color(k.scale)
	var line := Color(k.line)
	var belly := Color(k.belly)
	var place := func(t: float, x: float, up: float, proud: float) -> Vector3:
		var c: Vector3 = _curve(path, t)
		var d: Vector3 = (_curve(ahead, t) as Vector3).normalized()
		var h: float = _curve(thick, t)
		return c + d * x * float(_curve(wide, t)) + Vector3(0, up * h * sqrt(maxf(1.0 - x * x, 0.0)) * (0.80 + 0.45 * x) + proud, 0)
	var skin := scale.lerp(line, 0.42)
	a.kit.surf(8, rows, func(u: float, v: float) -> Vector3:
		var end := 0.02 if v == 0.0 or v == 1.0 else 1.0
		var x := cos(u * TAU)
		var p: Vector3 = place.call(v, x, signf(sin(u * TAU)), 0.0)
		return (_curve(path, v) as Vector3).lerp(p, end), func(u: float, v: float, _p: Vector3) -> Color:
			return belly.lerp(line, 0.25).lerp(skin, smoothstep(-0.55, 0.10, sin(u * TAU))).lerp(scale, 0.35 * smoothstep(0.6, 1.0, v)), true)
	for cut: Array in cuts:
		for band: Array in [[0.50, 0.93], [-0.02, 0.44], [-0.55, -0.08]]:
			if band[0] < -0.5 and (cut[0] > 0.8 or cuts.size() < 3):
				continue
			var shift := 0.03 * float(band[0] < 0.4)  # So that the rows are not in step.
			_lay(a.kit, 2, 1, func(u: float, v: float) -> Vector3:
				return place.call(lerpf(cut[0], cut[1], v) - shift, lerpf(band[0], band[1], u), 1.0, 0.0032), scale.darkened(0.06 * _some(cut[0] * 31.0 + band[0])), _curve(path, cut[0]) + Vector3(0, -0.2, 0))
	if cuts.size() > 3:  # One claw on the front edge.
		var root: Vector3 = place.call(0.50, 0.97, 0.0, 0.0)
		var d: Vector3 = (_curve(ahead, 0.55) as Vector3).normalized()
		a.kit.tube([root, root + d * 0.017 + Vector3(s * 0.008, 0, 0)], [0.006, 0.0015], line.darkened(0.2), 4, 1)


## A small open sheet that faces away from `middle`.
static func _lay(m: MeshKit, nu: int, nv: int, shape: Callable, color: Variant, middle: Vector3) -> void:
	var from := m.points.size()
	var start := m.indices.size()
	m.surf(nu, nv, shape, color, false, false)
	var sum := 0.0
	for i in range(from, m.points.size()):
		sum += m.normals[i].dot(m.points[i] - middle)
	if sum >= 0.0:
		return
	for i in range(from, m.points.size()):
		m.normals[i] = -m.normals[i]
	for i in range(start, m.indices.size(), 3):
		var was := m.indices[i + 1]
		m.indices[i + 1] = m.indices[i + 2]
		m.indices[i + 2] = was


# --- Moving -------------------------------------------------------------------------------------------------------


## The front flippers beat together like wings: a strong slow stroke down and back, tips behind, and a quick turn up again.
static func _wings(a: Animal, much: float, rate: float, glide := 0.0) -> void:
	var t := a.clock * TAU * rate
	var up := lerpf(sin(t), 0.12, glide)
	var tip := lerpf(sin(t - 0.9), 0.0, glide)
	var twist := cos(t) * (1.0 - glide)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("arm_%s_1" % side, Vector3(0.34 * twist * much, s * (0.10 - 0.20 * up) * much, s * (0.10 + 0.62 * up * much)))
		a.tilt("arm_%s_2" % side, Vector3(0.10 * twist * much, s * 0.12 * much, s * (0.04 + 0.42 * tip * much)))
		a.tilt("leg_" + side, Vector3(0.10 + 0.05 * sin(a.clock * 1.1), s * (0.05 + 0.07 * sin(a.clock * 0.9 + s)), 0))
	a.slide("body", Vector3(0, -0.030 * up * much, 0))
	a.tilt("body", Vector3(0.05 * twist * much, 0, 0.03 * sin(a.clock * 0.7)))
	a.tilt("neck", Vector3(-0.05 * twist * much, 0, 0))


## Lying on the sand: belly down, flippers spread on it.
static func _ashore(a: Animal, k := 1.0) -> void:
	a.slide("all", Vector3(0, -BELLY * k, 0))


static func act(a: Animal, what: String, t: float) -> void:
	if what in ["swim", "habit"]:
		a.set_meta("wet", true)
	elif what != "gentle" and what != "wary":
		a.set_meta("wet", false)
	var wet: bool = a.get_meta("wet", false)
	match what:
		"go", "run":
			_ashore(a)
			_heave(a, a.way / float(ABOUT.stride), KINDS[a.kind].has("both"))
		"swim":
			var glide := Animal.during(fposmod(a.clock * 0.13, 1.0), 0.60, 0.95, 0.12)
			_wings(a, 1.0, 0.42, glide)
			a.tilt("body", Vector3(clampf(-a.climb * 0.6, -0.45, 0.45), 0, 0))
			a.glance("neck", 0.22, 3.4, 0.06)
		"habit":  # Rises with its nose up, breathes out and in, then tips and glides under. y = 0 is the top of the water.
			var s := fposmod(t, 9.0)
			var up := smoothstep(0.0, 2.2, s) * (1.0 - smoothstep(5.0, 7.0, s))
			var breath := Animal.during(s, 2.0, 4.9, 0.6)
			_wings(a, lerpf(0.80, 0.30, breath), 0.36, 0.6 * breath)
			a.slide("all", Vector3(0, lerpf(-0.36, -0.075, up) + 0.006 * sin(a.clock * 1.7) * up, 0))
			a.tilt("body", Vector3(-0.34 * Animal.during(s, 0.1, 2.8, 0.8) - 0.10 * breath + 0.36 * Animal.during(s, 4.6, 7.2, 0.9), 0, 0))
			a.tilt("neck", Vector3(-0.42 * breath + 0.20 * Animal.during(s, 4.6, 6.6, 0.7), 0, 0))
			a.tilt("head", Vector3(0.12 * breath - 0.10 * Animal.during(s, 2.5, 3.5, 0.4), 0, 0))
		"gentle":  # Raises its head, looks, shuts its eyes slowly, opens them, and lays its head down again.
			var k := Animal.during(t, 0.0, 3.7, 0.9)
			if wet:
				_wings(a, 0.35, 0.3, 0.7)
			else:
				_ashore(a)
				_settle(a)
				a.breathe("body", 0.010, 0.25)
			a.tilt("neck", Vector3(-0.34 * k, 0.10 * k, 0))
			a.slide("neck", Vector3(0, 0.012, 0.012) * k)
			a.tilt("head", Vector3(0.06 * k, 0.16 * k, 0.10 * k))
			var blink := Animal.during(t, 1.5, 2.9, 0.5)
			a.swell("eyes", Vector3(1.0, lerpf(1.0, 0.10, blink), 1.0))
		"sleep":
			a.shut = true
			_ashore(a)
			_settle(a)
			a.breathe("body", 0.014, 0.16)
			a.tilt("neck", Vector3(0.10, 0, 0))
			a.tilt("head", Vector3(-0.02, 0.05, 0))
		"wary":
			if wet:
				_wings(a, 0.5, 0.45, 0.4)
			else:
				_ashore(a)
				_settle(a)
			a.tilt("neck", Vector3(-0.10, 0, 0))
			a.watch("head", 0.4, 0.5)
		_:  # On the sand, getting its breath. Now and then a sigh, and a look about.
			_ashore(a)
			_settle(a)
			var sigh := Animal.during(fposmod(a.clock, 7.0), 4.4, 6.6, 0.7)
			a.breathe("body", 0.010, 0.22)
			a.tilt("neck", Vector3(-0.03 - 0.16 * sigh, 0, 0))
			a.glance("head", 0.26, 3.6, 0.05)
			a.watch("head", 0.25 * a.ease_, 0.5)


## Chin low and flippers drawn back a little, as it lies.
static func _settle(a: Animal) -> void:
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("arm_%s_1" % side, Vector3(0, s * 0.10, s * -0.012))
		a.tilt("arm_%s_2" % side, Vector3(0, s * 0.10, 0))


## Reach forward, dig in, haul, flop, and rest a moment. `k` counts heaves.
static func _heave(a: Animal, k: float, both: bool) -> void:
	var lift := 0.0
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var at := fposmod(k + (0.0 if both or s < 0.0 else 0.5), 1.0)
		var pull := at < 0.50
		var reach := lerpf(1.0, -1.0, smoothstep(0.0, 1.0, at / 0.50)) if pull else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (at - 0.58) / 0.40))
		var up := 0.0 if pull else sin(clampf((at - 0.55) / 0.43, 0.0, 1.0) * PI)
		var haul := sin(at / 0.50 * PI) if pull else 0.0
		lift += haul * 0.5
		a.tilt("arm_%s_1" % side, Vector3(0, s * (0.08 - 0.42 * reach), s * (0.26 * up - 0.10 * haul)))
		a.tilt("arm_%s_2" % side, Vector3(0, s * (0.06 - 0.22 * reach), s * (0.12 * up + 0.04 * haul)))
		a.tilt("leg_" + side, Vector3(0, -s * 0.22 * reach * (1.0 if both else -1.0), 0))
		if not both:
			a.tilt("body", Vector3(0, s * 0.055 * reach, -s * 0.035 * haul))
	a.slide("body", Vector3(0, 0.022 * lift, 0))
	a.tilt("body", Vector3(-0.075 * lift, 0, 0))
	a.tilt("neck", Vector3(-0.12 * lift - 0.02, 0, 0))
