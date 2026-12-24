extends RefCounted
## Doris, a wombat: broader and rounder than the others, with earth on her nose and paws, a nick in one ear, and an apron with a
## trowel in its pocket. She is always half way through something.

const FROM := ["wombat"]
const KINDS := [{"id": "doris", "name": "Doris", "back": "7a6350", "belly": "a58d74", "face": "8b715b", "muzzle": "7c6452", "nose": "33292b", "ear": "604a3c"}]
const ABOUT := {"size": 0.66, "coat": "fur", "speed": 0.50, "stride": 0.34, "gait": "walk", "reach": 0.5,
	"face": {"yaw": 0.42, "top": 0.02, "slant": 0.24, "smile": 0.06},
	"acts": ["dig", "sit", "block", "peer", "pat"]}
const EARTH := Color("c9a069")
const APRON := Color("74523c")
const LEGS := ["leg_fl", "leg_fr", "leg_bl", "leg_br"]
## The barrel of her, from behind to the front: where its middle is, and how far it reaches to the side, up and down.
const BARREL := [[Vector3(0, 0.168, -0.225), Vector3(0.140, 0.130, 0.122)], [Vector3(0, 0.178, -0.140), Vector3(0.186, 0.166, 0.140)],
	[Vector3(0, 0.178, -0.035), Vector3(0.192, 0.168, 0.142)], [Vector3(0, 0.184, 0.064), Vector3(0.170, 0.150, 0.132)], [Vector3(0, 0.208, 0.150), Vector3(0.122, 0.110, 0.108)]]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var muzzle := Color(k.muzzle)
	var m := a.kit
	a.joint("body", Vector3(0, 0.170, -0.110))
	a.joint("head", Vector3(0, 0.222, 0.108), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.080, 0.180, p.z))
	a.loft(BARREL.map(func(b: Array) -> Vector3: return b[0]), BARREL.map(func(b: Array) -> Vector3: return b[1]),
			func(u: float, _v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return belly.lerp(back, smoothstep(-0.85, -0.15, up)).darkened(0.10 * smoothstep(0.4, 1.0, up)), 14, 9)
	_apron(a)
	# Head: broad and round in the cheeks, square in front.
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.226, 0.095), Vector3(0, 0.232, 0.175), Vector3(0, 0.213, 0.242), Vector3(0, 0.200, 0.284)],
			[Vector2(0.114, 0.102), Vector3(0.138, 0.103, 0.108), Vector3(0.119, 0.082, 0.090), Vector3(0.087, 0.064, 0.066)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(back.lerp(face, smoothstep(0.20, 0.45, v)), smoothstep(-0.85, -0.20, up)).lerp(muzzle, smoothstep(0.60, 0.90, v))
				var dust := smoothstep(0.255, 0.300, p.z + 0.012 * sin(p.x * 95.0 + 1.0) + 0.008 * sin(p.y * 140.0))
				return c.lerp(EARTH, 0.70 * dust * smoothstep(0.75, 0.2, absf(up - 0.25))), 14, 9)
	# A broad nose with earth on top of it. She has just had it in something.
	a.loft([Vector3(0, 0.256, 0.296), Vector3(0, 0.235, 0.327), Vector3(0, 0.207, 0.337)], [Vector2(0.032, 0.013), Vector2(0.043, 0.018), Vector2(0.022, 0.012)],
			func(_u: float, _v: float, p: Vector3) -> Color: return Color(k.nose).lerp(EARTH.darkened(0.05), 0.9 * smoothstep(0.236, 0.250, p.y + 0.007 * sin(p.x * 150.0 + 0.7))), 9, 4)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.021, 0.222, 0.3465), Vector3(0.0080, 0.0065, 0.004), Color("191419"), 5, 3)
	for crumb: Array in [[Vector3(0.026, 0.258, 0.300), 0.0060], [Vector3(-0.060, 0.240, 0.283), 0.0060]]:
		m.ball(crumb[0], crumb[1], EARTH.lightened(0.05), 5, 3)
	Face.mouth(a, Vector3(0, 0.173, 0.3350), [Vector3(0.024, 0.166, 0.330), Vector3(0.053, 0.169, 0.314), Vector3(0.079, 0.183, 0.289)], 0.0056, Color("3b2b28"), Vector3(0.031, 0.019, 0.017))
	for s: float in [-1.0, 1.0]:
		_ear(a, s, Color(k.ear))
	a.on("head")
	Face.eyes(a, Vector3(0.079, 0.268, 0.226), 0.0325, {"lid": face.darkened(0.06), "iris": Color("6d4327"), "yaw": ABOUT.face.yaw})
	# Four stout legs, earth to the elbows in front.
	m.glow = 0.0
	for leg: String in LEGS:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := 0.078 if front else -0.150
		var x := 0.102 if front else 0.112
		a.joint(leg, Vector3(s * x, 0.125, z), "body")
		a.loft([Vector3(s * (x - 0.022), 0.135, z - 0.005), Vector3(s * (x + 0.006), 0.070, z), Vector3(s * (x + 0.010), 0.028, z + 0.020)], [Vector2(0.054, 0.064) if front else Vector2(0.062, 0.082), Vector2(0.058, 0.061), Vector2(0.054, 0.060)],
				func(u: float, v: float, _p: Vector3) -> Color:
					var c := back.darkened(0.18 * smoothstep(0.45, 0.9, v))
					return c.lerp(EARTH, (0.85 if front else 0.45) * smoothstep(0.50, 0.72, v + 0.05 * sin(u * TAU * 3.0))), 8, 5, Vector3.RIGHT, 0.5)
		for i in 3:
			var cx := s * (x + 0.010) + (i - 1) * 0.028
			m.tube([Vector3(cx, 0.022, z + 0.056), Vector3(cx, 0.008, z + 0.090)], [0.0120, 0.0040], Color("8d7a62"), 4, 1)


## The ear on the +x side has a nick out of its outer edge.
static func _ear(a: Animal, s: float, color: Color) -> void:
	var m := a.kit
	var base := Vector3(s * 0.088, 0.304, 0.142)
	var out := Vector3(s * 0.50, 0.86, -0.05).normalized()
	var across := out.cross(Vector3.BACK).normalized()
	var long := 0.064
	a.joint("ear_l" if s < 0 else "ear_r", base, "head")
	var from := m.points.size()
	a.loft([base - out * 0.012, base + out * long * 0.50, base + out * long], [Vector2(0.034, 0.018), Vector2(0.035, 0.013), Vector2(0.019, 0.008)], color, 9, 9, across)
	a.sheet(6, 5, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return base + out * long * lerpf(0.05, 0.94, v) + across * x * 0.035 * 0.70 * sin(PI * lerpf(0.30, 0.88, v)) + Vector3(0, 0, 0.0172 - 0.007 * x * x - 0.005 * v), Color("cfa190"))
	if s < 0.0:
		return
	var side := signf(across.x)  # Which way along `across` is out.
	for i in range(from, m.points.size()):
		var d := m.points[i] - base
		var up := d.dot(out) / long
		var x := d.dot(across) * side
		var bite := smoothstep(0.24, 0.0, absf(up - 0.70))
		m.points[i] -= across * side * maxf(0.0, x - lerpf(0.05, 0.004, bite))


## A place on her barrel. `angle` is radians round from under the belly, + towards +x.
static func _on(z: float, angle: float, proud: float) -> Vector3:
	var i := 0
	while i < BARREL.size() - 2 and z > BARREL[i + 1][0].z:
		i += 1
	var a: Vector3 = BARREL[i][0]
	var b: Vector3 = BARREL[i + 1][0]
	var t := clampf(inverse_lerp(a.z, b.z, z), 0.0, 1.0)
	var before: Array = BARREL[maxi(i - 1, 0)]
	var after: Array = BARREL[mini(i + 2, BARREL.size() - 1)]
	var c: Vector3 = a.cubic_interpolate(b, before[0], after[0], t)
	var r: Vector3 = (BARREL[i][1] as Vector3).cubic_interpolate(BARREL[i + 1][1], before[1], after[1], t)
	var up := -cos(angle)
	return Vector3(c.x + sin(angle) * (r.x + proud), c.y + up * ((r.y if up > 0.0 else r.z) + proud), z)


## A brown apron, buttoned round her: under the belly and up both sides, with a strap over the shoulders and one behind.
static func _apron(a: Animal) -> void:
	var m := a.kit
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.080, 0.180, p.z))
	m.stuff = "smooth"
	var hem := APRON.lerp(Color("c9ab7e"), 0.75)
	var high := func(z: float) -> float: return 2.02 - 0.22 * smoothstep(0.04, -0.12, z)
	m.surf(18, 6, func(u: float, v: float) -> Vector3:
		var z := lerpf(-0.105, 0.112, v)
		return _on(z, (u * 2.0 - 1.0) * float(high.call(z)), 0.007 + 0.0015 * sin(u * 40.0) * (1.0 - v)),
		func(u: float, v: float, _p: Vector3) -> Color: return hem if v < 0.10 or u < 0.03 or u > 0.97 else APRON.darkened(0.06 * sin(v * 17.0 + u * 9.0)), false, true)
	for z: float in [0.090, -0.082]:  # The straps, over the top.
		var path := []
		for i in 9:
			path.append(_on(z, lerpf(1.80, TAU - 1.80, i / 8.0), 0.006))
		m.tube(path, path.map(func(_p: Vector3) -> float: return 0.0085), APRON.darkened(0.18), 4, 9)
	for s: float in [-1.0, 1.0]:  # A button at the end of each strap.
		m.ball(_on(0.090, s * 1.86, 0.014), Vector3(0.007, 0.011, 0.011), Color("f0dfbd"), 6, 3)
	# A pocket on each side. In one a trowel, in the other a ball of string.
	for s: float in [-1.0, 1.0]:
		m.stuff = "smooth"
		m.surf(6, 5, func(u: float, v: float) -> Vector3:
			var z := lerpf(-0.078, 0.022, u)
			var bulge := sin(u * PI) * (0.010 + 0.014 * smoothstep(0.0, 0.8, v))
			return _on(z, s * lerpf(1.02, 1.66, v), 0.010 + bulge),
			func(_u: float, v: float, _p: Vector3) -> Color: return hem if v > 0.85 else APRON.lightened(0.07), false, true)
		m.stuff = "smooth"
		if s > 0.0:
			var low := _on(-0.034, 1.50, 0.013)
			var top := _on(-0.052, 2.06, 0.046)
			m.tube([low, low.lerp(top, 0.52)], [0.0060, 0.0055], Color("aab2b5"), 6, 1)
			m.tube([low.lerp(top, 0.46), low.lerp(top, 0.58), low.lerp(top, 0.85), top], [0.0085, 0.0110, 0.0118, 0.0085], Color("c4583f"), 6, 4)
		else:
			var at := _on(-0.026, -1.72, 0.010)
			m.stuff = "cloth"
			m.ball(at, 0.024, func(_u: float, _v: float, p: Vector3) -> Color: return Color("e6d3a4").darkened(0.14 * (0.5 + 0.5 * sin((p.y - at.y) * 520.0 + (p.z - at.z) * 260.0))), 7, 5)
	m.stuff = ""
	a.on("body")


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # A quick roll from side to side, nose down, on her way to the next thing.
			a.usual(what, t)
			var k := a.way / ABOUT.stride * TAU
			a.tilt("body", Vector3(0, 0.05 * sin(k - 0.6), 0.085 * sin(k)))
			a.tilt("head", Vector3(0.12, 0, -0.07 * sin(k)))
			a.slide("body", Vector3(0.006 * sin(k), 0.005 * absf(sin(k)), 0))
		"dig":  # Both front paws in turn, then a stop to see how it is coming along.
			var s := fposmod(t, 5.2)
			var at_it := Animal.during(s, 0.0, 3.8, 0.35)
			var beat := t * 13.0
			a.breathe()
			_down(a, 0.030 * at_it, 0.13 * at_it)
			a.tilt("body", Vector3(0, 0.035 * sin(beat) * at_it, 0.02 * sin(beat) * at_it))
			a.tilt("head", Vector3(0.24 * at_it - 0.10 * (1.0 - at_it), 0.05 * sin(beat) * at_it, 0.14 * (1.0 - at_it)))
			for i in 2:
				var x := sin(beat + i * PI) * at_it
				a.tilt("leg_fr" if i == 1 else "leg_fl", Vector3(-0.30 * at_it + 0.50 * x, 0, 0))
				a.slide("leg_fr" if i == 1 else "leg_fl", Vector3(0, 0.024 * maxf(0.0, -cos(beat + i * PI)) * at_it, 0.012 * at_it))
			for leg: String in ["leg_bl", "leg_br"]:
				a.tilt(leg, Vector3(0, 0, (0.10 if leg.ends_with("r") else -0.10) * at_it))
		"sit":  # Right back on her behind like somebody at a table, paws in her lap.
			_up(a, 1.0)
			a.glance("head", 0.30, 3.0, 0.08)
			a.watch("head", 0.3 * a.ease_)
			var tap := maxf(0.0, sin(t * 7.0)) * Animal.during(fposmod(t, 4.3), 1.0, 2.6, 0.2)
			a.tilt("leg_fr", Vector3(0.16 * tap, 0, 0))
		"block":  # Square and wide, and going nowhere.
			a.breathe("body", 0.022, 0.30)
			a.swell("body", Vector3(1.05, 1.0, 1.0))
			a.slide("body", Vector3(0, -0.006, 0))
			for leg: String in LEGS:
				var s := 1.0 if leg.ends_with("r") else -1.0
				a.tilt(leg, Vector3(-0.16 if leg[4] == "f" else 0.14, 0, 0.20 * s))
				a.slide(leg, Vector3(0, 0.006, 0))
			a.tilt("head", Vector3(-0.04, 0, 0))
			a.watch("head", 0.85, 0.7)
			var shift := Animal.during(fposmod(t, 6.0), 3.2, 4.4, 0.3)
			a.tilt("body", Vector3(0, 0, 0.030 * shift))
		"peer":  # Head low and out in front, looking from one side to the other.
			a.breathe("body", 0.014, 0.4)
			_down(a, 0.026, 0.07)
			a.slide("head", Vector3(0, -0.024, 0.030))
			a.tilt("head", Vector3(-0.02, 0, 0))
			a.glance("head", 0.55, 1.9, 0.10)
			a.watch("head", 0.35)
		"pat":  # Pats it flat with one paw, and looks at it.
			var s := fposmod(t, 3.6)
			var on := Animal.during(s, 0.2, 2.5, 0.25)
			var up := maxf(0.0, sin((s - 0.2) * 8.2)) * on
			a.breathe()
			_down(a, 0.012, 0.05)
			a.tilt("body", Vector3(0, 0, 0.055 * on))
			a.tilt("head", Vector3(0.26, 0.20 * on, 0.10 * on - 0.10 * (1.0 - on)))
			a.tilt("leg_fr", Vector3(-0.40 * on - 0.30 * up, 0, -0.055 * on))
			a.slide("leg_fr", Vector3(0, 0.010 * on + 0.045 * up, 0.010 * on))
		"habit":  # Starts to dig, thinks better of it, and pats it flat again.
			var s := fposmod(t, 9.0)
			act(a, "dig" if s < 3.6 else "pat", s if s < 3.6 else s - 3.6)
		"gentle":  # Sits back, and puts her head on one side.
			var k := Animal.during(t, 0.0, 3.8, 0.8)
			a.breathe("body", 0.02, 0.3)
			_up(a, k)
			a.tilt("head", Vector3(0, 0, 0.22 * k * sin(t * 1.6)))
			a.watch("head", 0.5 * k)
		"sleep":  # Flat out where she stopped.
			a.shut = true
			a.breathe("body", 0.03, 0.2)
			a.slide("body", Vector3(0, -0.032, 0))
			for leg: String in LEGS:
				a.slide(leg, Vector3(0, 0.030, 0))
				a.swell(leg, Vector3(1.0, 0.9, 1.0))
				a.tilt(leg, Vector3(0, 0, 0.10 if leg.ends_with("r") else -0.10))
			a.tilt("head", Vector3(0.14, 0, 0.10))
		_:
			a.usual(what, t)
			if what == "rest":  # A paw that would rather be doing something.
				var fuss := Animal.during(fposmod(a.clock, 5.3), 1.2, 2.5, 0.2)
				var scrape := sin(a.clock * 10.0) * fuss
				a.tilt("leg_fr", Vector3(-0.16 * fuss + 0.20 * scrape, 0, 0))
				a.slide("leg_fr", Vector3(0, 0.010 * fuss, 0))
				a.tilt("head", Vector3(0.12 * fuss, 0, 0))
			for i in 2:
				var beat := floorf(a.clock * (0.6 + 0.2 * i))
				a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0, 0.3 * a.chance(beat + i * 30.0), 0))


## Lower in front, with her feet still on the ground: `by` metres for the whole of her and `lean` radians forward.
static func _down(a: Animal, by: float, lean: float) -> void:
	a.slide("body", Vector3(0, -by * 0.4, 0))
	a.tilt("body", Vector3(lean, 0, 0))
	for leg: String in LEGS:
		var z := 0.188 if leg[4] == "f" else -0.040  # From the middle of her to the foot.
		a.tilt(leg, Vector3(-lean, 0, 0))
		a.slide(leg, Vector3(0, by * 0.4 + sin(lean) * z, 0))


## Back on her behind. `k` is how far.
static func _up(a: Animal, k: float) -> void:
	a.breathe("body", 0.014, 0.3)
	a.tilt("body", Vector3(-0.98 * k, 0, 0))
	a.slide("body", Vector3(0, 0.012 * k, -0.020 * k))
	a.tilt("head", Vector3(1.10 * k, 0, 0))
	a.slide("head", Vector3(0, 0.004, 0.016) * k)
	for leg: String in LEGS:
		var s := 1.0 if leg.ends_with("r") else -1.0
		if leg[4] == "f":
			a.tilt(leg, Vector3(0.42 * k, 0, -0.34 * s * k))
		else:
			a.tilt(leg, Vector3(-0.42 * k, 0, 0.24 * s * k))
			a.slide(leg, Vector3(0.012 * s, -0.018, -0.040) * k)
