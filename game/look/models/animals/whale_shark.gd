extends RefCounted
## A whale shark: the largest fish there is, broad and flat in front, ridged along its sides, and spotted in rows between pale bars.

const KINDS := [
	{"id": "blue", "name": "Blue-grey", "back": "566270", "low": "6b7783", "belly": "f1ede2", "mark": "dfe3dc", "big": 1.0},
	{"id": "brown", "name": "Brown-grey", "back": "6b6054", "low": "7d7264", "belly": "f0e9da", "mark": "e6ddc8", "big": 1.0},
	{"id": "pale", "name": "Dusty", "back": "8d969a", "low": "9da5a6", "belly": "f4f0e6", "mark": "f3f0e6", "big": 0.95},
	{"id": "dark", "name": "Dark, large-spotted", "back": "323943", "low": "434b56", "belly": "ebe7dc", "mark": "ebe8dc", "big": 1.5},
]
const ABOUT := {"size": 3.4, "coat": "wet_skin", "speed": 0.7, "gait": "swim", "wave": 0.10, "beat": 0.32, "swims": true, "reach": 1.0}

## The body from the tail to the snout: z, middle height, half width, up, down.
const BODY := [
	[-1.36, 0.045, 0.036, 0.050, 0.046], [-1.12, 0.035, 0.078, 0.075, 0.070], [-0.80, 0.020, 0.135, 0.135, 0.130], [-0.40, 0.005, 0.215, 0.215, 0.195],
	[0.05, 0.0, 0.285, 0.255, 0.235], [0.50, 0.0, 0.318, 0.245, 0.235], [0.95, 0.005, 0.330, 0.190, 0.175], [1.27, 0.005, 0.322, 0.135, 0.060], [1.45, 0.002, 0.278, 0.090, 0.034], [1.55, -0.004, 0.185, 0.048, 0.020],
]


static func _row(v: float) -> Array:
	var x := clampf(v, 0.0, 1.0) * (BODY.size() - 1)
	var i := mini(int(x), BODY.size() - 2)
	var out := []
	for j in 5:
		var a: float = BODY[i][j]
		var b: float = BODY[i + 1][j]
		var before: float = BODY[i - 1][j] if i > 0 else a * 2.0 - b
		var after: float = BODY[i + 2][j] if i + 2 < BODY.size() else b * 2.0 - a
		out.append(cubic_interpolate(a, b, before, after, x - i))
	return out


## Which v is at this z.
static func _at(z: float) -> float:
	var low := 0.0
	var high := 1.0
	for i in 14:
		var v := (low + high) * 0.5
		if float(_row(v)[0]) < z:
			low = v
		else:
			high = v
	return low


## A place on the skin. `round_` is degrees from the top of the back, + towards +x, and 90 is the side.
static func skin(v: float, round_: float, proud := 0.0) -> Vector3:
	var r := _row(v)
	var t := deg_to_rad(round_)
	var up := cos(t)
	# Three ridges run along each side, and one down the back.
	var ridge := 0.0
	for at: float in [0.0, 32.0, 56.0, 80.0]:
		ridge += maxf(0.0, 1.0 - absf(absf(round_) - at) / 12.0)
	ridge *= 0.055 * smoothstep(0.98, 0.70, v) * smoothstep(0.0, 0.12, v)
	var k := 1.0 + ridge
	return Vector3(sin(t) * (float(r[2]) * k + proud), float(r[1]) + up * (float(r[3] if up > 0.0 else r[4]) * k + proud), r[0])


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var low := Color(k.low)
	var belly := Color(k.belly)
	var mark := Color(k.mark)
	var big: float = k.big
	var m := a.kit
	a.joint("body", Vector3(0, 0, 0.55))
	# Swings from the shoulders back to the tail.
	var path := [Vector3(0, 0, 0.25), Vector3(0, 0, -0.25), Vector3(0, 0, -0.70), Vector3(0, 0, -1.10), Vector3(0, 0, -1.60)]
	a.bend("spine", path, "body")
	var angles := [0.0, 16.0, 32.0, 44.0, 56.0, 68.0, 80.0, 98.0, 126.0, 180.0]
	var n: int = angles.size() - 1
	m.surf(n * 2, 17, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n * 2)
		var angle: float = angles[i] if i <= n else -angles[n * 2 - i]
		if v < 0.001 or v > 0.999:  # The ends close.
			var end := skin(v, angle)
			return Vector3(end.x * 0.05, float(_row(v)[1]) + (end.y - float(_row(v)[1])) * 0.05, end.z)
		return skin(clampf((v * 17.0 - 1.0) / 15.0, 0.0, 1.0), angle), func(_u: float, v: float, p: Vector3) -> Color:
		var r := _row(clampf((v * 17.0 - 1.0) / 15.0, 0.0, 1.0))
		var up := (p.y - float(r[1])) / float(r[3] if p.y > float(r[1]) else r[4])
		var under := belly.lerp(Color("2a2023"), smoothstep(1.02, 1.16, p.z))  # In front it is the roof of the mouth.
		return under.lerp(low.lerp(back, smoothstep(0.0, 0.7, up)), smoothstep(-0.52, -0.28, up)), true)
	# The checkerboard: a pale bar, then a row of spots, over and over, and closer and smaller on the head.
	for i in 10:
		var z := -1.02 + i * 0.20
		_bar(m, _at(z), mark.lerp(back, 0.30), 0.0065)
		for j in 5:
			for s: float in [-1.0, 1.0]:
				if j == 0 and s < 0.0:
					continue
				_spot(m, _at(z + 0.10), (j * 24.0 - 5.0 * float(j == 4)) * s, lerpf(0.020, 0.030, smoothstep(-1.0, 0.0, z)) * big * (0.9 + 0.2 * _some(i * 9.0 + j)), mark)
	for i in 6:
		for j in 6:
			for s: float in [-1.0, 1.0]:
				var angle := (j + 0.5 * (i % 2)) * 16.0
				if (angle < 2.0 and s < 0.0) or angle > 80.0:
					continue
				_spot(m, _at(1.02 + i * 0.078), angle * s, 0.0155 * minf(big, 1.25) * (0.85 + 0.3 * _some(i * 5.0 + j + s)), mark, 6)
	# Gills: five long slits over the root of the fin.
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var v := _at(0.70 + i * 0.058)
			m.surf(4, 1, func(u: float, w: float) -> Vector3: return skin(v + (w - 0.5) * 0.006 * sin(PI * clampf(u, 0.04, 0.96)), lerpf(72.0, 112.0, u) * s, 0.007), back.darkened(0.45), false, false)
	# Mouth: a wide dark slot across the very front, and a jaw that drops.
	a.joint("jaw", Vector3(0, -0.03, 1.16), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, -0.052, 1.06), Vector3(0, -0.052, 1.27), Vector3(0, -0.044, 1.45), Vector3(0, -0.036, 1.560)], [Vector3(0.290, 0.030, 0.098), Vector3(0.312, 0.022, 0.082), Vector3(0.264, 0.018, 0.056), Vector3(0.166, 0.012, 0.026)],
			func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(Color("2a2023"), smoothstep(0.15, 0.55, Figure.up_of(u))), 10, 4, Vector3.RIGHT, 0.12)
	a.on("body")
	m.glow = 0.0
	a.eyes(Vector3(0.299, 0.012, 1.325), 0.030, null, Vector3(0.95, 0.10, 0.30), 0.66, "body")
	# Side fins, long and swept.
	for s: float in [-1.0, 1.0]:
		a.joint("fin_l" if s < 0.0 else "fin_r", Vector3(0.26 * s, -0.10, 0.60), "body")
		a.loft([Vector3(0.20 * s, -0.095, 0.60), Vector3(0.44 * s, -0.150, 0.49), Vector3(0.66 * s, -0.205, 0.31), Vector3(0.80 * s, -0.245, 0.11)], [Vector2(0.185, 0.034), Vector2(0.150, 0.024), Vector2(0.095, 0.014), Vector2(0.022, 0.006)],
				func(u: float, _v: float, _p: Vector3) -> Color: return belly.lerp(back, smoothstep(-0.2, 0.2, -Figure.up_of(u) * s)), 8, 5, Vector3(0, 0, 1))
		for q: Vector3 in [Vector3(0.36, 0.05, 0.022), Vector3(0.40, -0.06, 0.020), Vector3(0.50, 0.03, 0.019), Vector3(0.54, -0.06, 0.016), Vector3(0.62, 0.0, 0.015)]:
			var y := lerpf(-0.128, -0.196, (q.x - 0.34) / 0.30) + 0.021 - (q.x - 0.34) * 0.022 - q.y * q.y * 1.4
			_disc(m, Vector3(q.x * s, y + 0.013, lerpf(0.555, 0.345, (q.x - 0.34) / 0.30) + q.y), Vector3(0.18 * s, 1, 0), q.z * big * 1.1, mark)
	# Back fins, hip fins, and the tall tail.
	a.on("spine_2")
	_upright(a, [Vector3(0, 0.160, -0.36), Vector3(0, 0.330, -0.46), Vector3(0, 0.460, -0.585)], [Vector2(0.036, 0.170), Vector2(0.020, 0.115), Vector2(0.006, 0.030)], back)
	for s: float in [-1.0, 1.0]:
		for q: Vector3 in [Vector3(0.255, -0.36, 0.020), Vector3(0.250, -0.46, 0.017), Vector3(0.330, -0.44, 0.017), Vector3(0.390, -0.53, 0.013)]:
			_disc(m, Vector3(s * (lerpf(0.031, 0.013, (q.x - 0.22) / 0.2) + 0.007), q.x, q.y), Vector3(s, 0.1, 0), q.z * big, mark)
	a.on("spine_3")
	_upright(a, [Vector3(0, 0.085, -0.86), Vector3(0, 0.180, -0.93), Vector3(0, 0.235, -1.00)], [Vector2(0.020, 0.080), Vector2(0.012, 0.050), Vector2(0.004, 0.014)], back)
	_upright(a, [Vector3(0, -0.065, -0.92), Vector3(0, -0.145, -0.98), Vector3(0, -0.190, -1.03)], [Vector2(0.018, 0.065), Vector2(0.010, 0.040), Vector2(0.004, 0.012)], low)
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.10 * s, -0.080, -0.60), Vector3(0.19 * s, -0.130, -0.69), Vector3(0.23 * s, -0.155, -0.78)], [Vector2(0.080, 0.016), Vector2(0.050, 0.010), Vector2(0.014, 0.004)], low, 6, 2, Vector3(0, 0, 1))
	a.on("spine_4")
	_upright(a, [Vector3(0, 0.020, -1.32), Vector3(0, 0.190, -1.43), Vector3(0, 0.390, -1.58), Vector3(0, 0.590, -1.76)], [Vector2(0.032, 0.105), Vector2(0.022, 0.092), Vector2(0.014, 0.066), Vector2(0.004, 0.014)], back)
	_upright(a, [Vector3(0, 0.060, -1.32), Vector3(0, -0.090, -1.40), Vector3(0, -0.230, -1.49), Vector3(0, -0.350, -1.60)], [Vector2(0.030, 0.095), Vector2(0.020, 0.078), Vector2(0.012, 0.050), Vector2(0.004, 0.012)], back)
	for s: float in [-1.0, 1.0]:
		for q: Vector3 in [Vector3(0.16, -1.40, 0.017), Vector3(0.24, -1.49, 0.016), Vector3(0.33, -1.53, 0.014), Vector3(0.43, -1.63, 0.012), Vector3(-0.10, -1.42, 0.014), Vector3(-0.19, -1.47, 0.012)]:
			_disc(m, Vector3(s * (0.028 - 0.017 * absf(q.x)), q.x, q.y), Vector3(s, 0, 0), q.z * big, mark)


## A fin that stands on edge.
static func _upright(a: Animal, path: Array, sizes: Array, color: Color) -> void:
	a.loft(path, sizes, color, 6, path.size() * 2 - 4 if path.size() == 3 else 5)


static func _some(n: float) -> float:
	return fposmod(sin(n * 78.233 + 3.7) * 43758.5453, 1.0)


## A round spot on the skin. It shines as the skin under it does, so that it looks painted on.
static func _spot(m: MeshKit, v: float, angle: float, size: float, color: Color, sides := 7) -> void:
	var r := _row(v)
	var long := absf(float(_row(minf(v + 0.02, 1.0))[0]) - float(_row(v - 0.02)[0])) / 0.04
	var wide := (float(r[2]) + float(r[3])) * 0.5 * TAU / 360.0
	var from := m.points.size()
	for i in sides:
		var t := (i + 0.5) * TAU / sides
		m._point(skin(v + cos(t) * size / long, angle + sin(t) * size / wide, 0.0085), Vector3.UP, color, 0.0)
	_fan(m, from)
	_out(m, from, (sides - 2) * 3, r)


## A flat round spot, facing along `out`.
static func _disc(m: MeshKit, at: Vector3, out: Vector3, size: float, color: Color) -> void:
	var from := m.points.size()
	var x := out.normalized().cross(Vector3(0, 0, 1)).normalized()
	for i in 6:
		m._point(at + (x * cos(i * TAU / 6.0) + Vector3(0, 0, 1) * sin(i * TAU / 6.0)) * size, out, color, 0.0)
	_fan(m, from)
	_wind(m, 12)


static func _fan(m: MeshKit, from: int) -> void:
	for i in range(from + 1, m.points.size() - 1):
		m.indices.append_array([from, i, i + 1])


## A thin pale bar over the back, from one side to the other.
static func _bar(m: MeshKit, v: float, color: Color, half: float) -> void:
	var from := m.points.size()
	var start := m.indices.size()
	m.surf(10, 1, func(u: float, w: float) -> Vector3:
		var i := roundi(u * 10.0) - 5  # The same angles as the body has points at, so that it never dips under.
		return skin(v + (w - 0.5) * half, [0.0, 16.0, 32.0, 44.0, 56.0, 80.0][absi(i)] * signi(i), 0.0075), color, false, false)
	_out(m, from, m.indices.size() - start, _row(v))


## Lays normals and triangles so that they face away from the middle of the body, and shine as the skin under them.
static func _out(m: MeshKit, from: int, count: int, r: Array) -> void:
	for i in range(from, m.points.size()):
		var p := m.points[i]
		var tall: float = r[3] if p.y > float(r[1]) else r[4]
		m.normals[i] = Vector3(p.x / (float(r[2]) * float(r[2])), (p.y - float(r[1])) / (tall * tall), 0).normalized()
	_wind(m, count)


## Turns the last triangles the way that their normals say.
static func _wind(m: MeshKit, count: int) -> void:
	for i in range(m.indices.size() - count, m.indices.size(), 3):
		var a := m.points[m.indices[i]]
		var cross := (m.points[m.indices[i + 2]] - a).cross(m.points[m.indices[i + 1]] - a)
		if cross.dot(m.normals[m.indices[i]]) < 0.0:
			var was := m.indices[i + 1]
			m.indices[i + 1] = m.indices[i + 2]
			m.indices[i + 2] = was


static func swim(a: Animal, much: float, rate: float) -> void:
	a.ripple("spine", much, rate, 0.75, false, 0.45)
	a.tilt("body", Vector3(clampf(-a.climb * 0.3, -0.3, 0.3), 0.35 * much * sin(a.clock * TAU * rate + 0.4), 0))
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0, 0, s * (0.03 + 0.05 * sin(a.clock * 0.8))))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"habit":  # Tilts up to the surface, opens wide and lets the sea in, a gulp at a time.
			var k := smoothstep(0.0, 1.6, t)
			swim(a, 0.06, 0.26)
			a.tilt("body", Vector3(-0.30 * k, 0.10 * sin(t * 0.8) * k, 0))
			a.curl("spine", Vector3(-0.22 * k, 0, 0))
			a.slide("body", Vector3(0, 0.03 * sin(t * 1.3) * k, 0))
			a.tilt("jaw", Vector3(k * (0.40 + 0.12 * sin(t * 1.9)), 0, 0))
		"gentle":  # Slows, and rolls a little to have a look.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			swim(a, 0.09 - 0.05 * k, 0.28)
			a.tilt("all", Vector3(0, 0.12 * k, -0.36 * k))
			a.tilt("jaw", Vector3(0.05 * k, 0, 0))
			a.tilt("fin_l", Vector3(0, 0, -0.22 * k))
		"sleep":
			a.shut = true
			swim(a, 0.03, 0.14)
		"wary":
			swim(a, 0.05, 0.3)
		"go", "run":
			swim(a, 0.14 if what == "go" else 0.17, 0.36 if what == "go" else 0.55)
		_:
			swim(a, 0.10, 0.28)
