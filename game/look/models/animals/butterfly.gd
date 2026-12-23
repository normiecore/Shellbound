extends RefCounted
## A butterfly: four broad wings, always showing, on a slim furry body. The wings are drawn along their own veins: lines run from
## the root out to the edge, and rings run across them, set exactly where one colour stops and the next begins.

const KINDS := [
	{"id": "ulysses", "name": "Ulysses", "half": 0.085, "body": "3f4250", "abdomen": "41414c", "belly": "6e5c4c"},
	{"id": "monarch", "name": "Wanderer", "half": 0.079, "body": "39323a", "abdomen": "473c3c", "belly": "4a3c38"},
	{"id": "orchard", "name": "Orchard swallowtail", "half": 0.084, "body": "3c363a", "abdomen": "4a4244", "belly": "c9bb98"},
	{"id": "triangle", "name": "Blue triangle", "half": 0.072, "body": "505355", "abdomen": "44444c", "belly": "a9b0a4"},
	{"id": "crow", "name": "Common crow", "half": 0.076, "body": "40332f", "abdomen": "49382f", "belly": "5a463b"},
	{"id": "birdwing", "name": "Cairns birdwing", "half": 0.092, "body": "28252a", "abdomen": "d8b23c", "belly": "cfa437"},
]
const ABOUT := {"size": 0.17, "coat": "smooth", "speed": 0.9, "gait": "walk", "only_flies": true, "hidden": ["tongue"], "reach": 0.3}

const BLACK := Color("28232a")
const WHITE := Color("f1ece0")
const MATT := -1.9  ## Set kit.glow to this for the wings and the fur. With a full shine the sky in them hides the pattern when they lie flat.

## Wing outlines in half-spans, (out, forward): from the front corner round to the back one, and where the root is.
const SHAPES := {
	"swallow": {"fore": [Vector2(0.92, 0.70), Vector2(1.0, 0.60), Vector2(0.96, 0.42), Vector2(0.86, 0.20), Vector2(0.74, 0.0)],
			"hind": [Vector2(0.66, 0.16), Vector2(0.77, -0.16), Vector2(0.69, -0.40), Vector2(0.50, -0.60), Vector2(0.17, -0.64)], "bow": 0.10, "scallop": 0.045},
	"round": {"fore": [Vector2(0.91, 0.66), Vector2(1.0, 0.57), Vector2(0.94, 0.38), Vector2(0.84, 0.16), Vector2(0.74, -0.06)],
			"hind": [Vector2(0.65, 0.12), Vector2(0.74, -0.18), Vector2(0.64, -0.41), Vector2(0.44, -0.57), Vector2(0.17, -0.55)], "bow": 0.09, "scallop": 0.012},
	"narrow": {"fore": [Vector2(0.95, 0.62), Vector2(1.0, 0.53), Vector2(0.88, 0.32), Vector2(0.75, 0.12), Vector2(0.64, -0.06)],
			"hind": [Vector2(0.55, 0.08), Vector2(0.61, -0.20), Vector2(0.52, -0.43), Vector2(0.38, -0.65), Vector2(0.15, -0.60)], "bow": 0.10, "scallop": 0.03},
	"long": {"fore": [Vector2(0.95, 0.60), Vector2(1.0, 0.50), Vector2(0.90, 0.30), Vector2(0.75, 0.11), Vector2(0.60, -0.03)],
			"hind": [Vector2(0.52, 0.11), Vector2(0.60, -0.18), Vector2(0.54, -0.39), Vector2(0.38, -0.54), Vector2(0.13, -0.50)], "bow": 0.09, "scallop": 0.02},
}
## Where the rings are, from root to edge. Three numbers: at the front of the wing, in the middle and at the back.
const RINGS := {
	"ulysses": [[0.0, 0.32, [0.50, 0.64, 0.74], [0.55, 0.70, 0.80], 0.90, 1.0],
			[0.0, 0.34, [0.70, 0.74, 0.70], [0.76, 0.80, 0.76], 0.90, 1.0]],
	"monarch": [[0.0, 0.30, [0.46, 0.68, 0.78], [0.50, 0.72, 0.815], [0.69, 0.815, 0.865], [0.83, 0.86, 0.895], 0.95, 1.0],
			[0.0, 0.34, 0.77, 0.83, 0.86, 0.89, 0.945, 1.0]],
	"orchard": [[0.0, 0.34, [0.52, 0.50, 0.46], [0.60, 0.58, 0.54], [0.78, 0.82, 0.84], [0.85, 0.89, 0.91], 1.0],
			[0.0, 0.24, 0.31, 0.58, 0.65, 0.72, 0.79, 0.90, 1.0]],
	"triangle": [[0.0, [0.76, 0.52, 0.28], [0.79, 0.56, 0.33], [0.84, 0.76, 0.70], [0.87, 0.80, 0.75], 1.0],
			[0.0, [0.20, 0.26, 0.30], [0.25, 0.31, 0.35], [0.66, 0.60, 0.50], [0.71, 0.65, 0.55], 0.78, 0.85, 1.0]],
	"crow": [[0.0, 0.42, 0.68, 0.725, 0.77, 0.86, 0.90, 0.935, 1.0],
			[0.0, 0.42, 0.72, 0.765, 0.81, 0.875, 0.91, 0.945, 1.0]],
	"birdwing": [[0.0, 0.18, 0.40, 0.62, 0.80, 0.90, 1.0],
			[0.0, 0.26, 0.50, 0.57, 0.67, 0.74, 0.86, 0.91, 1.0]],
}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var h: float = k.half
	var m := a.kit
	var y := 0.29 * h
	var body := Color(k.body)
	var abdomen := Color(k.abdomen)
	var belly := Color(k.belly)
	a.joint("body", Vector3(0, y, 0))
	m.glow = MATT
	# One furry chest and one slim abdomen, in one piece.
	a.loft([Vector3(0, y - 0.004, -0.50 * h), Vector3(0, y - 0.001, -0.33 * h), Vector3(0, y, -0.14 * h), Vector3(0, y + 0.001, 0.02 * h), Vector3(0, y, 0.17 * h)],
			[0.026 * h, 0.060 * h, 0.052 * h, 0.088 * h, 0.056 * h], func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := abdomen.lerp(belly, smoothstep(0.1, -0.6, up)).lerp(body, smoothstep(0.52, 0.62, v))
				if id == "birdwing":
					c = c.lerp(Color("a8433a"), smoothstep(0.62, 0.70, v) * smoothstep(0.1, -0.3, up))
					c = c.lerp(Color("6f9c3c"), 0.8 * smoothstep(0.62, 0.70, v) * smoothstep(0.85, 0.98, up))
				elif id == "triangle":
					c = c.lerp(Color("8d9a94"), 0.6 * smoothstep(0.55, 0.65, v) * smoothstep(0.3, 0.8, up))
				return c.darkened(0.12 * maxf(0.0, sin(v * 62.0)) * smoothstep(0.55, 0.45, v)), 8, 12)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		_wings(a, s, id, h, y + 0.0035)
	a.joint("head", Vector3(0, y, 0.18 * h), "body")
	m.glow = Figure.FACE
	var hy := y + 0.0005
	m.ball(Vector3(0, hy, 0.232 * h), Vector3(0.060, 0.058, 0.060) * h, body, 8, 6)
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * 0.049 * h, hy + 0.012 * h, 0.250 * h)
		m.ball(e, 0.040 * h, Color("4a332c"), 8, 5)
		m.ball(e + Vector3(s * 0.022, 0.024, 0.021) * h, 0.0115 * h, Figure.GLINT, 4, 3)
		if id in ["crow", "monarch"]:  # Milkweed butterflies are freckled with white about the head and shoulders.
			m.ball(Vector3(s * 0.020 * h, hy + 0.050 * h, 0.240 * h), 0.010 * h, WHITE, 4, 3)
			m.ball(Vector3(s * 0.052 * h, y + 0.052 * h, 0.105 * h), 0.013 * h, WHITE, 4, 3)
	a.joint("feelers", Vector3(0, hy + 0.04 * h, 0.25 * h), "head")
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(s * 0.23 * h, hy + 0.17 * h, 0.60 * h)
		m.tube([Vector3(s * 0.018 * h, hy + 0.035 * h, 0.25 * h), Vector3(s * 0.10 * h, hy + 0.12 * h, 0.42 * h), tip], [0.0065 * h, 0.0065 * h, 0.0085 * h], BLACK, 4, 4)
		m.ball(tip, Vector3(0.014, 0.012, 0.024) * h, BLACK, 5, 3)
	m.glow = 0.0
	a.joint("tongue", Vector3(0, hy - 0.03 * h, 0.262 * h), "head")
	m.tube([Vector3(0, hy - 0.025 * h, 0.262 * h), Vector3(0, hy - 0.08 * h, 0.37 * h), Vector3(0, 0.001, 0.40 * h)], [0.0085 * h, 0.0075 * h, 0.006 * h], Color("4a3a32"), 4, 4)
	a.joint("legs", Vector3(0, y - 0.003, 0.04 * h), "body")
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var z := (0.12 - 0.075 * j) * h
			var out := (0.19 + 0.03 * j) * h
			m.tube([Vector3(s * 0.025 * h, y - 0.003, z), Vector3(s * out * 0.75, y * 0.72, z + (0.10 - 0.11 * j) * h), Vector3(s * out, 0.0008, z + (0.17 - 0.19 * j) * h)],
					[0.013 * h, 0.011 * h, 0.008 * h], BLACK, 3, 3)


## Both wings of one side: the front one on wing_l or wing_r and the back one on tip_l or tip_r. Each has an upper and an under
## face of its own, because a butterfly with its wings shut shows quite another pattern.
static func _wings(a: Animal, s: float, id: String, h: float, y: float) -> void:
	var shape: Dictionary = SHAPES[{"ulysses": "swallow", "orchard": "swallow", "monarch": "round", "crow": "round", "triangle": "narrow", "birdwing": "long"}[id]]
	var side := "l" if s < 0.0 else "r"
	a.kit.glow = MATT
	a.joint("wing_" + side, Vector3(s * 0.05 * h, y, 0), "body")
	a.joint("tip_" + side, Vector3(s * 0.05 * h, y, 0), "wing_" + side)
	for hind: bool in [false, true]:
		a.on(("tip_" if hind else "wing_") + side)
		var rings: Array = RINGS[id][1 if hind else 0]
		var edge: Array = shape["hind" if hind else "fore"]
		var root := Vector2(0.03, 0.035 if hind else 0.075)
		for under: bool in [false, true]:
			var per := 2 if under else 3
			var spots := [0.0, 0.5] if under else ([0.0, 0.24, 0.62] if id == "monarch" else ([0.0, 0.33, 0.67] if id == "crow" else [0.0, 0.22, 0.78]))
			var low := (0.0022 if hind else 0.0) + (0.0010 if under else 0.0)
			a.sheet(6 * per, rings.size() - 1, func(u: float, v: float) -> Vector3:
				var i := roundi(u * 6 * per)
				var across: float = 1.0 if i == 6 * per else (i / per + spots[i % per]) / 6.0
				var r := _at(rings[roundi(v * (rings.size() - 1))], across)
				var to := _edge(edge, across)
				var nick: float = 0.72 if under and i % per == 1 else 0.5 + 0.5 * cos(across * 6.0 * TAU)  # The under face has fewer lines. It must not show past the upper one.
				var p := root + (to - root) * r * (1.0 - float(shape.scallop) * nick * r * r - (0.008 if under else 0.0))
				p.y += float(shape.bow) * sin(PI * r) * pow(1.0 - across, 4.0) * (0.35 if hind else 1.0)
				return Vector3(s * p.x * h, y - low + 0.030 * h * sin(PI * minf(r, 1.0) * 0.8) - 0.012 * h * r * r, p.y * h),
				func(u: float, v: float, _p: Vector3) -> Color:
					var i := roundi(u * 6 * per)
					return _paint(id, hind, under, roundi(v * (rings.size() - 1)), mini(i / per, 5), i % per, i / float(6 * per)))
		if hind and id in ["ulysses", "triangle"]:  # A tail on each back wing: a paddle, or only a point.
			var from := Vector2(0.50, -0.55) if id == "ulysses" else Vector2(0.34, -0.58)
			var to := Vector2(0.56, -0.93) if id == "ulysses" else Vector2(0.35, -0.75)
			var wide := 0.05 if id == "ulysses" else 0.045
			a.sheet(2, 5, func(u: float, v: float) -> Vector3:
				var c := from.lerp(to, v)
				var w := wide * ((0.75 + 0.55 * sin(PI * smoothstep(0.35, 1.0, v))) * (1.0 if v < 0.99 else 0.35) if id == "ulysses" else 1.0 - 0.9 * v)
				return Vector3(s * (c.x + (u - 0.5) * 2.0 * w) * h, y - 0.0027 + 0.006 * h * (1.0 - absf(u * 2.0 - 1.0)), c.y * h), BLACK)
	a.kit.glow = 0.0


## Where a ring is, part of the way from the front of the wing to the back.
static func _at(ring: Variant, across: float) -> float:
	if ring is Array:
		return lerpf(ring[0], ring[1], across * 2.0) if across < 0.5 else lerpf(ring[1], ring[2], across * 2.0 - 1.0)
	return ring


static func _edge(list: Array, across: float) -> Vector2:
	var x := across * (list.size() - 1)
	var i := mini(int(x), list.size() - 2)
	var p: Vector2 = list[i]
	var q: Vector2 = list[i + 1]
	return p.cubic_interpolate(q, list[i - 1] if i > 0 else p * 2.0 - q, list[i + 2] if i + 2 < list.size() else q * 2.0 - p, x - i)


## The colour where ring j meets a line. `cell` is the space between two veins, 0 at the front to 5 at the back.
static func _paint(id: String, hind: bool, under: bool, j: int, cell: int, line: int, across: float) -> Color:
	var vein := line == 0
	var dot := line == (1 if under else 2)
	var rim := across < 0.01 or across > 0.99
	match id:
		"ulysses":
			if under:  # Brown as a dead leaf, so that it goes out like a lamp when it shuts them.
				var c := Color("6a5647").darkened(0.18 if vein else 0.0)
				if hind and j == 4 and not vein:
					return Color("b98a5e")
				return c.lerp(Color("a08a72"), 0.6) if j == 3 and not vein else c
			if j >= 3 or (not hind and across < 0.03):
				return Color("3d6fae") if hind and j == 4 and not vein and cell > 1 else BLACK
			var blue := Color("2467c0").lerp(Color("3f9ae0"), [0.0, 0.55, 1.0][j])
			return blue.darkened(0.30) if vein and j == 2 else (blue.darkened(0.45) if j == 0 else blue)
		"monarch":
			var orange := Color("cf7a38") if not under else (Color("d9a566") if hind else Color("d08a4a"))
			if j <= 2:
				return BLACK if (vein and j > 0) or rim else orange.darkened(0.10 if j < 2 else 0.0)
			if dot and (j == 6 or (j == 4 and (hind or cell > 2))):
				return WHITE
			if not hind and j == 4 and cell in [1, 2] and not vein:
				return orange
			if not hind and j == 5 and cell in [0, 1] and dot:
				return WHITE
			return BLACK
		"orchard":
			if not hind:
				if j in [3, 4] and not rim:
					return Color("8d857e") if vein else Color("d9d2c4")
				return Color("4a4244") if j < 3 else BLACK
			if j in [2, 3] and not rim:
				return Color("cfc6b2") if vein else WHITE
			if j == 4 and not vein and cell > 1:
				return Color("4d7fb8")
			if j == 6 and not vein:
				return Color("c04a34")
			return BLACK
		"triangle":
			var black := Color("4c3f3c") if under else BLACK
			var blue := Color("58b9bd") if not under else Color("7cc4c2")
			if j in [2, 3] and not rim:
				return black if vein and not hind and cell < 4 else (blue.darkened(0.12) if vein else blue)
			if hind and j == 6 and not vein:
				return Color("b8503f") if under else Color("5fb2c4")
			return black
		"crow":
			var brown := Color("66503f") if under else Color("4b372e")
			var c := brown.lerp(Color("31262a"), smoothstep(2.0, 5.0, float(j)))
			if vein:
				return c.darkened(0.12)
			var dots := [3, 6]
			if j in dots:
				return WHITE
			return c
		"birdwing":
			var green := Color("588f3c")
			var gold := Color("e0b83c")
			if not hind:
				if under:
					return BLACK if vein or j < 2 or j == 6 else Color("6fa96a")
				if (cell == 0 and not rim and j in [1, 2, 3, 4]) or (cell == 1 and vein and j in [2, 3, 4]):
					return green
				if across > 0.80 and across < 0.97 and j in [1, 2, 3, 4, 5]:
					return green
				return green.darkened(0.25) if j == 5 and not vein and cell in [3, 4] else BLACK
			var lit := gold if under else green
			if j >= 7 or rim:
				return BLACK
			if j in [3, 4] and not vein and cell < 5:
				return BLACK
			if j == 5 and not vein and cell < 5 and not under:
				return gold
			return lit.darkened(0.35 if j == 0 else (0.12 if vein else 0.0))
	return BLACK


## Lifts all four wings: 0 is flat out to the sides and 1.4 shut over its back. The back pair follows a little behind.
static func _lift(a: Animal, up: float, late := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("wing_l" if s < 0.0 else "wing_r", Vector3(0, 0, s * up))
		a.tilt("tip_l" if s < 0.0 else "tip_r", Vector3(0, 0, s * late))


## The uneven flutter: a few quick beats of all sizes, then a short glide with its wings held up.
static func _flutter(a: Animal, k := 1.0) -> void:
	var beat := a.clock * 0.9
	var n := floorf(beat)
	var glide := Animal.during(beat - n, 0.62, 0.62 + 0.30 * (0.5 + 0.5 * a.chance(n)), 0.08)
	var turns := (a.clock * 5.2 + 0.22 * sin(a.clock * 3.1) + 0.15 * sin(a.clock * 7.3)) * TAU
	var wide := 0.80 + 0.16 * sin(a.clock * 4.3 + 1.0)
	var up := lerpf(0.42 + wide * sin(turns), 0.34, glide)
	_lift(a, lerpf(1.0, up, k), 0.13 * cos(turns) * (1.0 - glide) * k)
	a.slide("all", Vector3(0.012 * sin(a.clock * 3.7), -0.011 * sin(turns - 0.5) * (1.0 - glide) + 0.014 * sin(a.clock * 5.1), 0) * k)
	a.tilt("body", Vector3(-0.22 + 0.10 * sin(turns + 0.6) * (1.0 - glide), 0.16 * sin(a.clock * 2.9), 0.14 * sin(a.clock * 3.7)) * k)
	a.tilt("legs", Vector3(1.0 * k, 0, 0))
	a.swell("legs", Vector3(lerpf(1.0, 0.6, k), lerpf(1.0, 0.7, k), 1.0))


static func act(a: Animal, what: String, t: float) -> void:
	var feel := 0.10 * a.chance(floorf(a.clock * 1.3))
	match what:
		"fly", "go", "run":
			_flutter(a)
		"habit":  # Feeds, tongue out, and shuffles round on the spot to reach the next drop.
			var step := t / 1.5
			var n := floorf(step)
			var turned := 0.0
			for i in int(n) + 1:
				turned += 0.55 * (smoothstep(0.0, 0.35, step - n) if i == int(n) else 1.0) * (1.0 if i % 6 < 4 else -1.0) if i > 0 else 0.0
			a.tilt("all", Vector3(0, turned, 0))
			var dip := smoothstep(0.35, 0.5, step - n) * smoothstep(1.0, 0.88, step - n)
			a.show_part("tongue", 0.75 + 0.25 * dip)
			a.tilt("body", Vector3(0.10 * dip, 0, 0))
			a.tilt("head", Vector3(-0.10 + 0.05 * sin(a.clock * 9.0) * dip, 0, 0))
			a.tilt("feelers", Vector3(0.18 * dip, 0, 0))
			_lift(a, 0.62 + 0.30 * sin(t * 2.1) + 0.05 * sin(t * 17.0), 0.05)
		"gentle":  # Goes up, thinks, comes down beside you and opens flat.
			var air := smoothstep(0.0, 0.5, t) * smoothstep(1.75, 1.0, t)
			var open := Animal.during(t, 1.5, 3.7, 0.55)
			if air > 0.0:
				_flutter(a, air)
			else:
				_lift(a, lerpf(1.0, 0.03 + 0.04 * sin(t * 2.6), open))
			a.slide("all", Vector3(0.05 * sin(t * 2.6), 0.10, 0.03) * air)
			a.tilt("feelers", Vector3(-0.22 * open, 0, 0))
			a.watch("head", 0.3 * open, 0.4)
		"sleep":  # Shut, with its feelers tucked back, hardly there at all.
			_lift(a, 1.40)
			a.breathe("body", 0.012, 0.2)
			a.tilt("feelers", Vector3(0.50, 0, 0))
			a.tilt("head", Vector3(0.18, 0, 0))
		"wary":
			_lift(a, 1.34)
			a.tilt("body", Vector3(-0.08, 0, 0))
			a.tilt("feelers", Vector3(-0.25, 0, 0))
		_:  # Opens and shuts, slowly, with a wait at both ends.
			var k := 0.5 - 0.5 * cos(a.clock * TAU / 4.6)
			_lift(a, lerpf(0.10, 1.32, smoothstep(0.12, 0.88, k)), 0.03)
			a.tilt("feelers", Vector3(feel, feel * 0.7, 0))
			a.tilt("head", Vector3(0, 0.12 * a.chance(floorf(a.clock * 0.5)), 0))
