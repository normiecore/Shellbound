class_name DuneModels
extends RefCounted
## What people and weather have left in the dunes: an old sand fence, beds scooped out for planting, a clay pan, and
## bushes that dried where they stood.

const SAND := Color("d8c096")
const SILVER := Color("c3b49a")


## A gatepost with nothing left to hold but a red rag, which says from down on the beach that people go through here.
static func gatepost(m: MeshKit, foot: Vector3, lean: float) -> void:
	var top := foot + Vector3(lean, 1.45, 0.04)
	m.tube([foot - Vector3(0, 0.2, 0), top], [0.095, 0.080], SILVER.darkened(0.42), 9, 1)
	var knot := foot.lerp(top, 0.84)
	var red := Color("c8432f")
	m.tube([knot - Vector3(0, 0.055, 0), knot + Vector3(0, 0.055, 0)], [0.108, 0.106], red, 9, 1)
	for tail: Array in [[Vector3(0.10, -0.38, 0.16), 0.10], [Vector3(-0.05, -0.30, 0.18), 0.085]]:
		m.blade(knot + Vector3(0, 0, 0.09), tail[0], tail[1], red, red.lightened(0.12), 0.2, 0.02)


## An old fence of thin slats on wire, put up to hold the sand and half buried since. It runs through `points` (x and z)
## and stands on whatever `floor_at` says. Slats lean, and some are missing. `gap` leaves out what is nearer than that to x = -0.5.
static func fence(m: MeshKit, points: Array, floor_at: Callable, high := 0.72, gap := Vector2(-1, -1)) -> void:
	var tops := []
	for n in points.size() - 1:
		var a: Vector2 = points[n]
		var b: Vector2 = points[n + 1]
		var many := maxi(2, roundi(a.distance_to(b) / 0.24))
		for i in many:
			var p := a.lerp(b, float(i) / many)
			var off := absf(p.x + 0.5)
			if gap.y > 0.0 and (off < gap.x or off > gap.y):
				tops.append(Vector3.INF)
				continue
			var foot := Vector3(p.x, floor_at.call(p.x, p.y), p.y)
			var post := i % 7 == 0
			var up := high * (1.18 if post else m.rng.randf_range(0.62, 1.0)) * (0.78 + 0.22 * sin(p.x * 0.9 + p.y))
			var lean := Vector3(m.rng.randf_range(-0.10, 0.10) + 0.07 * sin(p.x * 1.3), 0, m.rng.randf_range(-0.05, 0.05) + 0.10 * sin(p.x * 0.7 + 1.0))
			tops.append(foot + Vector3(lean.x, 1.0, lean.z) * high * 0.52)
			if not post and m.rng.randf() < 0.12:
				continue
			var c := m.vary(SILVER.darkened(0.08) if post else SILVER, 0.05)
			if post:
				m.tube([foot - Vector3(0, 0.2, 0), foot + Vector3(lean.x, 1.0, lean.z) * up], [0.050, 0.042], c, 7, 1)
			else:
				m.stuff = "wood"
				m.box(foot + Vector3(lean.x, 1.0, lean.z) * up * 0.45, Vector3(0.062, up * 1.1, 0.020), c, Vector3(lean.z, 0, -lean.x), 0.0)
				m.stuff = ""
	for i in tops.size() - 1:
		if tops[i] != Vector3.INF and tops[i + 1] != Vector3.INF:
			m.stick(tops[i], tops[i + 1], 0.011, Color("8c7a66"), 4)


const EARTH := Color("7c5f45")


## "You can plant here", the same wherever it is said: dark earth, turned over and raked into rows, in a rim of what was
## thrown out: sand, or `on_earth` more of the same. Only what somebody planted, or could, has it. A trowel() stands in the next one that is empty.
static func bed(m: MeshKit, p: Vector3, on_earth := false) -> void:
	var o := m.rng.randf() * TAU
	var rim := EARTH.lightened(0.16) if on_earth else SAND
	m.stuff_at = func(_u: float, v: float, _q: Vector3) -> String: return "sand" if v < 0.5 and not on_earth else "soil"
	m.surf(18, 3, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var i := roundi(v * 3.0)
		var r: float = [0.55, 0.49, 0.42, 0.0][i] * (1.0 + 0.05 * sin(a * 3.0 + o) + 0.03 * sin(a * 7.0 + o))
		return p + Vector3(cos(a) * r, [-0.02, 0.055, 0.030, 0.022][i], sin(a) * r * 0.92),
		func(_u: float, v: float, _q: Vector3) -> Color: return rim.lerp(EARTH, smoothstep(0.1, 0.6, v)), true)
	m.stuff_at = Callable()
	m.stuff = "soil"
	for row in 3:
		var z := (row - 1) * 0.235
		var half := sqrt(0.42 * 0.42 - z * z)
		var path := []
		for k in 4:
			var x := lerpf(-half, half, k / 3.0)
			path.append(p + Vector3(x, 0.030, z + 0.014 * sin(x * 9.0 + o)))
		m.tube(path, [0.045, 0.092, 0.092, 0.045], m.vary(EARTH, 0.05), 7, 4)
	m.stuff = ""


## Left standing in an empty bed, ready to hand: a wooden handle and a blade half in the earth.
static func trowel(m: MeshKit, p: Vector3) -> void:
	var foot := p + Vector3(0.17, 0.04, -0.04)
	m.ball(foot + Vector3(0, 0.055, 0), Vector3(0.062, 0.115, 0.018), Color("9fb0b0"), 10, 6)
	m.stick(foot + Vector3(0, 0.15, 0), foot + Vector3(0.02, 0.24, 0), 0.014, Color("7d8c8d"), 6)
	m.tube([foot + Vector3(0.018, 0.22, 0), foot + Vector3(0.026, 0.28, 0), foot + Vector3(0.038, 0.38, 0), foot + Vector3(0.042, 0.41, 0)], [0.024, 0.032, 0.034, 0.016], Color("c8432f"), 8, 3)


## Where water stands when there is any: a floor of clay that cracks as it dries. `wet` runs from 0, dry, to 1, damp.
static func pan(m: MeshKit, p: Vector3, half: Vector2, wet: float) -> void:
	var dry := Color("c9ad86").lerp(Color("8a6a4c"), wet)
	var wave := func(a: float) -> float: return 1.0 + 0.10 * sin(a * 2.0 + 0.6) + 0.06 * sin(a * 5.0)
	m.surf(28, 4, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r: float = wave.call(a) * (1.0 - v)
		return p + Vector3(cos(a) * r * half.x, [0.02, 0.05, 0.035, 0.030, 0.030][roundi(v * 4.0)], sin(a) * r * half.y),
		func(_u: float, v: float, _q: Vector3) -> Color: return dry.lightened(0.10 * (1.0 - v)), true)
	if wet > 0.0:
		return
	for i in 26:  # Plates of dry clay, curling at the edge.
		var a := i * 2.4
		var r := 0.88 * sqrt((i + 0.5) / 26.0)
		var at := p + Vector3(cos(a) * r * half.x, 0.045, sin(a) * r * half.y)
		var wide := 0.135 * (1.0 + 0.2 * sin(i * 1.7))
		var c := m.vary(Color("dcc4a0"), 0.03)
		m.surf(6, 2, func(u: float, v: float) -> Vector3:
			var b := u * TAU + i
			return at + Vector3(cos(b) * wide * v, 0.012 + 0.026 * v * v, sin(b) * wide * v * 0.9), func(_u: float, v: float, _q: Vector3) -> Color: return c.darkened(0.10 * v), true, false)


## Clear water over that floor. `full` is how much of it is covered, and `shine` how much light it keeps at night.
static func water(m: MeshKit, p: Vector3, half: Vector2, full: float, deep := Color("2a8791"), edge := Color("9fdccb"), shine := 0.30) -> void:
	m.glow = -shine
	m.surf(28, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := (1.0 + 0.10 * sin(a * 2.0 + 0.6) + 0.06 * sin(a * 5.0)) * v * full
		return p + Vector3(cos(a) * r * half.x, 0.075, sin(a) * r * half.y),
		func(_u: float, v: float, _q: Vector3) -> Color: return deep.lerp(edge, smoothstep(0.35, 0.95, v)), true, false)
	m.glow = 0.0


## A bush that has dried out: grey twigs, no leaves.
static func bare_bush(m: MeshKit, p: Vector3, s: float) -> void:
	var from := m.rng.randf() * TAU
	for i in 7:
		var a := from + i * TAU / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		var knee := p + (out * 0.16 + Vector3(0, 0.26 + 0.06 * (i % 3), 0)) * s
		var tip := p + (out * (0.42 + 0.08 * (i % 2)) + Vector3(0, 0.56 + 0.16 * (i % 3), 0)) * s
		var c := m.vary(Color("a39079"), 0.05)
		m.tube([p - Vector3(0, 0.05, 0), knee, tip], [0.034 * s, 0.024 * s, 0.006], c, 5, 4)
		m.stick(knee, knee + (out.rotated(Vector3.UP, 0.8) * 0.20 + Vector3(0, 0.20, 0)) * s, 0.012 * s, c, 4)
		m.stick(knee.lerp(tip, 0.5), knee.lerp(tip, 0.5) + (out.rotated(Vector3.UP, -0.9) * 0.15 + Vector3(0, 0.15, 0)) * s, 0.009 * s, c, 4)


## Grass that the sun has dried to straw, thin and bent.
static func straw(m: MeshKit, p: Vector3, high: float) -> void:
	for i in 7:
		var a := i * 2.4 + m.rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var d := (Vector3.UP * 0.8 + out * m.rng.randf_range(0.25, 0.8)) * high * m.rng.randf_range(0.55, 1.0)
		m.blade(p + out * 0.03, d, 0.024 + 0.012 * high, Color("a98d58"), m.vary(Color("dcc48c"), 0.04), 0.35, high * 0.10)
