extends RefCounted
## Sid: an old silver gull. Lean and scruffy, a feather short in the tail, with one wing that hangs a little and one lid that does.

const FROM := ["gull"]
const KINDS := [{"id": "sid", "name": "Sid", "mantle": "9a9b9c", "quill": "302d31", "bill": "a04a3c", "tip": "5e2e2b", "legs": "a3523f", "eye": "efe3bd", "ring": "a3503f"}]
const ABOUT := {"size": 0.52, "coat": "feather", "speed": 0.62, "gait": "strut", "stride": 0.17, "bob": 0.0, "flap": {"rate": 2.2, "high": 0.62, "low": 0.42, "glide": 0.5, "rhythm": 0.22},
	"hidden": ["thing", "thing_down", "peg"], "perch": true, "reach": 0.75, "face": {"yaw": 0.74, "top": -0.24, "slant": -0.20, "low": 0.10}, "acts": ["fly", "fly_peg", "perch", "snatch", "strut", "sulk", "laugh", "offer"]}
const WHITE := Color("ece6d9")
const GREY := Color("c9c5bd")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.
const DOWN := Vector3(0, 0.0055, 0.205)  ## Where he puts a thing down.
const NAPE := Vector3(0, 0.262, 0.096)


static func build(a: Animal, _kind: int) -> void:
	var k: Dictionary = KINDS[0]
	var mantle := Color(k.mantle)
	var quill := Color(k.quill)
	var bill := Color(k.bill)
	var tip := Color(k.tip)
	var m := a.kit
	m.glow = CALM
	a.joint("body", Vector3(0, 0.135, -0.012))
	a.joint("neck", Vector3(0, 0.196, 0.066), "body")
	a.joint("head", NAPE, "neck")
	a._from_here(Figure._along.bind([Vector3(0, 0.150, -0.140), Vector3(0, 0.196, 0.066), NAPE], PackedInt32Array([a.names["body"], a.names["body"], a.names["neck"]])))
	# Thin in the neck and hollow behind the breast.
	a.loft([Vector3(0, 0.151, -0.165), Vector3(0, 0.149, -0.085), Vector3(0, 0.155, 0.002), Vector3(0, 0.188, 0.062), Vector3(0, 0.230, 0.088), Vector3(0, 0.270, 0.098)],
			[Vector2(0.018, 0.015), Vector2(0.044, 0.037), Vector2(0.057, 0.054), Vector2(0.045, 0.048), Vector2(0.030, 0.032), Vector2(0.0290, 0.0300)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := WHITE.lerp(mantle, smoothstep(0.10, 0.35, up) * smoothstep(0.69, 0.62, v) * smoothstep(0.10, 0.18, v))
				return c.lerp(GREY, 0.55 * smoothstep(0.2, 0.9, sin(u * 31.0 + v * 9.0) * sin(v * 37.0))), 12, 14)
	a.on("head")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.272, 0.084), Vector3(0, 0.284, 0.108), Vector3(0, 0.276, 0.147)], [Vector2(0.0300, 0.0300), Vector3(0.0370, 0.0355, 0.0345), Vector3(0.0170, 0.0165, 0.0160)],
			func(_u: float, _v: float, p: Vector3) -> Color:
				return WHITE.lerp(GREY.darkened(0.12), 0.6 * smoothstep(0.022, 0.004, absf(p.z - 0.094)) * smoothstep(0.262, 0.300, p.y)), 14, 8, Vector3.RIGHT, 0.6)
	# Feathers that have given up lying down: on the crown, the nape and the breast.
	for f: Array in [[Vector3(-0.006, 0.314, 0.100), Vector3(-0.010, 0.022, -0.022)], [Vector3(0.008, 0.315, 0.094), Vector3(0.012, 0.016, -0.028)], [Vector3(0.000, 0.306, 0.080), Vector3(-0.004, 0.012, -0.030)]]:
		m.tube([f[0] - f[1] * 0.3, f[0] + f[1] * 0.55, f[0] + f[1] + Vector3(0, -0.003, -0.004)], [0.0075, 0.0052, 0.0010], GREY, 5, 3)
	# The bill, with a piece out of its upper edge.
	var shade := func(_u: float, v: float, _p: Vector3) -> Color: return bill.lerp(tip, smoothstep(0.50, 0.64, v))
	a.loft([Vector3(0, 0.2750, 0.148), Vector3(0, 0.2745, 0.166), Vector3(0, 0.2742, 0.1735), Vector3(0, 0.2738, 0.181), Vector3(0, 0.2725, 0.198), Vector3(0, 0.2655, 0.216)],
			[Vector3(0.0096, 0.0106, 0.0016), Vector3(0.0082, 0.0092, 0.0016), Vector3(0.0074, 0.0046, 0.0016), Vector3(0.0072, 0.0088, 0.0016), Vector3(0.0060, 0.0072, 0.0020), Vector3(0.0018, 0.0026, 0.0016)], shade, 8, 15)
	a.joint("jaw", Vector3(0, 0.2730, 0.136), "head")
	a.loft([Vector3(0, 0.2745, 0.148), Vector3(0, 0.2738, 0.176), Vector3(0, 0.2715, 0.194), Vector3(0, 0.2672, 0.207)], [Vector3(0.0088, 0.0010, 0.0100), Vector3(0.0066, 0.0010, 0.0076), Vector3(0.0054, 0.0010, 0.0072), Vector3(0.0018, 0.0010, 0.0018)], shade, 7, 6)
	a.on("head")
	var ring := Color(k.ring)
	var lid := GREY.darkened(0.08)
	var eye := Vector3(0.0225, 0.2905, 0.1220)
	Face.eyes(a, eye, 0.0136, {"lid": lid, "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.50})
	a.on("head")
	m.glow = Figure.FACE
	for s: float in [-1.0, 1.0]:  # A red ring round each eye.
		var way := Face._way(s * float(ABOUT.face.yaw), false)
		var mid := eye * Vector3(s, 1, 1)
		m.surf(12, 4, func(u: float, v: float) -> Vector3:
			var r := 0.0150 + 0.0015 * cos(v * TAU)
			return mid + way * Vector3(cos(u * TAU) * r, sin(u * TAU) * r, 0.0024 + 0.0018 * sin(v * TAU)), ring, true)
	# The lid that never quite goes up.
	a.on("lid_l")
	m.glow = Figure.FACE
	Face._lid(m, eye * Vector3(-1, 1, 1), Face._way(-float(ABOUT.face.yaw), false) * Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, 0.34 - Face.OPEN), 0.0136 * 1.17, 1.0, lid)
	m.glow = 0.0
	var gull: GDScript = Animal.code("gull")
	a.joint("thing", Vector3(0, 0.264, 0.205), "head")
	gull._cap(a, Transform3D(Basis(Vector3.RIGHT, -1.36), Vector3(0, 0.2615, 0.2110)))
	# A clothes peg, crosswise in his bill. It isn't his.
	a.joint("peg", Vector3(0, 0.2690, 0.186), "head")
	m.stuff = "smooth"
	var across := Basis.from_euler(Vector3(0.25, 0.30, 0.06))
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(0, 0.2690, 0.186) + across * Vector3(0, 0.0048 * s, 0), Vector3(0.074, 0.0066, 0.0110), Color("d9b27c"), Vector3(0.25, 0.30, 0.06 + 0.07 * s), 0.0004)
	m.box(Vector3(0, 0.2690, 0.186) + across * Vector3(0.007, 0, 0), Vector3(0.0070, 0.0200, 0.0130), Color("8d9399"), Vector3(0.25, 0.30, 0.06), 0.0004)
	m.stuff = ""
	a.joint("thing_down", DOWN, "all")
	gull._cap(a, Transform3D(Basis.IDENTITY, DOWN))
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var low := 1.0 if s < 0.0 else 0.0  # The left one hangs.
		Plumage.folded(a, s, [Vector3(0.040, 0.188 - 0.004 * low, 0.052), Vector3(0.0515 + 0.004 * low, 0.166 - 0.012 * low, 0.000), Vector3(0.0430 + 0.012 * low, 0.155 - 0.030 * low, -0.090), Vector3(0.0220 + 0.022 * low, 0.154 - 0.048 * low, -0.176), Vector3(0.0050 + 0.030 * low, 0.158 - 0.066 * low, -0.274 + 0.018 * low)],
				[Vector2(0.012, 0.021), Vector2(0.0160, 0.0390), Vector2(0.0130, 0.0315), Vector2(0.0085, 0.0150), Vector2(0.0018, 0.0028)], func(u: float, v: float, _p: Vector3) -> Color:
					var under := 1.0 - absf(u - 0.5) * 2.0
					var c := mantle.lightened(0.07 * smoothstep(0.3, 0.9, sin(v * 26.0 + under * 3.0))).darkened(0.12 * smoothstep(0.5, 1.0, sin(v * 41.0 + u * 17.0)))
					c = c.lerp(WHITE, smoothstep(0.80, 0.92, under) * smoothstep(0.24, 0.32, v) * smoothstep(0.60, 0.52, v))
					return c.lerp(quill, smoothstep(0.605, 0.645, v)), 8, 12)
		var stray := Vector3((0.052 + 0.006 * low) * s, 0.150 - 0.018 * low, -0.040)  # And one that is on its way out.
		m.tube([stray, stray + Vector3(0.012 * s, -0.010, -0.022), stray + Vector3(0.016 * s, -0.026, -0.044)], [0.0085, 0.0065, 0.0012], mantle.lightened(0.10), 5, 3)
		Plumage.spread(a, s, Vector3(0.040, 0.186, 0.030), 0.455, 0.122, func(along: float, across: float, _p: Vector3) -> Color:
			var c := mantle.lerp(WHITE, smoothstep(0.76, 0.94, across) * smoothstep(0.80, 0.62, along))
			c = c.lerp(WHITE, smoothstep(0.45, 0.58, along) * smoothstep(0.62, 0.30, across) * smoothstep(0.86, 0.76, along))
			return c.lerp(quill, smoothstep(0.76, 0.84, along + 0.10 * across)), 0.80, 0.60, 2, 14, 4)
		Plumage.leg(a, s, Vector3(0.025, 0.118, -0.010), Vector3(0.027, 0, 0.004), 0.0062, 0.043, Color(k.legs), 0.016, WHITE, true)
		m.tube([Vector3(0.027 * s, 0.0050, 0.004), Vector3(0.027 * s, 0.0036, 0.049)], [0.0054, 0.0030], Color(k.legs), 4, 1)
	# The tail, with a gap where a feather should be.
	var root := Vector3(0, 0.153, -0.128)
	a.joint("tail", root, "body")
	a.sheet(12, 4, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var long := 1.0 - 0.05 * x * x - 0.05 * absf(sin(u * PI * 5.0))
		if u > 0.62 and u < 0.80:
			long *= 0.50
		return root + Vector3(0, -0.007, -0.112) * v * long + Vector3(x * lerpf(0.050, 0.090, v) * 0.5, 0.012 * (1.0 - x * x), 0), func(_u: float, v: float, _p: Vector3) -> Color: return WHITE.lerp(GREY, 0.5 * v))


## Bends body, neck and head forward.
static func _bow(a: Animal, body: float, neck: float, head: float, k := 1.0) -> void:
	a.tilt("body", Vector3(body * k, 0, 0))
	a.tilt("neck", Vector3(neck * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Bill to the ground. The feet stay where they are.
static func _reach(a: Animal, k: float) -> void:
	_bow(a, 0.62, 0.72, 0.02, k)
	a.slide("neck", Vector3(0, 0.012, 0.012) * k)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":
			a.usual(what, t)
			_bow(a, 0.06, 0.20, -0.22)
			a.glance("head", 0.45, 1.5)
		"strut":  # As if the place were his.
			var going := a.pace > 0.02
			if going:
				a.usual("go", t)
			else:
				a.open_wings(0.0)
				a.breathe()
			var side := sin(a.way / float(ABOUT.stride) * TAU) if going else sin(t * 1.6)
			_bow(a, -0.20, -0.16, 0.22)
			a.tilt("body", Vector3(0, 0.08 * side, 0.05 * side))
			a.tilt("head", Vector3(0, 0.35 * sin(t * 0.9), 0.05 * side))
			a.tilt("tail", Vector3(0.20, 0, 0))
			a.lids = 0.25
		"snatch":  # Looks the other way, sidles, and has it. He stays with it in his bill: "fly_peg" comes next.
			a.open_wings(0.0)
			a.breathe("body", 0.018 * smoothstep(3.0, 3.5, t))
			var u := t
			var idle := Animal.during(u, 0.0, 1.7, 0.3)
			var dart := Animal.during(u, 1.65, 2.25, 0.16)
			var off := smoothstep(2.2, 2.5, u)
			a.tilt("head", Vector3(-0.10, 0.95, 0) * idle)
			_reach(a, dart)
			_bow(a, -0.12, -0.12, 0.22, off)
			a.tilt("head", Vector3(0, -0.55 * off * cos(maxf(0.0, u - 3.2) * 1.3), 0))
			if u > 1.95:
				a.tilt("jaw", Vector3(0.16, 0, 0))
				a.show_part("peg")
		"sulk":  # Hunched, with his back half turned.
			a.open_wings(0.0)
			a.breathe("body", 0.015, 0.25)
			a.tilt("all", Vector3(0, 1.05, 0))
			a.slide("body", Vector3(0, -0.030, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.slide(leg, Vector3(0, -0.004, 0))
				a.swell(leg, Vector3(1.0, 0.78, 1.0))
				a.slide(leg, Vector3(0, -0.022, 0))
			_bow(a, 0.10, -0.42, 0.44)
			a.slide("neck", Vector3(0, -0.014, -0.014))
			a.slide("head", Vector3(0, -0.026, -0.010))
			# Now and then he looks to see whether anybody has noticed.
			var peek := Animal.during(fposmod(t, 5.0), 3.0, 4.2, 0.25)
			a.tilt("head", Vector3(0.06 * (1.0 - peek), -0.75 * peek, 0))
			a.lids = 0.30 * (1.0 - peek)
		"laugh":  # Head right back, and the whole beach can hear it.
			a.open_wings(0.0)
			var u := fposmod(t, 3.6)
			var low := Animal.during(u, 0.0, 0.7, 0.25)
			var back := Animal.during(u, 0.6, 3.2, 0.3)
			var ha := absf(sin(t * 10.0)) * back
			_bow(a, 0.22, 0.50, 0.10, low)
			_bow(a, -0.24, -0.22, -0.75, back)
			a.tilt("head", Vector3(0.10 * ha, 0, 0))
			a.tilt("jaw", Vector3(0.12 * low + back * (0.16 + 0.34 * ha), 0, 0))
			a.slide("body", Vector3(0, 0.004 * ha, 0))
			a.lids = 0.65 * back
		"offer", "gentle":  # Puts something down in front of you, and doesn't look at you while he does it.
			a.open_wings(0.0)
			a.breathe()
			var down := Animal.during(t, 0.6, 1.6, 0.38)
			_bow(a, -0.06, -0.08, 0.14, Animal.during(t, 0.0, 0.9, 0.3))
			_reach(a, down)
			var last := 4.0 if what == "gentle" else INF
			if t < 1.12:
				a.show_part("thing", smoothstep(0.0, 0.2, t))
			else:
				a.show_part("thing_down", smoothstep(last, last - 0.25, t) if last < INF else 1.0)
			var after := smoothstep(1.7, 2.1, t)
			var glance := Animal.during(fposmod(t - 2.0, 4.0), 1.0, 2.0, 0.2) * float(t > 2.0)
			a.tilt("head", Vector3(-0.04, 0.95 * (1.0 - glance), 0) * after)
			a.watch("head", 0.8 * glance)
		"sleep":  # Down on the sand, bill along his back.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.025, 0.22)
			a.slide("body", Vector3(0, -0.097, 0))
			a.tilt("body", Vector3(0.05, 0, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.swell(leg, Vector3(0.6, 0.10, 0.5))
				a.slide(leg, Vector3(0, -0.095, 0))
			_bow(a, 0.0, -0.40, 0.30)
			a.slide("neck", Vector3(0, -0.030, -0.010))
			a.tilt("head", Vector3(0, 2.75, 0))
			a.slide("head", Vector3(0, -0.022, -0.014))
		"perch":  # On a post, on one leg, with his neck pulled in, looking down at whoever is below.
			a.open_wings(0.0)
			a.breathe("body", 0.015, 0.28)
			a.tilt("all", Vector3(0, 0, 0.04))
			a.slide("body", Vector3(0, -0.012, 0))
			a.tilt("body", Vector3(-0.16, 0, 0))
			a.slide("leg_l", Vector3(0.006, 0.052, 0.012))
			a.tilt("leg_l", Vector3(0.35, 0, 0))
			a.tilt("tail", Vector3(0.16, 0, 0))
			_bow(a, 0.0, -0.34, 0.62)
			a.slide("neck", Vector3(0, -0.012, -0.008))
			a.glance("head", 0.60, 3.4, 0.10)
		"fly", "fly_peg":
			a.usual("fly", t)
			if what == "fly_peg":
				a.tilt("jaw", Vector3(0.16, 0, 0))
				a.show_part("peg")
			_bow(a, 0.04, 0.62, -0.62)
			a.glance("head", 0.30, 2.2, 0.15)
			a.tilt("body", Vector3(0, 0, 0.05 * sin(a.clock * 1.3)))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.18, 0, 0))
				a.slide(leg, Vector3(0, 0.012, -0.020))
		"wary":
			a.usual(what, t)
			_bow(a, -0.10, -0.14, 0.22)
			a.tilt("head", Vector3(0, 0.30, 0))
		_:  # Looks at you from the side, one eye at a time.
			a.usual(what, t)
			_bow(a, 0.04, 0.10, -0.06)
			a.tilt("head", Vector3(0, -0.28, 0.06))
