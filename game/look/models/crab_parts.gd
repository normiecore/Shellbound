class_name CrabParts
extends RefCounted
## The shapes the giant crab is made of, apart from its shell. Everything is drawn round its own hinge, in the crab's own
## small units, and CrabModel puts it together and moves it. Limbs are drawn along z, with y to the outside of the bend.
## All of it is round enough as it is, so the improved copies only add stored light.

const RED := Color("e0714f")
const PALE := Color("f3c9a0")
const DARK := Color("a8443a")
const WARM := Color("ec8a5f")
const CREAM := Color("fbe3c6")
const WORN := Color("ffe9c9")  ## Where claws and joints have rubbed pale.
const TOE := Color("7d3334")
const LIPS := Color("7d2f2f")
const HEAD := Vector3(2.2, 1.28, 1.9)
const HEAD_FORM := 2.6  ## Above 2 is fuller than an egg, which gives the mouth a face to sit on.
const EYE := 0.60
const LID := 0.755
const MOUTH := Vector3(0.66, -0.26, 0.0)  ## Half its width, and how high it sits.
const MOUTH_DROP := 0.66  ## How far the jaw goes at its widest.
const MOUTH_FORM := 2.8  ## How round an open mouth is. 2 would be pointed.
const FEELER := [Vector3(0.98, 0.42, 1.42), Vector3(1.75, 1.50, 2.35), Vector3(2.75, 2.35, 3.15), Vector3(3.95, 2.75, 3.80), Vector3(5.15, 2.62, 4.35), Vector3(6.15, 2.05, 4.80), Vector3(6.85, 1.20, 5.10)]
const CLEAR := -2.5  ## Glow that keeps specks off and shade light, for eyes and what is in the mouth.


static func _kit(seed_value: int, glow := 0.0) -> MeshKit:
	var m := MeshKit.new(seed_value)
	m.keep_shape = true
	m.glow = glow
	m.stuff = "crab_shell" if glow == 0.0 else "eye"
	return m


## A closed shape along z: `rows` are [z, x of its middle, y of its middle, half width, half height]. Between them it curves.
static func _loft(m: MeshKit, rows: Array, color: Callable, nu: int, nv: int) -> void:
	var last := rows.size() - 1
	var row := func(t: float) -> PackedFloat32Array:
		var x := clampf(t, 0.0, 1.0) * last
		var i := mini(int(x), last - 1)
		var out := PackedFloat32Array()
		for k in 5:
			var a: float = rows[i][k]
			var b: float = rows[i + 1][k]
			var before: float = rows[i - 1][k] if i > 0 else a
			var after: float = rows[i + 2][k] if i + 2 <= last else b
			out.append(cubic_interpolate(a, b, before, after, x - i))
		return out
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		# The first and last steps close the ends roundly.
		var step := v * nv
		var end := 1.0
		var t := (step - 2.0) / (nv - 4.0)
		var push := 0.0
		if step < 2.0:
			end = sin(step / 2.0 * PI * 0.5)
			push = -cos(step / 2.0 * PI * 0.5)
		elif step > nv - 2.0:
			end = sin((nv - step) / 2.0 * PI * 0.5)
			push = cos((nv - step) / 2.0 * PI * 0.5)
		var r: PackedFloat32Array = row.call(t)
		return Vector3(r[1] + cos(u * TAU) * r[3] * end, r[2] + sin(u * TAU) * r[4] * end, r[0] + push * minf(r[3], r[4]) * 0.7), color, true)


## A round wart, or with a `way` a blunt thorn leaning over.
static func _nub(m: MeshKit, at: Vector3, r: float, way := Vector3.ZERO, color := PALE) -> void:
	if way == Vector3.ZERO:
		m.ball(at, Vector3(r, r * 0.8, r), color, 8, 5)
	else:
		m.tube([at - way * 0.2, at + way * 0.55, at + way], [r, r * 0.72, r * 0.3], color, 7, 2)


# --- Legs and arms ------------------------------------------------------------------------------------------------


## The upper part of a leg or an arm, from its hinge to the next one.
static func thigh(length: float, thick: float, thorns: int) -> Mesh:
	var m := _kit(5)
	_loft(m, [[-0.05, 0, 0, thick * 0.70, thick * 0.72], [length * 0.22, 0, 0.05, thick * 0.92, thick], [length * 0.55, 0, 0.09, thick, thick * 1.06], [length * 0.82, 0, 0.05, thick * 0.84, thick * 0.86], [length - 0.12, 0, 0, thick * 0.80, thick * 0.80]],
		func(_u: float, v: float, p: Vector3) -> Color:
			var c := DARK.lerp(RED, smoothstep(0.05, 0.6, v)).lerp(WARM, 0.55 * smoothstep(0.1, 0.6, p.y))
			c = c.lerp(DARK, 0.35 * smoothstep(0.0, -0.5, p.y))
			c = c.lerp(CREAM, 0.30 * smoothstep(0.034, 0.012, absf(v - 0.52)))
			return c.lerp(CREAM, 0.85 * smoothstep(0.68, 0.78, v)), 12, 12)
	for i in thorns:
		var z := length * (0.34 + i * 0.15)
		_nub(m, Vector3(0, thick * 1.02, z), 0.15, Vector3(0, 0.22, 0.20))
	return m.mesh()


## From the knee to the ankle, with the knee itself.
static func shin(length: float, thick: float, end: float) -> Mesh:
	var m := _kit(6)
	m.ball(Vector3.ZERO, thick * 1.10, func(_u: float, _v: float, p: Vector3) -> Color: return RED.lerp(WARM, smoothstep(-0.1, 0.5, p.y)), 13, 8)
	_loft(m, [[0.2, 0, 0, thick * 0.80, thick * 0.80], [length * 0.32, 0, 0.05, thick * 0.92, thick * 0.96], [length * 0.72, 0, 0.03, end * 1.02, end * 1.06], [length - 0.08, 0, 0, end, end]],
		func(_u: float, v: float, p: Vector3) -> Color:
			var c := RED.lerp(WARM, 0.5 * smoothstep(0.0, 0.45, p.y)).lerp(DARK, 0.4 * smoothstep(0.0, -0.4, p.y))
			c = c.lerp(CREAM, 0.30 * smoothstep(0.036, 0.015, absf(v - 0.48)))
			return c.lerp(CREAM, 0.80 * smoothstep(0.66, 0.77, v)), 12, 11)
	return m.mesh()


## The last part of a leg, with its joint: a point that stands on the sea floor.
static func toe(length: float, thick: float) -> Mesh:
	var m := _kit(7)
	m.ball(Vector3.ZERO, thick * 1.12, RED, 11, 7)
	_loft(m, [[0.12, 0, 0, thick * 0.86, thick * 0.86], [length * 0.30, 0, 0.10, thick * 0.84, thick * 0.88], [length * 0.62, 0, 0.11, thick * 0.56, thick * 0.60], [length * 0.88, 0, 0.05, thick * 0.26, thick * 0.28], [length - 0.05, 0, 0, 0.055, 0.055]],
		func(_u: float, v: float, _p: Vector3) -> Color:
			return RED.lerp(TOE, smoothstep(0.30, 0.72, v)).lerp(TOE.darkened(0.25), smoothstep(0.75, 1.0, v)), 11, 11)
	return m.mesh()


## Palm and fixed finger in one piece, so there is no seam. `s` is the side of the body it hangs on.
static func palm(s: float) -> Mesh:
	var m := _kit(8)
	m.ball(Vector3(0, 0, 0.02), 0.46, RED, 12, 8)
	_loft(m, [[0.02, 0, 0, 0.36, 0.36], [0.45, s * 0.03, 0.0, 0.66, 0.55], [1.02, s * 0.02, 0.0, 0.83, 0.66], [1.58, -s * 0.07, -0.01, 0.74, 0.58], [2.06, -s * 0.34, -0.03, 0.44, 0.42], [2.58, -s * 0.47, -0.03, 0.31, 0.33], [3.06, -s * 0.34, 0.0, 0.20, 0.22], [3.36, -s * 0.16, 0.02, 0.09, 0.10]],
		func(_u: float, _v: float, p: Vector3) -> Color:
			var c := RED.lerp(Color("f0a274"), smoothstep(-0.05, 0.6, p.y)).lerp(DARK, 0.45 * smoothstep(-0.15, -0.6, p.y))
			return c.lerp(WORN, smoothstep(1.95, 2.85, p.z)), 18, 19)
	for at: Vector3 in [Vector3(-0.60, 0.40, 0.62), Vector3(-0.66, 0.36, 1.05), Vector3(-0.63, 0.34, 1.48), Vector3(0.62, 0.38, 0.72), Vector3(0.70, 0.32, 1.14)]:
		_nub(m, at * Vector3(s, 1, 1), 0.13, Vector3.ZERO, PALE)
	for at: Vector3 in [Vector3(-0.16, 0.02, 2.16), Vector3(-0.20, 0.02, 2.56)]:  # Two round teeth to hold things with.
		_nub(m, at * Vector3(s, 1, 1), 0.12, Vector3.ZERO, WORN)
	return m.mesh()


## The finger that moves, from its hinge.
static func finger(s: float) -> Mesh:
	var m := _kit(9)
	_loft(m, [[-0.08, 0, 0, 0.34, 0.36], [0.35, s * 0.13, 0.03, 0.36, 0.38], [0.85, s * 0.20, 0.04, 0.30, 0.31], [1.32, s * 0.03, 0.02, 0.20, 0.21], [1.64, -s * 0.22, 0.0, 0.09, 0.10]],
		func(_u: float, _v: float, p: Vector3) -> Color:
			return RED.lerp(Color("f0a274"), smoothstep(-0.05, 0.35, p.y)).lerp(WORN, smoothstep(0.35, 1.05, p.z)), 13, 12)
	_nub(m, Vector3(-s * 0.12, 0.02, 0.72), 0.12, Vector3.ZERO, WORN)
	return m.mesh()


# --- The head -----------------------------------------------------------------------------------------------------


## How far out the face is at this place on it.
static func front(x: float, y: float) -> float:
	return HEAD.z * pow(maxf(0.0, 1.0 - pow(absf(x / HEAD.x), HEAD_FORM) - pow(absf(y / HEAD.y), HEAD_FORM)), 1.0 / HEAD_FORM)


static func head() -> Mesh:
	var m := _kit(3)
	m.surf(26, 16, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
		return d * HEAD * pow(pow(absf(d.x), HEAD_FORM) + pow(absf(d.y), HEAD_FORM) + pow(absf(d.z), HEAD_FORM), -1.0 / HEAD_FORM),
		func(_u: float, _v: float, p: Vector3) -> Color:
			var c := RED.lerp(DARK, smoothstep(-0.35, -1.1, p.y)).lerp(WARM, smoothstep(0.2, 1.1, p.y))
			return c.lerp(PALE, 0.45 * smoothstep(0.88, 0.97, sin(p.x * 5.0 + 0.8) * sin(p.z * 4.0 + 1.0)) * smoothstep(0.4, 0.9, p.y)), true)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.74, 0.98, 1.02), Vector3(0.42, 0.26, 0.42), WARM, 12, 7)  # Where the stalks come out.
		m.ball(Vector3(s * 0.98, 0.40, 1.40), 0.24, WARM, 10, 7)  # And the feelers.
		m.ball(Vector3(s * 1.16, -0.16, front(1.16, -0.16) - 0.09), Vector3(0.34, 0.22, 0.16), Color("f39c86"), 12, 7)  # Cheeks.
	return m.mesh()


## One stalk, from inside the head up to an eye at this height above it. CrabModel bends it towards wherever the eye is.
static func stalk(s: float, eye: Vector3) -> Mesh:
	var m := _kit(4)
	m.tube([Vector3(s * 0.74, 0.85, 1.02), Vector3(s * 0.74, 1.35, 1.03), Vector3(eye.x, eye.y - 1.0, eye.z), Vector3(eye.x, eye.y - 0.30, eye.z)], [0.34, 0.27, 0.23, 0.30],
			func(_u: float, v: float, _p: Vector3) -> Color: return RED.lerp(PALE, v * 0.7), 11, 11)
	return m.mesh()


## The front of a ball, as seen from ahead. The lids hide the rest.
static func _dome(m: MeshKit, at: Vector3, r: Vector3, color: Variant, nu: int, nv: int, reach := 1.55) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		return at + r * Vector3(sin(v * reach) * cos(u * TAU), sin(v * reach) * sin(u * TAU), cos(v * reach)), color, true)


static func white() -> Mesh:
	var m := _kit(4, CLEAR)
	_dome(m, Vector3.ZERO, Vector3.ONE * EYE, func(_u: float, _v: float, p: Vector3) -> Color: return Color("fbe9cf").lerp(PALE, smoothstep(0.40, -0.1, p.z)), 18, 7, 1.75)
	return m.mesh()


## A lens lying on the ball of the eye, with a clean round edge that dips under so nothing shows beneath it.
static func _lens(m: MeshKit, wide: float, high: float, lift: float, color: Variant, nu: int, nv: int) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var r := minf(v * nv / (nv - 1.0), 1.0)
		var x := cos(u * TAU) * wide * r
		var y := sin(u * TAU) * high * r
		var z := sqrt(0.387 - x * x - y * y) + lift + 0.03 * (1.0 - r * r)
		return Vector3(x, y, z if v < 1.0 else z - 0.16), color, true)


## The coloured ring, brighter below where the light goes through it, and the two spots of light, which hold still when the pupil widens.
static func iris() -> Mesh:
	var m := _kit(4, CLEAR)
	m.stuff = "eye"
	_lens(m, 0.50, 0.54, 0.0, func(_u: float, _v: float, p: Vector3) -> Color:
		var out := Vector2(p.x / 0.50, p.y / 0.54).length()
		return Color("75503a").lerp(Color("3d2a2a"), smoothstep(-0.20, 0.30, p.y)).lerp(Color("231821"), smoothstep(0.86, 0.95, out)), 24, 8)
	m.ball(Vector3(-0.17, 0.20, 0.600), Vector3(0.14, 0.16, 0.085), Color(1.35, 1.35, 1.3), 10, 7)
	m.ball(Vector3(0.18, -0.17, 0.605), Vector3(0.07, 0.07, 0.06), Color("cfe0ea"), 7, 5)
	return m.mesh()


static func pupil() -> Mesh:
	var m := _kit(4)
	m.stuff = "eye"
	_lens(m, 0.385, 0.42, 0.012, Color("17151f"), 24, 5)
	return m.mesh()


## Half a bowl over the eye with a rounded edge. `up` is 1 for the upper lid, -1 for the lower.
static func lid(up: float) -> Mesh:
	var m := _kit(4)
	var r := LID if up > 0.0 else LID - 0.022
	m.surf(18, 8, func(u: float, v: float) -> Vector3:
		var a := minf(v * 1.22, 1.0) * PI * 0.5
		var k := maxf(0.0, v * 1.22 - 1.0) / 0.22  # The last two steps turn the edge in.
		var out := r + 0.030 * smoothstep(0.80, 1.0, v * 1.22) - 0.085 * k
		return Vector3(sin(a) * cos(u * TAU) * out, (cos(a) * r - 0.035 * sin(k * PI)) * up, sin(a) * sin(u * TAU) * out),
		func(_u: float, v: float, p: Vector3) -> Color:
			var c := Color("d8693f").lerp(Color("e8936a"), smoothstep(-0.2, 0.6, p.z))
			c = c.lerp(PALE, 0.45 * smoothstep(0.86, 0.96, sin(p.x * 9.0 + 0.5) * sin(p.z * 9.0 + 1.0)) * smoothstep(0.7, 0.4, v))
			return c.lerp(Color("b4513f"), smoothstep(0.72, 0.84, v) * 0.75), true)
	return m.mesh()


## A small soft ridge over the eye, thicker on the side nearer the nose.
static func brow(s: float) -> Mesh:
	var m := _kit(4)
	var path := []
	for i in 5:
		var a := (i - 2) * 0.27
		path.append(Vector3(sin(a) * 0.82, 0, cos(a) * 0.82))
	m.tube(path, [0.05, 0.085, 0.105, 0.11, 0.065] if s < 0.0 else [0.065, 0.11, 0.105, 0.085, 0.05], Color("bd5a3c"), 9, 9)
	return m.mesh()


# --- The mouth ----------------------------------------------------------------------------------------------------


## Half a lip, from the middle of the mouth to one corner.
static func lip(s: float, low: bool) -> Mesh:
	var m := _kit(4, CLEAR)
	var path := []
	for i in 5:
		var x := s * MOUTH.x * (i / 4.0)
		path.append(Vector3(x, MOUTH.y, front(x, MOUTH.y) + 0.005))
	m.tube(path, [0.050, 0.050, 0.050, 0.048, 0.058] if low else [0.058, 0.057, 0.055, 0.052, 0.062], LIPS, 8, 9)
	return m.mesh()


## Half of what is inside an open mouth, drawn wide open.
static func gape(s: float) -> Mesh:
	var m := _kit(4, CLEAR)
	m.surf(9, 5, func(u: float, v: float) -> Vector3:
		var x := s * MOUTH.x * u
		var deep := (1.0 - pow(u, MOUTH_FORM)) * v
		return Vector3(x, MOUTH.y - deep * MOUTH_DROP, lerpf(front(x, MOUTH.y), front(x, MOUTH.y - MOUTH_DROP), deep) + 0.02 * sin(v * PI)),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("38141c").lerp(Color("6e2830"), v), false, false)
	return m.mesh()


static func tongue() -> Mesh:
	var m := _kit(4, CLEAR)
	m.ball(Vector3(0, MOUTH.y - MOUTH_DROP * 0.80, front(0, MOUTH.y - MOUTH_DROP * 0.80) - 0.01), Vector3(0.27, 0.15, 0.08), Color("dd7f74"), 12, 7)
	return m.mesh()


## The first half of a mouth part, which hangs at the side of the chin like a short arm.
static func palp(s: float) -> Mesh:
	var m := _kit(4)
	m.tube([Vector3(s * 0.66, -0.88, 1.30), Vector3(s * 0.80, -1.22, 1.66), Vector3(s * 0.70, -1.58, 1.86)], [0.20, 0.215, 0.17], DARK.lerp(RED, 0.45), 10, 7)
	return m.mesh()


static func palp_tip(s: float) -> Mesh:
	var m := _kit(4)
	m.tube([Vector3(s * 0.70, -1.58, 1.86), Vector3(s * 0.52, -1.84, 1.94), Vector3(s * 0.26, -1.90, 1.92)], [0.18, 0.165, 0.10], func(_u: float, v: float, _p: Vector3) -> Color: return DARK.lerp(RED, 0.6).lerp(PALE, smoothstep(0.2, 0.9, v)), 10, 6)
	return m.mesh()


static func nib(s: float) -> Mesh:
	var m := _kit(4)
	m.tube([Vector3(s * 0.25, -1.02, 1.36), Vector3(s * 0.28, -1.30, 1.62), Vector3(s * 0.20, -1.56, 1.66)], [0.16, 0.15, 0.085], func(_u: float, v: float, _p: Vector3) -> Color: return DARK.lerp(PALE, 0.15 + 0.5 * smoothstep(0.3, 1.0, v)), 9, 6)
	return m.mesh()


# --- Feelers ------------------------------------------------------------------------------------------------------


static func _on_feeler(t: float) -> Vector3:
	var i := clampi(int(t), 0, 5)
	var a: Vector3 = FEELER[i]
	var b: Vector3 = FEELER[i + 1]
	return a.cubic_interpolate(b, FEELER[i - 1] if i > 0 else a * 2.0 - b, FEELER[i + 2] if i < 5 else b * 2.0 - a, t - i)


## How far along a feeler, in joints, a point of it is.
static func along_feeler(p: Vector3) -> float:
	var x := absf(p.x)
	for i in 6:
		if x < FEELER[i + 1].x:
			return i + clampf(inverse_lerp(FEELER[i].x, FEELER[i + 1].x, x), 0.0, 1.0)
	return 6.0


## One of the five pieces a feeler is made of. They share their edges, so it is one smooth line that bends at every joint.
static func feeler(s: float, piece: int) -> Mesh:
	var m := _kit(4)
	var from := 0.0 if piece == 0 else piece + 0.5
	var to := 6.0 if piece == 4 else piece + 1.5
	var steps := 7 if piece in [0, 4] else 4
	m.surf(9, steps, func(u: float, v: float) -> Vector3:
		var t := lerpf(from, to, v)
		var p := _on_feeler(t)
		var way := (_on_feeler(minf(t + 0.05, 6.0)) - _on_feeler(maxf(t - 0.05, 0.0))).normalized()
		var side := way.cross(Vector3(0.3, 0.1, -0.9)).normalized()
		var r := lerpf(0.145, 0.060, pow(t / 6.0, 0.8)) * sqrt(clampf((6.0 - t) * 6.0, 0.0, 1.0))
		return (p + (side * cos(u * TAU) + way.cross(side) * sin(u * TAU)) * r) * Vector3(s, 1, 1),
		func(_u: float, v: float, _p: Vector3) -> Color:
			var t := lerpf(from, to, v)
			return WARM.lerp(RED, smoothstep(0.0, 3.0, t)).lerp(Color("c25a3f"), smoothstep(3.0, 5.0, t)).lerp(CREAM, 0.55 * smoothstep(5.2, 5.9, t)), true)
	return m.mesh()


## The short pair between the eyes, which flick.
static func flicker(s: float) -> Mesh:
	var m := _kit(4)
	m.tube([Vector3(s * 0.26, 0.66, 1.48), Vector3(s * 0.31, 1.06, 1.80), Vector3(s * 0.40, 1.42, 2.02), Vector3(s * 0.56, 1.68, 2.28)], [0.12, 0.10, 0.085, 0.065], func(_u: float, v: float, _p: Vector3) -> Color: return WARM.lerp(PALE, v), 8, 9)
	return m.mesh()


static func bubble() -> Mesh:
	var m := _kit(4, CLEAR)
	m.ball(Vector3.ZERO, 0.30, func(_u: float, _v: float, p: Vector3) -> Color: return Color("bfe3ea").lerp(Color("f4fbfb"), smoothstep(-0.2, 0.28, p.y)), 10, 7)
	m.ball(Vector3(-0.10, 0.13, 0.21), 0.075, Color(1.3, 1.3, 1.3), 6, 4)
	return m.mesh()
