class_name WreckModels
extends RefCounted
## The old boat at the far end of Long Sand, lying over on one side with its open top towards the dunes. In its own space
## the bow points along -x, and +y is where the sky was when it still sailed.

const LONG := 6.4
const STRAKES := 6
const HEEL := 0.66  ## How far over it lies.
const PAINT := Color("4f8f98")
const WOOD := Color("c08d58")
const PALE := Color("e0c69c")


## A point of the hull: `u` from bow to stern, `a` from one gunwale (-1) over the keel (0) to the other (1).
static func hull(u: float, a: float, out := 0.0) -> Vector3:
	var fore := maxf(0.0, 1.0 - u / 0.46)
	var aft := maxf(0.0, (u - 0.46) / 0.54)
	var wide := 1.26 * pow(maxf(0.0, 1.0 - pow(fore, 2.3)), 0.62) * (1.0 - 0.42 * aft * aft)
	var deep := 1.22 * (1.0 - 0.45 * pow(fore, 3.0) - 0.20 * aft * aft)
	var top := 0.62 * pow(fore, 1.8) + 0.20 * aft * aft
	var t := a * 1.36
	var z := sin(t) / sin(1.36) * wide
	var y := top - pow(maxf(0.0, cos(t) - cos(1.36) * absf(a)), 0.85) * deep
	return Vector3((u - 0.5) * LONG + 0.35 * fore * (y - top) * -0.6, y, z) + Vector3(0, -cos(t), sin(t)) * out


static func boat() -> MeshKit:
	var m := MeshKit.new(77)
	m.stuff = "wood"
	# Planks that overlap like tiles. Two have come away amidships, on the side the sea reaches, and one has slipped.
	for side: float in [-1.0, 1.0]:
		for k in STRAKES:
			var from := side * (k / float(STRAKES)) * 0.99
			var to := side * ((k + 1.0) / STRAKES) * 1.02
			var runs := [[0.012, 0.985]]
			if side > 0.0 and k in [3, 4]:
				runs = [[0.012, 0.47 + 0.03 * (k - 3)], [0.62 - 0.03 * (k - 3), 0.985]]
			elif side < 0.0 and k == 4:
				runs = [[0.012, 0.30], [0.42, 0.985]]
			for run: Array in runs:
				_plank(m, run[0], run[1], from, to, _coat(m, k))
	for i in 9:  # Ribs, that show where the planks have gone.
		var u := 0.12 + i * 0.097
		var path := []
		var thick := []
		for j in 13:
			path.append(hull(u, -0.96 + j * 1.92 / 12.0, -0.030))
			thick.append(0.050)
		m.tube(path, thick, m.vary(WOOD.darkened(0.30), 0.05), 5, 14)
	var keel := []
	for j in 12:
		keel.append(hull(0.005 + j * 0.088, 0.0, 0.05))
	keel.push_front(hull(0.0, 0.0, 0.0) + Vector3(-0.16, 0.86, 0))
	m.tube(keel, keel.map(func(_p: Vector3) -> float: return 0.072), WOOD.darkened(0.25), 6, 26)
	for side: float in [-1.0, 1.0]:  # The rail.
		var rail := []
		for j in 13:
			rail.append(hull(0.01 + j * 0.081, side * 1.02, 0.01) + Vector3(0, 0.02, 0))
		m.tube(rail, rail.map(func(_p: Vector3) -> float: return 0.052), PALE, 6, 26)
	# The flat stern, with a pale board where a name was.
	for k in 4:
		var y := -0.80 + k * 0.27
		var w := 0.62 - 0.20 * pow(1.0 - k / 3.0, 1.5)
		m.box(Vector3(LONG * 0.485, y, 0), Vector3(0.06, 0.25, w * 2.2), m.vary(PAINT if k < 3 else PALE, 0.04))
	for u: float in [0.34, 0.60, 0.80]:  # What people sat on.
		var a := hull(u, -0.72, -0.05)
		var b := hull(u, 0.72, -0.05)
		if u != 0.60:
			m.box((a + b) * 0.5, Vector3(0.32, 0.06, a.distance_to(b)), m.vary(PALE, 0.05))
		else:  # One has come loose at one end.
			m.box((a + b) * 0.5 - Vector3(0, 0.12, 0), Vector3(0.30, 0.06, a.distance_to(b) * 0.92), m.vary(PALE, 0.05), Vector3(0.24, 0.12, 0))
	# The mast is whole up to where the wind got it.
	var foot := hull(0.40, 0.0, -0.05)
	m.tube([foot, foot + Vector3(-0.05, 1.8, 0), foot + Vector3(0.02, 3.7, 0.04), foot + Vector3(0.05, 4.7, 0.02)], [0.105, 0.095, 0.075, 0.055], Color("8a6a52"), 8, 10)
	for i in 5:
		var a := i * 1.3
		m.stick(foot + Vector3(0.05 + 0.03 * cos(a), 4.66, 0.02 + 0.03 * sin(a)), foot + Vector3(0.05 + 0.055 * cos(a), 4.84 + 0.05 * (i % 3), 0.02 + 0.055 * sin(a)), 0.012, PALE, 4)
	m.stick(foot + Vector3(-0.95, 2.95, -0.05), foot + Vector3(1.05, 3.25, 0.10), 0.045, Color("8a6a52"), 6)
	m.stuff = "rope"
	var top := foot + Vector3(0.04, 4.35, 0.03)
	m.tube([top, top.lerp(hull(0.02, 0.0), 0.5) + Vector3(0, -0.35, 0), hull(0.02, 0.0) + Vector3(0, 0.75, 0)], [0.017, 0.017, 0.017], Color("d3b584"), 5, 12)
	m.tube([top, top + Vector3(0.24, -1.3, -0.28), top + Vector3(0.18, -2.5, -0.35)], [0.017, 0.017, 0.012], Color("d3b584"), 5, 10)
	return m


static func _coat(m: MeshKit, k: int) -> Color:
	return m.vary(Color("e9dcc0") if k == STRAKES - 1 else PAINT.lerp(WOOD, [0.75, 0.55, 0.35, 0.12, 0.22][k]), 0.05)


## One plank between two lines round the hull, from `u0` to `u1`. Its upper edge lies under the next.
static func _plank(m: MeshKit, u0: float, u1: float, a0: float, a1: float, c: Color) -> void:
	var worn := m.vary(WOOD, 0.07)  # Paint outside, bare wood inside.
	var across := [a0, a1, a1, a0, a0]
	var out := [0.050, 0.022, -0.022, 0.004, 0.050]
	m.surf(4, maxi(3, roundi((u1 - u0) * 16.0)), func(r: float, v: float) -> Vector3: return hull(lerpf(u0, u1, v), across[roundi(r * 4.0)], out[roundi(r * 4.0)]),
		func(r: float, _v: float, _p: Vector3) -> Color: return c if roundi(r * 4.0) % 4 < 2 else worn, true)


## A rag of the last sail, that moves in the wind.
static func rag() -> MeshKit:
	var m := MeshKit.new(78)
	m.stuff = "cloth"
	var foot := hull(0.40, 0.0, -0.05)
	m.surf(22, 6, func(u: float, v: float) -> Vector3:
		var low := 1.55 - 1.05 * u + 0.16 * sin(u * 23.0) + 0.10 * sin(u * 41.0 + 1.0)  # Torn along the foot.
		return foot + Vector3(-0.90 + u * 1.85, 2.93 + u * 0.28 - v * low, 0.02 + (0.20 * sin(u * 5.0 + v * 2.0) + 0.16) * sin(v * 2.2)),
		func(u: float, _v: float, _p: Vector3) -> Color: return Color("e0633f").lerp(Color("f2d3ac"), 0.75 if int(u * 6.0) % 2 else 0.05), false, false, func(_u: float, v: float) -> float: return v * 0.10)
	return m


## What has collected in it, on the low side: glass floats in a net, a crate, a coil of rope.
static func washed_in() -> MeshKit:
	var m := MeshKit.new(79)
	m.stuff = "smooth"
	for f: Array in [[Vector3(-0.95, 0.17, 0.05), 0.19, "4fb9a8"], [Vector3(-0.66, 0.13, 0.20), 0.14, "3f7fb8"], [Vector3(-0.74, 0.12, -0.18), 0.13, "8fd0a0"]]:
		m.ball(f[0], Vector3.ONE * float(f[1]), Color(f[2]), 14, 10)
	m.stuff = "rope"
	for i in 3:
		var ring := []
		for j in 13:
			var a := j * TAU / 12.0
			ring.append(Vector3(-0.95, 0.17, 0.05) + Basis(Vector3(1, 0, 0.3).normalized(), i * 1.05) * Vector3(cos(a), 0, sin(a)) * 0.198)
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.010), Color("e2cfa4"), 4, 16)
	for i in 4:
		var ring := []
		for j in 13:
			var a := j * TAU / 12.0
			ring.append(Vector3(-1.65 + cos(a) * (0.26 - i * 0.012), 0.04 + i * 0.05, 0.05 + sin(a) * (0.26 - i * 0.012)))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.030), Color("d3b584"), 5, 16)
	m.stuff = "wood"
	var at := Vector3(1.15, 0.20, 0.1)
	for i in 3:
		m.box(at + Vector3(0, -0.12 + i * 0.13, -0.20), Vector3(0.58, 0.11, 0.03), m.vary(PALE, 0.06))
		m.box(at + Vector3(0, -0.12 + i * 0.13, 0.20), Vector3(0.58, 0.11, 0.03), m.vary(PALE, 0.06))
		m.box(at + Vector3(-0.28, -0.12 + i * 0.13, 0), Vector3(0.03, 0.11, 0.40), m.vary(PALE, 0.06))
		m.box(at + Vector3(0.28, -0.12 + i * 0.13, 0), Vector3(0.03, 0.11, 0.40), m.vary(PALE, 0.06))
	return m
