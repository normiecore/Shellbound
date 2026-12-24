extends RefCounted
## A little penguin: the smallest there is, slate blue above and white below, always leaning forward a little as if into a wind.
## "swim" has the water's surface at y = 0.

const KINDS := [
	{"id": "slate", "name": "Slate blue", "back": "67788a", "crown": "5b6c7f", "face": "a9b3b8", "bill": "3a3b44", "feet": "e6bfae", "eye": "a9b0b2", "edge": 0.25},
	{"id": "indigo", "name": "Indigo", "back": "56638b", "crown": "4d597d", "face": "9fa9bd", "bill": "33343f", "feet": "e8c0b0", "eye": "a9b0b2", "edge": 0.25},
	{"id": "chick", "name": "Fluffy brown chick", "back": "7d6d63", "crown": "716259", "face": "8a7a6e", "bill": "4a4347", "feet": "dcb8a8", "eye": "7f8488", "edge": 0.0},
	{"id": "white_flippered", "name": "White-flippered", "back": "9ba6ae", "crown": "8b979f", "face": "c6cbc9", "bill": "44454d", "feet": "eac8b8", "eye": "b4babb", "edge": 1.0},
]
const ABOUT := {"size": 0.42, "coat": "feather", "speed": 0.32, "stride": 0.15, "gait": "waddle", "reach": 0.4,
	"face": {"yaw": 0.72, "low": -0.05}}
const WHITE := Color("f4efe4")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.
const HIP := Vector3(0, 0.070, -0.010)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var chick: bool = k.id == "chick"
	var back := Color(k.back)
	var crown := Color(k.crown)
	var face := Color(k.face)
	var feet := Color(k.feet)
	var front := Color("b9a999") if chick else WHITE
	var edge: float = k.edge
	var m := a.kit
	m.glow = CALM
	a.joint("body", HIP)
	a.joint("head", Vector3(0, 0.285, 0.016), "body")
	a.share("body", "head", func(p: Vector3) -> float: return 0.9 * smoothstep(0.235, 0.325, p.y))
	var spine := [Vector3(0, 0.042, -0.046), Vector3(0, 0.090, -0.020), Vector3(0, 0.158, 0.002), Vector3(0, 0.232, 0.012), Vector3(0, 0.290, 0.016), Vector3(0, 0.340, 0.020)]
	var sizes := [Vector3(0.050, 0.036, 0.046), Vector3(0.082, 0.062, 0.076), Vector3(0.091, 0.074, 0.088), Vector3(0.080, 0.069, 0.078), Vector3(0.062, 0.063, 0.060), Vector3(0.052, 0.060, 0.050)]
	if chick:  # A ball of down, as wide as it is anything.
		sizes = [Vector3(0.064, 0.050, 0.062), Vector3(0.102, 0.084, 0.096), Vector3(0.112, 0.096, 0.108), Vector3(0.096, 0.086, 0.092), Vector3(0.074, 0.074, 0.069), Vector3(0.057, 0.065, 0.054)]
	a.loft(spine, sizes, func(u: float, v: float, p: Vector3) -> Color:
		var b := Figure.up_of(u)
		if chick:
			return front.lerp(back, smoothstep(-0.75, -0.10, b + 0.35 * smoothstep(0.24, 0.31, p.y))).darkened(0.05 * maxf(0.0, sin(v * 50.0 + 3.0 * sin(u * TAU * 4.0))))
		var c := front.lerp(back, smoothstep(-0.14, 0.12, b)).lerp(crown, 0.5 * smoothstep(0.24, 0.32, p.y) * smoothstep(0.0, 0.3, b))
		return c.darkened(0.05 * smoothstep(0.7, 1.0, b) + 0.045 * maxf(0.0, sin(v * 62.0)) * smoothstep(0.0, 0.4, b)), 18, 14)
	# Head: round, a cap down to the eye, a pale grey cheek and a white throat.
	a.on("head")
	m.glow = Figure.FACE
	var puff := 1.06 if chick else 1.0
	a.loft([Vector3(0, 0.356, -0.014), Vector3(0, 0.364, 0.024), Vector3(0, 0.360, 0.066), Vector3(0, 0.354, 0.090)],
			[Vector3(0.044, 0.042, 0.040) * puff, Vector3(0.058, 0.053, 0.053) * puff, Vector3(0.039, 0.034, 0.037) * puff, Vector3(0.020, 0.0165, 0.0185) * puff],
			func(u: float, v: float, _p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var c := face.lerp(crown, smoothstep(0.02, 0.32, b + 0.30 * smoothstep(0.35, 0.05, v)))
				return (c if chick else WHITE.lerp(c, maxf(smoothstep(-0.55, -0.15, b), smoothstep(0.38, 0.22, v)))), 18, 11)
	var bill := Color(k.bill)
	var long := 0.118 if chick else 0.134
	a.loft([Vector3(0, 0.3560, 0.078), Vector3(0, 0.3555, lerpf(0.080, long, 0.6)), Vector3(0, 0.3470, long)],
			[Vector3(0.0150, 0.0140, 0.004), Vector3(0.0105, 0.0100, 0.003), Vector3(0.0042, 0.0048, 0.003)], bill, 8, 5)
	a.joint("jaw", Vector3(0, 0.3515, 0.068), "head")
	a.loft([Vector3(0, 0.3515, 0.076), Vector3(0, 0.3500, lerpf(0.080, long, 0.55)), Vector3(0, 0.3465, long * 0.955)],
			[Vector3(0.0135, 0.004, 0.0105), Vector3(0.0092, 0.003, 0.0070), Vector3(0.0034, 0.002, 0.0028)],
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("b99a94").lerp(bill, smoothstep(0.15, 0.6, v)), 6, 4)
	a.on("head")
	Face.eyes(a, Vector3(0.0315 * puff, 0.3745, 0.0545), 0.0185, {"lid": crown.lightened(0.10), "iris": Color(k.eye).darkened(0.12), "yaw": ABOUT.face.yaw, "pupil": 0.62})
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var x := 0.012 if chick else 0.0
		var short := 0.80 if chick else 1.0
		var top := Vector3(s * (0.064 + x), 0.262, 0.010)
		var fin := [top, top + Vector3(s * 0.029, -0.040 * short, 0.002), top + Vector3(s * 0.046, -0.105 * short, -0.004), top + Vector3(s * 0.052, -0.160 * short, -0.016)]
		a.joint("fin_" + side, top, "body")
		var fat := 1.25 if chick else 1.0
		a.loft(fin, [Vector2(0.021, 0.0150 * fat), Vector2(0.0285, 0.0085 * fat), Vector2(0.0260, 0.0066 * fat), Vector2(0.0110, 0.0042 * fat)],
				func(u: float, _v: float, _p: Vector3) -> Color:
					var outer := Figure.up_of(u) * -s
					var across := sin(u * TAU)  # 1 is the leading edge.
					var c := front.lerp(back.darkened(0.06), smoothstep(-0.35, 0.05, outer))
					if edge >= 1.0:  # The white-flippered form: a broad band down both edges.
						return c.lerp(WHITE, smoothstep(0.50, 0.68, absf(across)))
					return c.lerp(WHITE, 0.9 * smoothstep(0.72, 0.92, -across) if edge > 0.0 else 0.0), 12 if edge >= 1.0 else 9, 7, Vector3.BACK)
		# Short legs set far back, and pale pink feet.
		var ankle := Vector3(s * 0.036, 0.019, 0.004)
		a.joint("leg_" + side, Vector3(s * 0.035, 0.070, -0.006), "all")
		m.ball(Vector3(s * 0.035, 0.050, -0.006), Vector3(0.028, 0.034, 0.032), front if not chick else back.lerp(front, 0.5), 8, 5)
		var out := Vector3(s * 0.26, 0, 1).normalized()
		var wide := Vector3(out.z, 0, -out.x)
		m.surf(12, 4, func(u: float, v: float) -> Vector3:
			var e := cos(u * TAU)
			var toe := absf(cos(e * PI))
			var reach := 0.075 * (0.94 - 0.10 * e * e) * lerpf(1.0, 0.84 + 0.16 * toe, v)
			return ankle + out * (v * reach - 0.020) + wide * e * lerpf(0.012, 0.033, sqrt(v)) + Vector3(0, -0.010 * v - 0.003 + sin(u * TAU) * lerpf(0.010, 0.005, v) * (0.02 if v > 0.99 or v < 0.01 else 1.0), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return feet.darkened(0.10 * absf(sin(cos(u * TAU) * PI)) * v + 0.55 * smoothstep(0.85, 1.0, v) * smoothstep(0.75, 1.0, absf(cos(cos(u * TAU) * PI)))), true)
	# Hardly any tail.
	a.joint("tail", Vector3(0, 0.052, -0.066), "body")
	a.loft([Vector3(0, 0.060, -0.050), Vector3(0, 0.040, -0.082), Vector3(0, 0.024, -0.104)], [Vector2(0.032, 0.020), Vector2(0.024, 0.010), Vector2(0.010, 0.004)], back.darkened(0.08), 8, 4)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # Quick little steps, rolling, bent forward with its flippers out behind.
			a.usual(what, t)
			var side := sin(a.way / ABOUT.stride * TAU)
			a.tilt("body", Vector3(0.24, 0.08 * side, 0))
			a.tilt("head", Vector3(-0.18, -0.08 * side, -0.09 * side))
			_fins(a, 0.36 + 0.08 * side, 0.36 - 0.08 * side, -0.38)
		"swim":  # Low in the water like a small blue duck, flippers doing the work beneath.
			var beat := sin(a.clock * 8.0)
			a.slide("all", Vector3(0, -0.105 + 0.006 * sin(a.clock * 2.2), 0))
			a.tilt("body", Vector3(1.38, 0, 0))
			a.slide("body", Vector3(0, 0.020, -0.07))
			a.tilt("head", Vector3(-1.10, 0, 0))
			a.tilt("tail", Vector3(-0.6, 0, 0))
			_fins(a, 0.90 + 0.35 * beat, 0.90 + 0.35 * beat, 0.0)
			for i in 2:
				a.tilt("leg_l" if i == 0 else "leg_r", Vector3(2.15 + 0.15 * sin(a.clock * 5.0 + i * PI), 0, 0))
				a.slide("leg_l" if i == 0 else "leg_r", Vector3(0, -0.018, -0.045))
			a.glance("head", 0.25, 2.2, 0.0)
		"habit":  # Shakes the sea off, starting at the head and ending at the tail.
			a.breathe()
			var s := fposmod(t, 4.6)
			var head := Animal.during(s, 0.5, 1.5, 0.25)
			var body := Animal.during(s, 1.1, 2.3, 0.30)
			var tail := Animal.during(s, 1.9, 3.0, 0.25)
			var after := Animal.during(s, 3.1, 4.3, 0.4)
			a.tilt("body", Vector3(0.20 * maxf(head, body), 0.20 * body * sin(t * 34.0), 0))
			a.tilt("head", Vector3(0.10 * head - 0.22 * after, (0.62 * head - 0.20 * body * (1.0 - head)) * sin(t * 34.0), 0.20 * head * sin(t * 34.0 + 0.8)))
			var out := maxf(0.55 * body, 0.30 * head)
			_fins(a, out + 0.24 * body * sin(t * 40.0), out - 0.24 * body * sin(t * 40.0), 0.0)
			a.tilt("tail", Vector3(-0.25 * tail, 0.75 * tail * sin(t * 38.0), 0))
			a.swell("body", Vector3(1.0 + 0.05 * after, 1.0, 1.0 + 0.05 * after))
		"gentle":  # Leans in close and mutters something.
			a.breathe()
			var k := Animal.during(t, 0.0, 3.7, 0.7)
			var say := maxf(0.0, sin(t * 13.0)) * k * Animal.during(t, 0.8, 3.0, 0.1) * (1.0 if fposmod(t, 1.1) < 0.75 else 0.0)
			a.tilt("body", Vector3(0.42, 0, 0) * k)
			a.watch("head", 0.5 * k)
			a.tilt("head", Vector3(-0.34 - 0.06 * say, 0, 0.26) * k)
			a.tilt("jaw", Vector3(0.34 * say, 0, 0))
			_fins(a, 0.18 * k, 0.18 * k, -0.45 * k)
		"sleep":  # On its feet, with its head sunk between its shoulders.
			a.shut = true
			a.breathe("body", 0.028, 0.22)
			a.tilt("body", Vector3(0.06, 0, 0))
			a.slide("head", Vector3(0, -0.026, 0))
			a.tilt("head", Vector3(0.42, 0.25, 0.06))
			_fins(a, -0.03, -0.03, 0.0)
		_:
			a.usual(what, t)
			a.tilt("body", Vector3(0.07, 0, 0))
			var fuss := Animal.during(fposmod(a.clock, 6.1), 1.0, 1.8, 0.25)  # A shuffle of the flippers now and then.
			_fins(a, 0.02 + 0.45 * fuss, 0.02 + 0.45 * fuss, -0.1)


## Flippers away from its sides, `l` and `r`, and swung forward.
static func _fins(a: Animal, l: float, r: float, forward: float) -> void:
	a.tilt("fin_l", Vector3(-forward, 0, -l))
	a.tilt("fin_r", Vector3(-forward, 0, r))
