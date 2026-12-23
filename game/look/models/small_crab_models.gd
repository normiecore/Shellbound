class_name SmallCrabModels
extends RefCounted
## The small crabs you collect. One body and a dozen shells, put together from the table below, so a new kind is one more
## line. Each is drawn facing +z at the size of a fully grown one, and its age makes it smaller. A crab is a single mesh
## when nothing special is happening, and can be had as its shell and its body apart for coming out and going in.

const SIZE := {"little": 0.62, "grown": 0.84, "grand": 1.06}
const LEAN := -0.42  ## Shells sit back a little, so the face is clear of them.

## shape, how high the eyes stand, body colour, then three glazes of [main, second], and the pattern the second makes.
const KINDS := {
	"biscuit": ["round", 0.0, "e59a63", [["e3c48d", "b07a45"], ["f0dcae", "c98a4a"], ["cf9a5c", "8a5431"]], "crumbs"],
	"pebble": ["round", -0.05, "d98d6c", [["8e939c", "f4f0e6"], ["6d7482", "e9dfc8"], ["b3a99b", "fbf6ec"]], "band"],
	"dapple": ["round", 0.0, "d98a5e", [["f6e9cb", "8a5636"], ["f3dcc0", "b9573f"], ["e9ead6", "4f6a5a"]], "spots"],
	"button": ["flat", 0.05, "d9705a", [["e9584a", "fff1d6"], ["3f86a8", "fbf3e2"], ["efb23f", "7a4a30"]], "dimples"],
	"reed": ["tall", 0.10, "b98f56", [["7d8a4b", "4f5a34"], ["9a7f48", "5f4a2c"], ["5f8a6a", "34553f"]], "bands"],
	"mudpie": ["round", -0.02, "c08a62", [["5b4236", "8f6b4e"], ["47423e", "9a7a5a"], ["70503a", "b08a62"]], "splash"],
	"moss": ["round", 0.02, "d9a05c", [["86ab55", "4f7d3e"], ["6f9f78", "39664b"], ["a5b052", "66772f"]], "swirl"],
	"straw": ["tall", 0.04, "cf8b4e", [["ecd07c", "c49a45"], ["f1ddA0", "b98a4e"], ["dcb865", "95692f"]], "lines"],
	"barnacle": ["round", 0.0, "b0705c", [["9aa39f", "e6dfcc"], ["7c8a94", "f0e6d2"], ["a8978a", "efe3cf"]], "passengers"],
	"teacup": ["cup", 0.06, "e08466", [["fbf5e8", "3f6fb0"], ["fbf5e8", "c9543f"], ["fbf5e8", "4f8f6a"]], "bands"],
	"berry": ["round", 0.0, "eaa07c", [["c2386b", "e87a9c"], ["8d3473", "c66aa6"], ["d6455a", "f29a8c"]], "leaf"],
	"bottle": ["bottle", 0.04, "e2936a", [["8ed0bf", "d8f3e6"], ["8fb9dc", "dcecf7"], ["c5cf86", "f0f3cc"]], "glass"],
	"thimble": ["thimble", 0.12, "e59a80", [["c3c9d2", "7e8794"], ["dcbf83", "96743c"], ["cfa79a", "8a5a50"]], "pits"],
	"fernlet": ["fern", 0.04, "c99058", [["79b04c", "bfdc7c"], ["4f9a72", "a6dcae"], ["a5a545", "e3dc86"]], "plain"],
	"thistle": ["spiky", 0.0, "a48fc4", [["7a57a8", "d9b6ec"], ["a14f93", "f2bcd9"], ["4f62a8", "b9ccf0"]], "plain"],
	"bell": ["bell", 0.06, "d08a60", [["b98a3e", "f0cf7c"], ["8f7a52", "d8c48c"], ["5f8f7c", "b4d8b8"]], "bands"],
	"garden": ["garden", 0.02, "d99a68", [["82b356", "ead9a8"], ["6ba56c", "e6cfa8"], ["9ab84f", "d8c0a0"]], "flowers"],
	"ember": ["round", 0.0, "7a4038", [["2a2328", "ff8a2a"], ["33222a", "ff6a3a"], ["23272c", "ffb63a"]], "cracks"],
	"frost": ["round", 0.02, "8fb6d2", [["cfe6f2", "8fc0de"], ["dcdff2", "a4a8dc"], ["cdeee6", "84c8bc"]], "crackle"],
	"musicbox": ["drum", 0.06, "cf8f6a", [["d3a13f", "f7dc92"], ["c98a6a", "f3cbb0"], ["a9adb5", "eceef2"]], "pins"],
	"moonmilk": ["tall", 0.06, "f0cfc8", [["f7f1ee", "d9dcf0"], ["f3ecf4", "e4c8dc"], ["eef4f0", "c4e0dc"]], "moon"],
	"stargazer": ["round", 0.08, "7f86c4", [["1f2c66", "ffe9a8"], ["3a2360", "ffd9ec"], ["16454f", "d9fff0"]], "stars"],
	"lantern_keeper": ["tower", 0.06, "d9785a", [["f7f0e2", "c9473a"], ["f7f0e2", "3a6a9a"], ["f4e6c4", "3f5a50"]], "bands"],
	"little_giant": ["terraces", 0.08, "e0825a", [["d99a78", "8fb161"], ["c98a8a", "9ab85a"], ["cfa86a", "6fa06a"]], "plain"],
}

static var _made := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size_of(age: String) -> float:
	return SIZE.get(age, SIZE.little)


## `part` is all, shell or body. `flower` is what blooms on a garden crab.
static func get_mesh(kind: String, age := "little", shell := "", glaze := 0, part := "all", flower := Color("f3a0b4")) -> ArrayMesh:
	var key := "%s %s %s %d %s %s" % [kind, age, shell if age == "grand" else "", glaze, part, flower.to_html() if kind == "garden" and part != "body" else ""]
	if not _made.has(key):
		var m := MeshKit.new(hash(kind) % 1000)
		m.usual = "spiral_shell"
		var look: Array = KINDS[kind]
		if part != "shell":
			_body(m, look, age)
		if part != "body":
			var from := m.points.size()
			_shell(m, look, kind, shell if age == "grand" else "", glaze, flower)
			_shade(m, from, 0.10)
		# These carry their own soft light, worked out below, so the tool that improves the other models leaves them alone.
		var seen: Variant = MeshKit.seen
		MeshKit.seen = null
		_made[key] = m.mesh()
		MeshKit.seen = seen
	return _made[key]


## How open each point is to the sky: less near the ground and where the shell overhangs.
static func _shade(m: MeshKit, from: int, low: float) -> void:
	for i in range(from, m.points.size()):
		var p := m.points[i]
		m.colors[i].a = lerpf(0.52, 1.0, smoothstep(low, low + 0.30, p.y)) * lerpf(0.86, 1.0, smoothstep(-0.6, 0.5, m.normals[i].y))


# --- The body -----------------------------------------------------------------------------------------------------


static func _body(m: MeshKit, look: Array, age: String) -> void:
	var skin := Color(look[2])
	var pale := skin.lerp(Color("fff0dc"), 0.62)
	var young := {"little": 1.22, "grown": 1.08, "grand": 1.0}.get(age, 1.0) as float  # Little ones are mostly eyes.
	m.glow = -2.5  # Skin has no clay specks on it.
	m.ball(Vector3(0, 0.17, 0.15), Vector3(0.20, 0.125, 0.19), func(_u: float, _v: float, p: Vector3) -> Color:
		return pale.lerp(skin, smoothstep(0.08, 0.20, p.y)), 11, 6)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			m.tube([Vector3(s * 0.14, 0.16, 0.10 - i * 0.12), Vector3(s * 0.31, 0.21, 0.13 - i * 0.21), Vector3(s * 0.38, 0.0, 0.17 - i * 0.27)],
					[0.050, 0.044, 0.022], skin.darkened(0.10), 5, 2)
		# Claws, the right one bigger, as on real hermit crabs.
		var big := 1.18 if s > 0.0 else 0.92
		m.tube([Vector3(s * 0.13, 0.16, 0.24), Vector3(s * 0.20, 0.14, 0.33)], [0.045, 0.045], skin.darkened(0.06), 5, 1)
		m.ball(Vector3(s * 0.205, 0.145, 0.375), Vector3(0.080, 0.066, 0.092) * big, func(_u: float, _v: float, p: Vector3) -> Color:
			return skin.lerp(pale, smoothstep(0.36, 0.46, p.z)), 8, 5)
		# Two fingers, a little open.
		for f: Array in [[0.045, 0.030, 0.10], [-0.045, -0.012, 0.085]]:
			m.tube([Vector3(s * (0.205 + f[0]), 0.150 + f[1], 0.425), Vector3(s * (0.205 + f[0] * 0.95), 0.155 + f[1], 0.425 + f[2] * 0.6 * big), Vector3(s * (0.205 + f[0] * 0.1), 0.155 + f[1], 0.425 + f[2] * big)],
					[0.036 * big, 0.028 * big, 0.006], pale, 4, 2)
	_shade(m, 0, 0.0)
	var face := m.points.size()
	m.glow = -2.62  # Keeps the face out of deep shade, as on Nipper and on people.
	var up: float = 0.40 + look[1]
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.070, 0.24, 0.24), Vector3(s * 0.092, up - 0.03, 0.285)], [0.026, 0.024], skin, 5, 1)
		m.ball(Vector3(s * 0.096, up, 0.29), 0.070 * young, Color("fdf8ec"), 8, 6)
		m.ball(Vector3(s * 0.091, up + 0.003, 0.29 + 0.044 * young), Vector3(0.040, 0.048, 0.034) * young, Color("2b2430"), 7, 4)
		m.ball(Vector3(s * 0.091 - 0.014, up + 0.022 * young, 0.29 + 0.074 * young), 0.012 * young, Color(1.3, 1.3, 1.25), 4, 3)
	m.glow = 0.0
	for i in range(face, m.points.size()):
		m.colors[i].a = 1.0


# --- The shells ---------------------------------------------------------------------------------------------------


## A turned shape, from its tip down to its rim. `outline` is [radius, height] pairs. `rough` changes the radius by (u, v).
static func _turn(m: MeshKit, outline: Array, nu: int, nv: int, color: Callable, rough := Callable()) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var x := v * (outline.size() - 1)
		var i := mini(int(x), outline.size() - 2)
		var r := lerpf(outline[i][0], outline[i + 1][0], x - i)
		var y := lerpf(outline[i][1], outline[i + 1][1], x - i)
		if rough.is_valid():
			r *= rough.call(u, v)
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), color, true)


## Points along a smooth dome of this width and height, a little narrower at the rim.
static func _dome(r: float, h: float, n := 9, tuck := 0.86) -> Array:
	var out := []
	for i in n + 1:
		var a := float(i) / n * 2.05
		out.append([maxf(0.0, r * sin(a) * (1.0 if a < PI * 0.5 else lerpf(1.0, tuck, (a - PI * 0.5) / 0.48))), h * (0.32 + 0.68 * cos(a)) if a < PI * 0.5 else h * (0.32 + 0.62 * cos(a))])
	return out


## Where a point of a turned shape is: `u` round it, `v` down it.
static func _on(outline: Array, u: float, v: float) -> Vector3:
	var x := v * (outline.size() - 1)
	var i := mini(int(x), outline.size() - 2)
	var r := lerpf(outline[i][0], outline[i + 1][0], x - i)
	return Vector3(cos(u * TAU) * r, lerpf(outline[i][1], outline[i + 1][1], x - i), sin(u * TAU) * r)


## Small round marks sunk into the surface.
static func _dots(m: MeshKit, outline: Array, at: Array, size: float, color: Color, deep := 0.35, sides := 6) -> void:
	for p: Array in at:
		var here := _on(outline, p[0], p[1])
		var out := Vector3(here.x, maxf(0.0, here.y - outline[0][1] * 0.25), here.z).normalized()
		var was := m.xf
		m.xf = was * Transform3D(Basis(Quaternion(Vector3.UP, out)), here)
		m.ball(Vector3.ZERO, Vector3(size, size * deep, size) * (p[2] if p.size() > 2 else 1.0), color, sides, 3)
		m.xf = was


static func _shell(m: MeshKit, look: Array, kind: String, form: String, glaze: int, flower: Color) -> void:
	var main := Color(look[3][glaze % 3][0])
	var second := Color(look[3][glaze % 3][1])
	var pattern: String = look[4]
	var gold := Color("e9bd58")
	var ribs := func(u: float, v: float) -> float:
		return 1.0 + (0.15 * (1.0 if roundi(u * 16.0) % 2 else -0.45)) * smoothstep(0.08, 0.35, v) if form == "ridged" else 1.0
	var tint := func(c: Color, u: float, v: float) -> Color:
		if form == "ridged":
			return c.lightened(0.18) if roundi(u * 16.0) % 2 else c.darkened(0.28)
		return c
	m.xf = Transform3D(Basis(Vector3.RIGHT, LEAN), Vector3(0, 0.13, -0.08))
	var outline := []
	match look[0]:
		"round":
			outline = _dome(0.30, 0.40)
			var twist := 1.0 if pattern in ["swirl", "splash", "plain", "leaf"] else 0.35
			_turn(m, outline, 16, 9, func(u: float, v: float, p: Vector3) -> Color:
				var c := main
				match pattern:
					"band": c = second if v > 0.40 and v < 0.68 else main
					"swirl": c = main.lerp(second, 0.5 + 0.5 * sin(u * TAU + v * 13.0))
					"splash": c = main.lerp(second, smoothstep(0.62, 0.95, v + 0.12 * sin(u * TAU * 3.0)))
					"cracks": c = main.lerp(Color("5a2a22"), 0.35 * maxf(0.0, sin(u * TAU * 2.0 + v * 7.0)))
					"crackle": c = main.lerp(second, 0.75 * float((roundi(u * 16.0) + roundi(v * 9.0) * 2) % 5 == 0))
					"leaf": c = main.lerp(second, smoothstep(0.35, 0.0, v) * 0.7)
					_: c = main.lerp(second, 0.16 * smoothstep(0.5, 1.0, v) + 0.05 * sin(p.x * 30.0))
				return tint.call(c, u, v),
				func(u: float, v: float) -> float: return ribs.call(u, v) * (1.0 + 0.05 * twist * sin(u * TAU + v * 13.0)))
			# The small curl at the top that says shell and not ball.
			m.ball(Vector3(0.03, outline[0][1] - 0.005, 0.0), Vector3(0.075, 0.060, 0.075), tint.call(main.lerp(second, 0.35), 0.03, 0.2), 8, 4)
		"flat":
			outline = _dome(0.34, 0.27, 7)
			_turn(m, outline, 16, 7, func(u: float, v: float, _p: Vector3) -> Color:
				return tint.call(second if v > 0.52 and v < 0.66 else main, u, v), ribs)
		"tall":
			outline = [[0.0, 0.62], [0.055, 0.56], [0.075, 0.50], [0.115, 0.46], [0.13, 0.38], [0.175, 0.34], [0.19, 0.25], [0.24, 0.20], [0.25, 0.08], [0.21, 0.0]]
			_turn(m, outline, 16, 9, func(u: float, v: float, _p: Vector3) -> Color:
				var c := main.lerp(second, float(roundi(v * 9.0) % 2) * (0.85 if pattern == "bands" else 0.35))
				if pattern == "lines":
					c = main.lerp(second, 0.8 * float(roundi(u * 16.0) % 4 == 0))
				return tint.call(c, u, v), ribs)
		"cup":
			outline = [[0.0, 0.40], [0.12, 0.40], [0.13, 0.36], [0.20, 0.31], [0.255, 0.23], [0.28, 0.14], [0.29, 0.06], [0.30, 0.0], [0.27, 0.01]]
			_turn(m, outline, 16, 8, func(u: float, v: float, _p: Vector3) -> Color:
				var row := roundi(v * 8.0)
				return tint.call(second if row == 6 or row == 2 or (row == 4 and roundi(u * 16.0) % 2) else main, u, v), ribs)
			m.tube([Vector3(-0.23, 0.27, -0.02), Vector3(-0.40, 0.27, -0.02), Vector3(-0.40, 0.10, -0.02), Vector3(-0.28, 0.07, -0.02)], [0.024, 0.026, 0.026, 0.024], main, 5, 6)
		"bottle":
			outline = [[0.0, 0.66], [0.085, 0.66], [0.090, 0.61], [0.060, 0.60], [0.062, 0.50], [0.17, 0.40], [0.22, 0.32], [0.225, 0.10], [0.21, 0.0]]
			_turn(m, outline, 16, 8, func(u: float, v: float, _p: Vector3) -> Color:
				# Lighter down one side and at the edges, as thick glass is.
				return tint.call(main.lerp(second, 0.25 + 0.6 * float(roundi(u * 16.0) % 8 in [2, 3]) + 0.15 * v), u, v), ribs)
		"bell":
			outline = [[0.0, 0.44], [0.10, 0.43], [0.155, 0.38], [0.175, 0.28], [0.19, 0.19], [0.22, 0.10], [0.29, 0.03], [0.31, 0.0], [0.28, 0.01]]
			_turn(m, outline, 16, 8, func(u: float, v: float, _p: Vector3) -> Color:
				return tint.call(second if roundi(v * 8.0) in [2, 5, 7] else main, u, v), ribs)
			m.tube([Vector3(-0.05, 0.43, 0), Vector3(-0.04, 0.51, 0), Vector3(0.04, 0.51, 0), Vector3(0.05, 0.43, 0)], [0.02, 0.02, 0.02, 0.02], second, 5, 5)
		"thimble":
			outline = [[0.0, 0.46], [0.10, 0.455], [0.155, 0.42], [0.175, 0.34], [0.19, 0.25], [0.20, 0.17], [0.215, 0.08], [0.24, 0.05], [0.24, 0.0]]
			_turn(m, outline, 16, 8, func(u: float, v: float, _p: Vector3) -> Color:
				var row := roundi(v * 8.0)
				return tint.call(main.lightened(0.18) if row >= 7 else (second if (row + roundi(u * 16.0)) % 2 and row > 0 else main), u, v), ribs)
		"spiky":
			outline = _dome(0.27, 0.37, 7)
			_turn(m, outline, 12, 7, func(u: float, v: float, _p: Vector3) -> Color: return tint.call(main.lerp(second, 0.25 * v), u, v))
			var thick := 0.045 if form == "ridged" else 0.034
			for i in 11:
				var here := _on(outline, i * 0.382, 0.14 + 0.052 * i)
				var out := (here - Vector3(0, 0.12, 0)).normalized()
				m.tube([here - out * 0.02, here + out * (0.13 if form == "" else 0.16)], [thick, 0.004], gold if form == "smooth" else second, 4, 1)
		"drum":
			# A brass drum lying across its back.
			m.xf = m.xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.24, 0.21, -0.01))
			outline = [[0.0, 0.48], [0.15, 0.48], [0.225, 0.47], [0.225, 0.43], [0.205, 0.42], [0.205, 0.06], [0.225, 0.05], [0.225, 0.01], [0.15, 0.0], [0.0, 0.0]]
			_turn(m, outline, 16, 9, func(u: float, v: float, _p: Vector3) -> Color:
				var row := roundi(v * 9.0)
				return tint.call(main, u, v) if row in [4, 5] else (gold if form == "smooth" and row in [2, 3, 6, 7] else (second if row in [2, 3, 6, 7] else main)),
				func(u: float, v: float) -> float: return ribs.call(u, v) if roundi(v * 9.0) in [4, 5] else 1.0)
		"tower":
			outline = [[0.0, 0.66], [0.075, 0.60], [0.115, 0.575], [0.085, 0.57], [0.085, 0.47], [0.13, 0.46], [0.135, 0.43], [0.165, 0.30], [0.20, 0.16], [0.24, 0.0]]
			_turn(m, outline, 16, 9, func(u: float, v: float, _p: Vector3) -> Color:
				var row := roundi(v * 9.0)
				return tint.call(second if row <= 2 or row in [6, 8] else (Color("fff0b8") if row in [3, 4] else main), u, v), ribs)
			m.glow = 1.0
			m.ball(Vector3(0, 0.52, 0), Vector3(0.092, 0.05, 0.092), Color("ffe7a0"), 8, 4)
			m.glow = 0.0
		"fern":
			outline = _dome(0.24, 0.24, 5)
			_turn(m, outline, 12, 5, func(u: float, v: float, _p: Vector3) -> Color: return tint.call(main.darkened(0.18), u, v))
			var coil := []
			var wide := []
			for i in 9:
				var a := i / 8.0 * TAU * 1.45 - 0.5
				var r := lerpf(0.21, 0.035, i / 8.0)
				coil.append(Vector3(0, 0.29 + sin(a) * r, -0.02 - cos(a) * r))
				wide.append(lerpf(0.085, 0.045, i / 8.0) * (1.25 if form == "ridged" and i % 2 else 1.0))
			m.tube(coil, wide, func(_u: float, v: float, _p: Vector3) -> Color: return main.lerp(gold if form == "smooth" else second, v), 7, 18)
		"garden":
			outline = _dome(0.31, 0.33)
			_turn(m, outline, 16, 9, func(u: float, v: float, _p: Vector3) -> Color:
				if v > 0.72:
					return tint.call(Color("a9744f"), u, v)
				# A path that winds from the rim to the top.
				return second if absf(wrapf(u - 0.25 - 0.10 * sin(v * 7.0), -0.5, 0.5)) < 0.04 else main, ribs)
			for i in 8 if form == "" else 12:
				var p := _on(outline, 0.40 + i * (0.70 / (8 if form == "" else 12)), 0.12 + 0.5 * fposmod(i * 0.618, 1.0))
				m.tuft(p, 2, 0.09, main.darkened(0.3), main.lightened(0.2), 0.018)
				m.ball(p + Vector3(0, 0.055, 0), Vector3(0.036, 0.026, 0.036), flower if i % 3 else flower.lightened(0.35), 5, 3)
		"terraces":
			outline = _dome(0.31, 0.36)
			_turn(m, outline, 16, 9, func(u: float, v: float, _p: Vector3) -> Color:
				return tint.call(main.lerp(Color("f3dfc4"), 0.7 * float(roundi(v * 9.0) % 2)), u, v), ribs)
			for t: Array in [[0.0, 0.265, 0.11, 0.21], [-0.02, 0.35, -0.03, 0.15], [0.0, 0.42, -0.12, 0.09]]:
				m.ball(Vector3(t[0], t[1], t[2]), Vector3(t[3], 0.032, t[3] * 0.8), second, 9, 4)
			# One small house with its window lit.
			m.box(Vector3(-0.02, 0.425, -0.02), Vector3(0.11, 0.10, 0.09), Color("f2e4c6"), Vector3.ZERO, 0.0)
			m.box(Vector3(-0.02, 0.49, -0.02), Vector3(0.14, 0.035, 0.12), Color("c9543f"), Vector3.ZERO, 0.0)
			m.glow = 1.0
			m.box(Vector3(-0.02, 0.428, 0.026), Vector3(0.045, 0.045, 0.01), Color("ffe2a0"), Vector3.ZERO, 0.0)
			m.glow = 0.0
	match pattern:
		"crumbs":
			_dots(m, outline, [[0.10, 0.30], [0.31, 0.42, 0.8], [0.52, 0.28, 0.9], [0.70, 0.45], [0.88, 0.36, 0.7], [0.20, 0.60, 0.9], [0.43, 0.62], [0.62, 0.62, 0.7]], 0.030, second, 0.8, 5)
		"spots":
			_dots(m, outline, [[0.08, 0.34], [0.30, 0.30, 0.8], [0.55, 0.38, 1.1], [0.80, 0.30, 0.9], [0.20, 0.58, 1.1], [0.42, 0.60, 0.7], [0.68, 0.60], [0.93, 0.56, 0.8]], 0.052, second, 0.22, 7)
		"dimples":
			_dots(m, outline, [[0.125, 0.22], [0.375, 0.22], [0.625, 0.22], [0.875, 0.22]], 0.040, second.darkened(0.55), 0.3, 7)
		"passengers":
			for p: Array in [[0.18, 0.34, 1.0], [0.42, 0.26, 0.8], [0.72, 0.40, 0.9]]:
				var here := _on(outline, p[0], p[1])
				var out := (here - Vector3(0, 0.12, 0)).normalized()
				m.tube([here - out * 0.01, here + out * 0.075 * p[2]], [0.058 * p[2], 0.034 * p[2]], second, 6, 1)
				m.ball(here + out * 0.078 * p[2], 0.022, Color("4a4550"), 5, 3)
		"leaf":
			for a: float in [0.4, 2.6]:
				m.blade(Vector3(0.03, outline[0][1] + 0.03, 0), Vector3(cos(a) * 0.13, 0.07, sin(a) * 0.13), 0.045, Color("4f8a45"), Color("9cc46a"), 0.2, 0.0)
		"pins":
			for i in 14:
				var here := _on(outline, i * 0.236, 0.42 + 0.17 * (i % 3) / 2.0)
				m.ball(Vector3(here.x, 0.09 + 0.30 * fposmod(i * 0.618, 1.0), here.z), 0.017, Color("fff3c8"), 4, 3)
		"stars":
			m.glow = 0.85
			# The Southern Cross with its pointers, and the three of Orion's belt.
			_dots(m, outline, [[0.20, 0.24, 1.2], [0.20, 0.50, 1.3], [0.13, 0.38], [0.27, 0.35, 1.1], [0.24, 0.43, 0.6], [0.05, 0.46], [0.02, 0.38, 0.9], [0.55, 0.34], [0.60, 0.38], [0.65, 0.42]], 0.019, second, 0.8, 4)
			m.glow = 0.0
		"cracks":
			m.glow = 1.0
			for line: Array in [[[0.05, 0.62], [0.12, 0.42], [0.08, 0.22]], [[0.30, 0.66], [0.26, 0.48], [0.35, 0.30], [0.30, 0.16]], [[0.62, 0.60], [0.68, 0.40], [0.62, 0.24]], [[0.86, 0.62], [0.82, 0.44], [0.90, 0.28]]]:
				m.tube(line.map(func(p: Array) -> Vector3: return _on(outline, p[0], p[1])), line.map(func(_p: Array) -> float: return 0.013), second, 4, line.size() * 2 - 2)
			m.glow = 0.0
		"moon":
			for i in m.extras.size():
				if m.points[i].z < 0.12 and m.extras[i].y == 0.0:
					m.extras[i].y = -0.42  # A little of the blue night glow.
	# Grown up: a gold rim and tip on a smooth one, and on a ridged one a crown of points.
	var rim_at := outline.size() - 1
	if form == "smooth":
		var ring := []
		for i in 13:
			ring.append(Vector3(cos(i / 12.0 * TAU) * outline[rim_at][0] * 1.03, outline[rim_at][1] + 0.012, sin(i / 12.0 * TAU) * outline[rim_at][0] * 1.03))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.026), gold, 5, 12)
		if look[0] in ["round", "tall", "flat"]:
			m.ball(Vector3(0.0, outline[0][1] + (0.035 if look[0] != "tall" else 0.005), 0), 0.036, gold, 7, 5)
	elif form == "ridged" and not look[0] in ["spiky", "drum"]:
		for i in 8:
			var here := _on(outline, (i * 2 + 1) / 16.0, 0.62)
			var out := Vector3(here.x, 0.10, here.z).normalized()
			m.tube([here + out * 0.02, here + out * 0.105], [0.040, 0.006], main.lerp(second, 0.5).lightened(0.18), 4, 1)
	# The dark inside, seen under the rim when nobody is looking out of it.
	if look[0] != "drum":
		var rim: float = outline[-1][0] * 0.96
		m.surf(10, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * rim * v, 0.03, sin(u * TAU) * rim * v), Color("3a2a2c"), false, false)
	m.xf = Transform3D.IDENTITY
