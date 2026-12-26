class_name OldShell
extends RefCounted
## Somebody's old shell, half sunk in Grass Shoulder: its last whorl with a garden on top, a spire behind that, and the
## top of a mouth showing at the front. Under turf it is a hill, a little too even for one. `c` is its middle on the ground.

const TOP := 3.70  ## Where the garden is.
const RIM := 3.62  ## How far the garden reaches from the middle.
const RINGS := 3.0  ## How many times the coil shows on the last whorl.
const SPIRE := [Vector3(-2.0, 1.5, -4.5), Vector3(-5.4, 7.0, -7.6), 2.75]  ## Where it leaves the whorl, its point, and how far from its middle it starts.
const COILS := 4
const SHRINK := 0.60  ## Each coil is this much of the one before.
const MOUTH := Vector3(-0.55, 0, 0.835)  ## Which way it faces.
const COVER := {"hidden": 0.94, "wild": 0.62, "clear": 0.34}  ## How much turf is on it.


## The shell goes into `m`, and the grass on it into `soft`, which throws no shadow.
static func draw(m: MeshKit, soft: MeshKit, c: Vector3, how: String) -> void:
	m.keep_shape = true
	soft.keep_shape = true
	m.glow = -1.75 if how == "hidden" else 0.0
	m.stuff = "moss" if how == "hidden" else "spiral_shell"
	_whorl(m, c, how)
	_spire(m, c, how)
	_jambs(m, c, how)
	_mouth(m, c, how)
	m.glow = -1.75
	m.stuff = "grass"
	m.surf(48, 4, func(u: float, v: float) -> Vector3:  # Level right to the edge, or the corners of the square ground under it show.
		var a := u * TAU
		var k := roundi(v * 4.0)
		var far: float = [0.0, 0.5, 0.97, 1.0, 1.02][k] * RIM * 0.98
		if k > 1 and how != "clear":  # Grass doesn't end in a circle.
			far += 0.07 + 0.05 * sin(a * 5.0 + 1.0) + 0.05 * sin(a * 13.0)
		var short := 1.0 if sin(a) < 0.0 else 0.66 + 0.34 * float(absf(cos(a)) > 0.3)  # Cut away for the stair.
		return c + Vector3(cos(a) * far, TOP + [0.067, 0.067, 0.067, 0.045, -0.05][k], sin(a) * far * short),
		func(_u: float, v: float, p: Vector3) -> Color:
			var green := Color("8f7f50").lerp(Color("8d9150"), 0.5 + 0.35 * sin(p.x * 2.1) * cos(p.z * 1.7))
			return green.lerp(Color("d0b878"), 0.25 + 0.55 * smoothstep(0.35, 0.8, v)), true)  # Dry at the edge, like the steps below.
	m.stuff = ""
	m.glow = 0.0
	if not Shore.bare:
		_grass(soft, c, how)


## How far along a line of sight the side of the shell or of its spire is, or INF. The garden on top and the stair up to
## it are ground to walk on, so they don't count.
static func along(c: Vector3, origin: Vector3, ray: Vector3) -> float:
	var from: Vector3 = c + SPIRE[0]
	var axis: Vector3 = SPIRE[1] - SPIRE[0]
	for i in 400:
		var p := origin + ray * i * 0.2
		if p.y < 0.0:
			return INF
		var t := (p - from).dot(axis) / axis.length_squared()
		if t > 0.0 and t < 1.0 and (p - from - axis * t).length() < SPIRE[2] * (1.0 - t):
			return i * 0.2
		var gap := Vector2(p.x - c.x, p.z - c.z).length()
		if p.y < TOP and gap < _wide(asin(p.y / TOP) / (PI * 0.5)):
			var before := p - ray * 0.2
			return INF if before.y >= TOP else i * 0.2
	return INF


## How high the shell or its spire stands over a point on the ground, or 0 beside them.
static func high(c: Vector3, x: float, z: float) -> float:
	var top := TOP * sin(pow(clampf((4.70 - Vector2(x - c.x, z - c.z).length()) / (4.70 - RIM), 0.0, 1.0), 1.0 / 1.9) * PI * 0.5)
	var from: Vector3 = c + SPIRE[0]
	var axis: Vector3 = SPIRE[1] - SPIRE[0]
	var flat := Vector2(axis.x, axis.z)
	var gap := Vector2(x - from.x, z - from.z)
	if absf(gap.cross(flat)) / flat.length() < SPIRE[2] and gap.length() < flat.length() + SPIRE[2]:
		for i in 10:
			var t := i / 10.0
			var r: float = SPIRE[2] * (1.0 - t)
			var off := (gap - flat * t).length()
			if off < r:
				top = maxf(top, from.y + axis.y * t + sqrt(r * r - off * off))
	return top


static func _wide(k: float) -> float:
	return lerpf(4.70, RIM, pow(k, 1.9))


## Shell where the turf lets it show: cream, with a broken rust band along the coil. `f` is how far across the coil this
## is, from one seam to the next, and `up` how much it faces the sky, which is where turf settles.
static func _paint(a: float, f: float, up: float, p: Vector3, how: String) -> Color:
	var flame := sin(a * 9.0 + f * 5.0) * 0.12
	var shell := Color("e2d8c8").lerp(Color("c9a48c"), 0.35 * smoothstep(0.5, 1.0, sin(a * 31.0 + f * 3.0)))
	shell = shell.lerp(Color("a4604a"), smoothstep(0.34, 0.42, f + flame) * smoothstep(0.66, 0.58, f + flame))
	shell = shell.lerp(Color("7e6a66"), 0.75 * smoothstep(0.86, 0.99, f) + 0.75 * smoothstep(0.10, 0.0, f))
	var patch := sin(p.x * 2.1 + p.z * 1.3) * cos(p.z * 1.9 - p.y) + 0.5 * sin(p.x * 5.3 - p.y * 4.1) * cos(p.z * 4.7)
	var turf := Color("8f8c58").lerp(Color("d3c490"), clampf(0.45 + 0.5 * patch + 0.3 * up, 0.0, 1.0))
	turf = turf.darkened(0.50 * smoothstep(0.80, 0.98, f) + 0.30 * smoothstep(0.12, 0.0, f) + 0.12 * smoothstep(0.4, -0.4, up))
	var much: float = COVER[how]
	return shell.lerp(turf, smoothstep(0.30, 0.55, much + 0.30 * patch * (1.0 - much) + 0.55 * up * much - 0.75 * (1.0 - much)))


static func _whorl(m: MeshKit, c: Vector3, how: String) -> void:
	var rows := 22.0
	m.surf(54, 26, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := v * 26.0 / rows
		var r := 0.0
		var y := TOP + 0.03
		if k <= 1.0:
			var f := fposmod(k * RINGS + u, 1.0)
			r = _wide(k) + (0.34 * pow(sin(PI * f), 0.7) - 0.22) * (1.0 - 0.6 * k) + 0.03 * sin(a * 23.0) * (1.0 - k)
			y = lerpf(-0.7, TOP, sin(k * PI * 0.5))
		else:
			r = RIM * [0.96, 0.6, 0.3, 0.0][clampi(roundi((k - 1.0) * rows) - 1, 0, 3)]
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if absf(p.x) < 0.75 and p.z > 0.0:  # Cut away for the stair.
			p.z = minf(p.z, 2.42)
		return c + p,
		func(u: float, v: float, p: Vector3) -> Color:
			var k := v * 26.0 / rows
			if k > 1.0:
				return Color("8f7f50")
			return _paint(u * TAU, fposmod(k * RINGS + u, 1.0), smoothstep(0.45, 1.0, k), p, how), true)


## Each coil sits on the one before, so the rows run along the seam and it stays a clean line.
static func _spire(m: MeshKit, c: Vector3, how: String) -> void:
	var axis: Vector3 = (SPIRE[1] - SPIRE[0]).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	var over := side.cross(axis)
	var each := 7
	var last := pow(SHRINK, COILS + 1.0)
	var place := func(u: float, v: float) -> Vector3:
		var w := v * COILS
		var f := fposmod(w, 1.0)
		var q := maxf(0.0, (pow(SHRINK, w + u) - last) / (1.0 - last))
		var out := side * cos(u * TAU) + over * sin(u * TAU)
		return c + SPIRE[1].lerp(SPIRE[0], q) + out * SPIRE[2] * q * (0.84 + 0.30 * pow(sin(PI * f), 0.6))
	m.surf(28, COILS * each, place, func(u: float, v: float, p: Vector3) -> Color:
		var f := fposmod(v * COILS, 1.0)
		var up := clampf(0.55 * sin(u * TAU) + 0.7 * (f - 0.35), -1.0, 1.0)
		return _paint(u * TAU, f, up, p, how), true)


## Sunk to the middle. What grew over it, and the door behind that, are in vane_models.gd.
static func _mouth(m: MeshKit, c: Vector3, how: String) -> void:
	var side := MOUTH.cross(Vector3.UP)
	var middle := c + MOUTH * 4.72 + Vector3(0, 1.30, 0)
	var lip := []
	var thick := []
	for i in 11:
		var a := lerpf(-0.25, PI + 0.25, i / 10.0)
		lip.append(middle + side * cos(a) * 1.12 + Vector3(0, sin(a) * 1.16, 0) - MOUTH * 0.26 * sin(a))
		thick.append(0.17 + 0.09 * sin(a))
	m.tube(lip, thick, Color("8f8a4c") if how == "hidden" else Color("ecdccb"), 8, 18)
	var before := m.glow
	m.glow = -1.75
	m.surf(18, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		return middle - MOUTH * (0.16 + 0.24 * maxf(0.0, sin(a)) * v) + side * cos(a) * 1.10 * v + Vector3(0, sin(a) * 1.14 * v, 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("1f1a1e").lerp(Color("5a4640"), smoothstep(0.75, 1.0, v)), true)
	m.glow = before


## The broken edges either side of the stair, rounded off.
static func _jambs(m: MeshKit, c: Vector3, how: String) -> void:
	for side: float in [-1.0, 1.0]:
		var path := []
		for i in 9:
			var k := lerpf(0.10, 1.0, i / 8.0)
			path.append(c + Vector3(side * 0.80, lerpf(-0.7, TOP, sin(k * PI * 0.5)) - 0.10 * smoothstep(6.0, 8.0, i), sqrt(pow(_wide(k) - 0.02, 2.0) - 0.64)))
		path.append(c + Vector3(side * 0.80, TOP - 0.10, 2.35))
		m.tube(path, [0.17, 0.16, 0.16, 0.15, 0.15, 0.14, 0.14, 0.14, 0.13, 0.12], func(u: float, v: float, p: Vector3) -> Color:
			return _paint(v * 3.0, 0.2 + 0.1 * sin(u * TAU), 0.4 * v, p, how), 7, 16)


## Where turf or a ledge ends, grass hangs over in handfuls: `root` on the edge, `out` away from the shell.
static func _handful(m: MeshKit, root: Vector3, out: Vector3, long: float) -> void:
	var side := Vector3(-out.z, 0, out.x)
	for i in 6:
		var x := (i - 2.5) / 2.5
		ShoulderModels.hang(m, root + side * x * 0.17, (out + side * x * 0.25).normalized(), long * (1.0 - 0.45 * absf(x)) * m.rng.randf_range(0.8, 1.15), 0.034)


static func _grass(m: MeshKit, c: Vector3, how: String) -> void:
	var axis: Vector3 = (SPIRE[1] - SPIRE[0]).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	for i: int in {"hidden": 42, "wild": 30, "clear": 14}[how]:  # Over the rim, and from a ledge below it.
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		if absf(out.x) * RIM < 1.1 and out.z > 0.0:
			continue
		var low := i % 3 == 0 and how != "clear"
		_handful(m, c + out * (4.50 if low else 3.62) + Vector3(0, 1.95 if low else TOP - 0.05, 0), out, m.rng.randf_range(0.45, 1.05))
	for i: int in {"hidden": 16, "wild": 11, "clear": 3}[how]:  # In the seam of the spire.
		var u := fposmod(i * 0.382, 1.0)
		var q := pow(SHRINK, 1.0 + i % 2 + u)
		var out := side * cos(u * TAU) + side.cross(axis) * sin(u * TAU)
		_handful(m, c + SPIRE[1].lerp(SPIRE[0], q) + out * SPIRE[2] * q * 0.92, Vector3(out.x, 0, out.z).normalized(), m.rng.randf_range(0.6, 1.0) * (0.35 + q))
	if how == "clear":
		return
	for i in 26 if how == "hidden" else 16:  # The garden, gone to grass.
		var a := i * 2.4
		var r := 0.62 * sqrt(i)
		m.xf = Transform3D(Basis(Vector3.UP, m.rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * m.rng.randf_range(0.7, 1.0)), c + Vector3(cos(a) * r, TOP + 0.04, sin(a) * r))
		ShoulderModels.swathe(m, i % 3)
	m.xf = Transform3D.IDENTITY
	for i in 58:  # And standing along the edge in clumps, so that from behind it ends as grass does.
		var a := i * TAU / 58.0
		var out := Vector3(cos(a), 0, sin(a))
		if absf(out.x) * RIM < 1.1 and out.z > 0.0 or sin(a * 7.0) + 0.6 * sin(a * 3.0 + 1.0) < -0.5:
			continue
		m.tuft(c + out * (RIM - m.rng.randf_range(-0.04, 0.30)) + Vector3(0, TOP + 0.03, 0), 5, m.rng.randf_range(0.20, 0.44), Color("a8925a"), Color("ead592"), 0.03, 0.9)
