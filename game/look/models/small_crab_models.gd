class_name SmallCrabModels
extends RefCounted
## The small crabs you collect. One body and a dozen shells, put together from the table below, so a new kind is one more
## line. Each is drawn facing +z at the size of a fully grown one, and its age makes it smaller. parts() gives what goes on
## the joints of a SmallCrabFigure, and get_mesh() the same standing still, for pictures.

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

## How each age is built, all before SIZE makes it bigger: a little one is mostly eyes under a small shell, a grand one has a
## claw to be proud of. Claws are the one at x below 0 and the one above.
const BUILD := {
	"little": {"eye": 0.102, "up": 0.415, "pupil": 0.72, "claws": [0.62, 0.70], "feeler": 0.55, "shell": 0.84, "head": 1.06, "wrist": 0.200, "turn": 0.30},
	"grown": {"eye": 0.084, "up": 0.440, "pupil": 0.66, "claws": [0.80, 1.00], "feeler": 0.95, "shell": 0.96, "head": 1.0, "wrist": 0.215, "turn": 0.42},
	"grand": {"eye": 0.074, "up": 0.465, "pupil": 0.62, "claws": [0.90, 1.36], "feeler": 1.45, "shell": 1.03, "head": 0.98, "wrist": 0.262, "turn": 0.62},
}
const SNAILS := ["biscuit", "pebble", "dapple", "button", "reed", "straw", "barnacle", "moonmilk"]  ## Whose shells were made by a snail, and have its ridges.
const NECK := Vector3(0, 0.17, 0.10)
const HEAD := Vector3(0, 0.180, 0.205)  ## The middle of the head, and how far it reaches each way.
const HEAD_HALF := Vector3(0.185, 0.130, 0.150)
const SEAT := Vector3(0, 0.185, -0.105)  ## The middle of the shell's rim, where it sits on the back.
const HIPS := [Vector3(0.11, 0.125, 0.10), Vector3(0.12, 0.125, 0.02), Vector3(0.11, 0.120, -0.05)]
const KNEES := [Vector3(0.30, 0.180, 0.185), Vector3(0.345, 0.155, 0.035), Vector3(0.325, 0.110, -0.115)]
const FEET := [Vector3(0.365, 0.0, 0.225), Vector3(0.430, 0.0, 0.035), Vector3(0.395, 0.0, -0.155)]
const LID_OPEN := 60.0  ## How far above straight ahead the edge of an open lid is, in degrees.
const LID_WIDE := 95.0  ## From the middle of a lid to its edge.
const KEEPS := {"button": "d9694a", "fern": "5f9a4c", "bead": "5fa3b5", "star": "f0c266", "petal": "e88fae", "pearl": "f6f0e6"}  ## What can stay on a shell.
const KEEP_AT := [[0.115, 0.40], [0.395, 0.46], [0.02, 0.56], [0.50, 0.60]]

static var _made := {}
static var _parts := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size_of(age: String) -> float:
	return SIZE.get(age, SIZE.little)


static func build_of(age: String) -> Dictionary:
	return BUILD.get(age, BUILD.little)


## The middle of an eye at rest. `s` is -1 or 1.
static func eye_at(kind: String, age: String, s: float) -> Vector3:
	var b := build_of(age)
	return Vector3(s * (b.eye + 0.010), b.up + KINDS[kind][1] * 0.6, 0.314 if age == "grand" else 0.302)


static func stalk_at(age: String, s: float) -> Vector3:
	return Vector3(s * (build_of(age).eye + 0.010) * 0.74, 0.262, 0.245)


static func shoulder(s: float) -> Vector3:
	return Vector3(s * 0.130, 0.135, 0.200)


static func wrist(age: String, s: float) -> Vector3:
	return Vector3(s * (build_of(age).wrist if s > 0.0 else minf(build_of(age).wrist, 0.222)), 0.112, 0.285 if age == "grand" and s > 0.0 else 0.272)


## Where a claw is and which way it points at rest, from the space it is drawn in: its wrist at nothing, pointing at +z.
static func claw_on(age: String, s: float) -> Transform3D:
	var b := build_of(age)
	var turn: float = b.turn if s > 0.0 else minf(b.turn, 0.42)
	return Transform3D(Basis.from_euler(Vector3(-0.10, -s * turn, -s * 0.42)).scaled(Vector3.ONE * b.claws[1 if s > 0.0 else 0]), wrist(age, s))


## A whole crab standing still, as one mesh, for pictures. `part` is all, shell or body. `flower` is what blooms on a
## garden crab. Those that move are a SmallCrabFigure.
static func get_mesh(kind: String, age := "little", shell := "", glaze := 0, part := "all", flower := Color("f3a0b4"), keeps := [], worn := {}) -> ArrayMesh:
	var key := "%s %s %s %d %s %s %s %s" % [kind, age, shell if age == "grand" else "", glaze, part, _bloom(kind, flower) if part != "body" else "", keeps, worn if part != "shell" else {}]
	if not _made.has(key):
		var whole := Join.new()
		for p: Array in parts(kind, age, shell, glaze, flower, keeps):
			if part == "all" or (p[1] == "shell") == (part == "shell"):
				whole.add(p[0])
		if part != "shell":
			whole.least = Outfit.FINE
			for p: Array in Outfit.parts(seats(kind, age), worn):
				whole.add(p[0], p[2])
		_made[key] = whole.mesh()
	return _made[key]


## Where its clothes go, as in Outfit.SEATS. A hat rests on its eyes and looks about with them.
static func seats(kind: String, age: String) -> Dictionary:
	var b := build_of(age)
	var eye := eye_at(kind, age, 1.0)
	return {"head": ["head", Vector3(0, eye.y + b.eye * 0.62, eye.z - 0.035), b.eye * 1.95, -0.20],
		"neck": ["body", Vector3(0, 0.165, 0.115), Vector2(0.195, 0.205), 0.50, [Vector3(0, 0.092, 0.318), 0.145, 0.50, -0.30]]}


static func _bloom(kind: String, flower: Color) -> String:
	return flower.to_html() if kind == "garden" else ""


## Everything a crab is made of, where it is at rest, as [mesh, the joint it is on].
static func parts(kind: String, age: String, shell: String, glaze: int, flower := Color("f3a0b4"), keeps := []) -> Array:
	var body := "%s %s" % [kind, age]
	if not _parts.has(body):
		_parts[body] = _body(kind, age)
	return [[shell_mesh(kind, age, shell, glaze, flower, keeps), "shell"]] + _parts[body]


static func shell_mesh(kind: String, age: String, form: String, glaze: int, flower: Color, keeps := []) -> ArrayMesh:
	var key := "%s %s %s %d %s %s" % [kind, age, form if age == "grand" else "", glaze, _bloom(kind, flower), keeps]
	if not _parts.has(key):
		var m := MeshKit.new(hash(kind) % 1000)
		m.usual = "thrown" if kind == "teacup" else ("spiral_shell" if kind in SNAILS else "smooth")
		_shell(m, KINDS[kind], kind, form if age == "grand" else "", glaze, flower, keeps, Transform3D(Basis(Vector3.RIGHT, LEAN).scaled(Vector3.ONE * build_of(age).shell * (0.93 if KINDS[kind][0] == "flat" else 1.0)), SEAT))
		_shade(m, 0, 0.10)
		_parts[key] = _finished(m)
	return _parts[key]


## These carry their own soft light, worked out here, so the tool that improves the other models leaves them alone.
static func _finished(m: MeshKit) -> ArrayMesh:
	var seen: Variant = MeshKit.seen
	MeshKit.seen = null
	var out := m.mesh()
	MeshKit.seen = seen
	return out


## How open each point is to the sky: less near the ground and where the shell overhangs.
static func _shade(m: MeshKit, from: int, low: float) -> void:
	for i in range(from, m.points.size()):
		var p := m.points[i]
		m.colors[i].a = lerpf(0.52, 1.0, smoothstep(low, low + 0.30, p.y)) * lerpf(0.86, 1.0, smoothstep(-0.6, 0.5, m.normals[i].y))


# --- The body -----------------------------------------------------------------------------------------------------


## Part of a ball round `at`: everything nearer than `wide` degrees to the way `basis` turns +y. `rows` are the degrees of
## each ring from the middle outwards, and `color` takes the number of the ring.
static func _cap(m: MeshKit, at: Vector3, radius: Vector3, basis: Basis, rows: Array, color: Callable, nu: int) -> void:
	m.surf(nu, rows.size() - 1, func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(rows[roundi(v * (rows.size() - 1))])
		return at + basis * (Vector3(sin(a) * cos(u * TAU), cos(a), sin(a) * sin(u * TAU)) * radius),
		func(_u: float, v: float, _p: Vector3) -> Color: return color.call(roundi(v * (rows.size() - 1))), true)


## Rings along a path, open where it goes into something else and drawn to a point at the far end. Costs half of a tube.
static func _limb(m: MeshKit, path: Array, radii: Array, color: Callable, nu: int, tip := 0.0) -> void:
	var last := path.size() - 1
	var end: Vector3 = path[last] + (path[last] - path[last - 1] as Vector3).normalized() * tip
	var rows := last + (1 if tip > 0.0 else 0)
	var side := ((path[last] - path[0]) as Vector3).cross(Vector3(0.13, 0.2, 0.97) if absf((path[last] - path[0]).normalized().z) < 0.8 else Vector3.UP).normalized()
	m.surf(nu, rows, func(u: float, v: float) -> Vector3:
		var i := roundi(v * rows)
		if i > last:
			return end
		var way: Vector3 = (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		var x := (side - way * side.dot(way)).normalized()
		return path[i] + (x * cos(u * TAU) + x.cross(way) * sin(u * TAU)) * radii[i],
		func(_u: float, v: float, p: Vector3) -> Color: return color.call(roundi(v * rows), p), true)


static func _body(kind: String, age: String) -> Array:
	var skin := Color(KINDS[kind][2])
	var pale := skin.lerp(Color("fff0dc"), 0.62)
	var rosy := skin.lerp(Color("ff6a4d"), 0.62) if skin.h < 0.12 or skin.h > 0.9 else skin.lerp(Color("ff9ab0"), 0.6)
	var b := build_of(age)
	var out := []
	var made := func(joint: String, draw: Callable, light := 1.0) -> void:
		var m := MeshKit.new(7)
		m.glow = -2.62  # Skin has no clay specks on it, and is never lost in deep shade.
		draw.call(m)
		for i in m.points.size():
			m.colors[i].a = lerpf(light, 1.0, smoothstep(0.0, 0.26, m.points[i].y))
		out.append([_finished(m), joint])
	made.call("body", func(m: MeshKit) -> void:
		m.ball(Vector3(0, 0.150, 0.0), Vector3(0.165, 0.095, 0.17), skin.darkened(0.12), 8, 3), 0.6)
	made.call("head", func(m: MeshKit) -> void:
		var half := HEAD_HALF * (b.head as float)
		m.ball(HEAD, half, func(_u: float, _v: float, p: Vector3) -> Color:
			var d := (p - HEAD) / half
			var c := pale.lerp(skin, smoothstep(-0.75, -0.05, d.y))
			return c.lerp(rosy, 0.85 * smoothstep(0.52, 0.18, Vector2(absf(d.x) - 0.66, d.y + 0.12).length()) * float(d.z > 0.0)), 13, 7)
		# A small smile.
		var line := []
		for x: float in [-0.24, -0.12, 0.0, 0.12, 0.24]:
			var y := -0.30 + 2.6 * x * x
			line.append(HEAD + Vector3(x, y, sqrt(1.0 - x * x - y * y)) * half * 1.005)
		m.tube(line, [0.005, 0.0085, 0.0095, 0.0085, 0.005], Color("4a2a2e"), 3, 4), 0.75)
	for s: float in [-1.0, 1.0]:
		var side := "_a" if s < 0.0 else "_b"
		var eye := eye_at(kind, age, s)
		var r: float = b.eye
		made.call("eye" + side, func(m: MeshKit) -> void:
			# The stalk opens into a cup that the eye sits in.
			var from := stalk_at(age, s)
			var way := (eye - from).normalized()
			var lean := Basis(Quaternion(Vector3.UP, way))
			m.surf(8, 2, func(u: float, v: float) -> Vector3:
				var ring := roundi(v * 2.0)
				var wide: float = [0.036, 0.034, r * 0.99][ring]
				var off: float = [0.0, (eye - from).length() - r * 1.10, (eye - from).length() - r * 0.36][ring]
				return from + lean * Vector3(cos(u * TAU) * wide, maxf(off, 0.004 * ring), sin(u * TAU) * wide), skin, true)
			m.stuff = "eye"
			_cap(m, eye, Vector3.ONE * r, Basis(Vector3.RIGHT, PI * 0.5), [0.0, 42.0, 76.0, 112.0, 180.0], func(_ring: int) -> Color:
				return Color("fffaf0"), 12))
		made.call("pupil" + side, func(m: MeshKit) -> void:
			m.stuff = "eye"
			var wide := rad_to_deg(b.pupil as float)
			var front := Basis(Vector3.UP, -s * 0.10) * Basis(Vector3.RIGHT, PI * 0.5 - 0.06)
			_cap(m, eye, Vector3(r * 0.90, r * 1.028, r), front, [0.0, wide * 0.55, wide], func(ring: int) -> Color:
				return Color("1d1820") if ring < 2 else Color("3a2a2c"), 12)
			for spot: Array in [[-0.36, 0.34, 13.0, 7], [0.26, -0.22, 6.5, 4]]:
				_cap(m, eye, Vector3.ONE * r * 1.062, Basis(Vector3.UP, spot[0]) * Basis(Vector3.RIGHT, PI * 0.5 - spot[1]), [0.0, spot[2]], func(_ring: int) -> Color:
					return Color(1.35, 1.35, 1.3), spot[3]))
		made.call("lid" + side, func(m: MeshKit) -> void:
			var back := Basis(Vector3.RIGHT, PI * 0.5 - deg_to_rad(LID_OPEN + LID_WIDE))
			_cap(m, eye, Vector3.ONE * r * 1.125, back, [0.0, 50.0, LID_WIDE - 7.0, LID_WIDE], func(ring: int) -> Color:
				return skin.lightened(0.04) if ring < 3 else Color("4a2a2e"), 11))
		made.call("feeler" + side, func(m: MeshKit) -> void:
			var long: float = b.feeler
			var root := HEAD + Vector3(s * 0.120, 0.052, 0.092) * (b.head as float)
			_limb(m, [root, root + Vector3(s * 0.032, 0.040, 0.042) * long, root + Vector3(s * 0.080, 0.068, 0.072) * long, root + Vector3(s * 0.132, 0.070, 0.088) * long],
					[0.017, 0.013, 0.012, 0.017], func(ring: int, _p: Vector3) -> Color: return skin.darkened(0.10) if ring < 3 else pale, 4, 0.014))
		made.call("arm" + side, func(m: MeshKit) -> void:
			_limb(m, [shoulder(s), wrist(age, s)], [0.046, 0.042], func(_ring: int, _p: Vector3) -> Color: return skin.darkened(0.06), 6), 0.7)
		var on := claw_on(age, s)
		var tone := func(_ring: int, p: Vector3) -> Color:
			return skin.lerp(pale, smoothstep(0.10, 0.17, (on.affine_inverse() * p).z))
		made.call("claw" + side, func(m: MeshKit) -> void:
			m.xf = on
			m.ball(Vector3(0, 0, 0.078), Vector3(0.084, 0.068, 0.088), func(_u: float, _v: float, p: Vector3) -> Color: return tone.call(0, on * p), 8, 5)
			_limb(m, [Vector3(s * 0.034, 0, 0.105), Vector3(s * 0.062, 0.002, 0.160), Vector3(s * 0.048, 0.004, 0.205), Vector3(s * 0.012, 0.006, 0.232)], [0.044, 0.044, 0.033, 0.016], func(_ring: int, p: Vector3) -> Color: return tone.call(0, on * p), 6, 0.012), 0.75)
		made.call("thumb" + side, func(m: MeshKit) -> void:
			m.xf = on
			_limb(m, [Vector3(-s * 0.034, 0, 0.105), Vector3(-s * 0.060, 0.002, 0.152), Vector3(-s * 0.046, 0.004, 0.190), Vector3(-s * 0.016, 0.006, 0.212)], [0.040, 0.037, 0.027, 0.014], func(_ring: int, p: Vector3) -> Color: return tone.call(0, on * p), 6, 0.010), 0.75)
		for i in 3:
			made.call("leg%d%s" % [i, side], func(m: MeshKit) -> void:
				var far := Vector3(s, 1, 1)
				var hip: Vector3 = HIPS[i] * far
				var knee: Vector3 = KNEES[i] * far
				var foot: Vector3 = FEET[i] * far + Vector3(0, 0.026, 0)
				_limb(m, [hip, hip.lerp(knee, 0.72) + Vector3(0, 0.008, 0), knee.lerp(foot, 0.12) + Vector3(0, -0.004, 0), foot], [0.040, 0.046, 0.042, 0.023], func(ring: int, _p: Vector3) -> Color:
					return skin.darkened(0.08) if ring < 3 else skin.darkened(0.34), 5, 0.020), 0.62)
	return out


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
static func _dots(m: MeshKit, outline: Array, at: Array, size: float, color: Color, deep := 0.35, sides := 6, rings := [0.0, 55.0, 100.0]) -> void:
	for p: Array in at:
		var here := _on(outline, p[0], p[1])
		var out := Vector3(here.x, maxf(0.0, here.y - outline[0][1] * 0.25), here.z).normalized()
		var was := m.xf
		m.xf = was * Transform3D(Basis(Quaternion(Vector3.UP, out)), here)
		_cap(m, Vector3.ZERO, Vector3(size, size * deep, size) * (p[2] if p.size() > 2 else 1.0), Basis.IDENTITY, rings, func(_ring: int) -> Color: return color, sides)
		m.xf = was


static func _shell(m: MeshKit, look: Array, kind: String, form: String, glaze: int, flower: Color, keeps: Array, seat: Transform3D) -> void:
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
	m.xf = seat
	var outline := []
	match look[0]:
		"round":
			var fine := pattern in ["band", "swirl"]  # Glazes with an edge to them.
			outline = _dome(0.30, 0.40, 13 if fine else 9)
			var twist := 1.0 if pattern in ["swirl", "splash", "plain", "leaf"] else 0.35
			_turn(m, outline, 16, 13 if fine else 9, func(u: float, v: float, p: Vector3) -> Color:
				var c := main
				match pattern:
					"band": c = second if v > 0.47 and v < 0.70 else main.darkened(0.22)
					"swirl": c = main.lightened(0.12).lerp(second.darkened(0.2), smoothstep(-0.25, 0.25, sin(u * TAU * 2.0 + v * 9.0)))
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
			_turn(m, outline, 16, 12, func(u: float, v: float, _p: Vector3) -> Color:
				return tint.call(second if roundi(v * 12.0) in [4, 9, 11] else main, u, v), ribs)
			# Small flowers go round between the painted lines.
			if form != "ridged":
				for i in 4:
					for k in 5:
						_dots(m, outline, [[i / 4.0 + 0.09 + 0.020 * cos(k * TAU / 5.0), 0.53 + 0.048 * sin(k * TAU / 5.0)]], 0.019, second, 0.45, 4, [0.0, 95.0])
			m.tube([Vector3(-0.23, 0.27, -0.02), Vector3(-0.40, 0.27, -0.02), Vector3(-0.40, 0.10, -0.02), Vector3(-0.28, 0.07, -0.02)], [0.024, 0.026, 0.026, 0.024], main, 5, 5)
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
				_limb(m, [here - out * 0.02, here + out * (0.10 if form == "" else 0.13)], [thick, 0.012], func(_ring: int, _p: Vector3) -> Color: return gold if form == "smooth" else second, 5, 0.02)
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
			for i in 8:
				var p := _on(outline, 0.40 + i * (0.70 / 8), 0.12 + 0.5 * fposmod(i * 0.618, 1.0))
				m.tuft(p, 2, 0.09, main.darkened(0.3), main.lightened(0.2), 0.018)
				var petals := flower if i % 3 else flower.lightened(0.35)
				_cap(m, p + Vector3(0, 0.055, 0), Vector3(0.038, 0.026, 0.038), Basis.IDENTITY, [0.0, 65.0, 130.0], func(_ring: int) -> Color: return petals, 6)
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
			_dots(m, outline, [[0.08, 0.34], [0.30, 0.30, 0.8], [0.55, 0.38, 1.1], [0.80, 0.30, 0.9], [0.20, 0.58, 1.1], [0.42, 0.60, 0.7], [0.68, 0.60], [0.20, 0.36, 0.55], [0.42, 0.42, 0.8], [0.68, 0.24, 0.6], [0.92, 0.52, 1.0], [0.06, 0.64, 0.7], [0.55, 0.66, 0.6], [0.80, 0.66, 0.7]], 0.052, second, 0.24, 8, [0.0, 95.0])
		"splash":
			_dots(m, outline, [[0.04, 0.52, 1.3], [0.10, 0.40, 0.6], [0.24, 0.62, 1.1], [0.44, 0.56, 1.4], [0.62, 0.64, 0.9], [0.74, 0.50, 1.2], [0.80, 0.34, 0.5], [0.90, 0.62, 0.8]], 0.040, second.lightened(0.25), 0.24, 7, [0.0, 95.0])
		"dimples":
			_dots(m, outline, [[0.125, 0.22], [0.375, 0.22], [0.625, 0.22], [0.875, 0.22]], 0.040, second.darkened(0.55), 0.3, 7)
		"passengers":
			for p: Array in [[0.18, 0.34, 1.0], [0.42, 0.26, 0.8], [0.72, 0.40, 0.9]]:
				var here := _on(outline, p[0], p[1])
				var out := (here - Vector3(0, 0.12, 0)).normalized()
				_limb(m, [here - out * 0.01, here + out * 0.070 * p[2]], [0.058 * p[2], 0.036 * p[2]], func(_ring: int, _p: Vector3) -> Color: return second, 8, 0.01)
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
				m.tube(line.map(func(p: Array) -> Vector3: return _on(outline, p[0], p[1])), line.map(func(_p: Array) -> float: return 0.014), second, 3, 3)
			m.glow = 0.0
		"moon":
			for i in m.extras.size():
				if m.points[i].z < 0.12 and m.extras[i].y == 0.0:
					m.extras[i].y = -0.42  # A little of the blue night glow.
	# Grown up: a gold rim and tip on a smooth one, and on a ridged one a crown of points.
	var rim_at := outline.size() - 1
	if form == "smooth":
		var wide: float = outline[rim_at][0] * 1.03
		m.surf(16, 4, func(u: float, v: float) -> Vector3:
			var r := wide + cos(v * TAU) * 0.026
			return Vector3(cos(u * TAU) * r, outline[rim_at][1] + 0.012 + sin(v * TAU) * 0.026, sin(u * TAU) * r), gold, true)
		if look[0] in ["round", "tall", "flat"]:
			m.ball(Vector3(0.0, outline[0][1] + (0.035 if look[0] != "tall" else 0.005), 0), 0.036, gold, 7, 5)
	elif form == "ridged" and not look[0] in ["spiky", "drum"]:
		for i in 8:
			var here := _on(outline, (i * 2 + 1) / 16.0, 0.62)
			var out := Vector3(here.x, 0.10, here.z).normalized()
			_limb(m, [here - out * 0.01, here + out * 0.065], [0.046, 0.022], func(_ring: int, _p: Vector3) -> Color: return main.lerp(second, 0.5).lightened(0.18), 6, 0.022)
	# The dark inside, seen under the rim when nobody is looking out of it.
	if look[0] != "drum":
		var rim: float = outline[-1][0] * 0.96
		m.surf(10, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * rim * v, 0.03, sin(u * TAU) * rim * v), Color("3a2a2c"), false, false)
	if not keeps.is_empty():
		_keepsakes(m, outline, keeps)
	m.xf = Transform3D.IDENTITY


## Small things found on days together, pressed into the glaze.
static func _keepsakes(m: MeshKit, outline: Array, keeps: Array) -> void:
	var on := m.xf
	for i in mini(keeps.size(), KEEP_AT.size()):
		if not KEEPS.has(keeps[i]):
			continue
		var color := Color(KEEPS[keeps[i]])
		var here := _on(outline, KEEP_AT[i][0], KEEP_AT[i][1])
		var beside := _on(outline, KEEP_AT[i][0] + 0.02, KEEP_AT[i][1]) - here
		var down := _on(outline, KEEP_AT[i][0], KEEP_AT[i][1] + 0.05) - here
		var out := beside.cross(down).normalized()
		if out.dot(Vector3(here.x, 0.0, here.z)) < 0.0:
			out = -out
		var across := beside.normalized()
		m.xf = on * Transform3D(Basis(across, out, across.cross(out)), here)
		match keeps[i]:
			"button":
				_cap(m, Vector3.ZERO, Vector3(0.050, 0.018, 0.050), Basis.IDENTITY, [0.0, 62.0, 110.0], func(_r: int) -> Color: return color, 9)
				for x: float in [-0.015, 0.015]:
					_cap(m, Vector3(x, 0.015, 0), Vector3(0.009, 0.006, 0.009), Basis.IDENTITY, [0.0, 90.0], func(_r: int) -> Color: return color.darkened(0.55), 5)
			"fern":
				for side: Array in [[0.0, 0.10], [0.9, 0.065], [-0.9, 0.065]]:
					var way := Vector3(sin(side[0]), 0.0, -cos(side[0]))
					_cap(m, Vector3(0, 0.0, 0.035) + way * side[1] * 0.5, Vector3(0.022, 0.018, side[1] * 0.5), Basis(Vector3.UP, -side[0]), [0.0, 95.0], func(_r: int) -> Color: return color, 8)
			"star":
				m.surf(10, 2, func(u: float, v: float) -> Vector3:
					var ring := roundi(v * 2.0)
					var far: float = [0.0, 0.026, 0.056 if roundi(u * 10.0) % 2 == 0 else 0.030][ring]
					return Vector3(cos(u * TAU) * far, [0.020, 0.018, -0.004][ring], sin(u * TAU) * far), color, true)
			"petal":
				for k in 4:
					_cap(m, Vector3(cos(k * TAU / 4) * 0.026, 0.0, sin(k * TAU / 4) * 0.026), Vector3(0.026, 0.016, 0.026), Basis.IDENTITY, [0.0, 90.0], func(_r: int) -> Color: return color, 6)
				_cap(m, Vector3(0, 0.008, 0), Vector3(0.016, 0.016, 0.016), Basis.IDENTITY, [0.0, 90.0], func(_r: int) -> Color: return Color("f0c266"), 6)
			_: _cap(m, Vector3(0, 0.006, 0), Vector3.ONE * 0.034, Basis.IDENTITY, [0.0, 45.0, 100.0], func(_r: int) -> Color: return color, 8)
