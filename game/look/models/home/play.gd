extends RefCounted
## Things to play with. See FurnitureModels for what the dictionaries mean, and play/home/play.gd for what they do.

const HEIGHT := {"pinwheel": 1.34, "beach_ball": 0.64, "bubble_bowl": 0.66, "drum": 0.62, "music_box": 0.98, "kite": 1.12, "weathervane": 1.72,
	"marimba": 0.66, "wind_harp": 1.58, "sandpit": 0.44, "telescope": 1.42, "gramophone": 1.52, "crab_slide": 1.12}
const UNDER := {"pinwheel": [0.26, 0.24, 0.75], "beach_ball": [0.28, 0.28, 0.70], "bubble_bowl": [0.40, 0.38, 0.80], "drum": [0.38, 0.38, 0.82],
	"music_box": [0.42, 0.34, 0.80], "kite": [0.40, 0.30, 0.62], "weathervane": [0.36, 0.34, 0.80], "marimba": [0.98, 0.42, 0.72],
	"wind_harp": [0.46, 0.34, 0.80], "sandpit": [1.02, 1.02, 0.72], "telescope": [0.44, 0.42, 0.62], "gramophone": [0.46, 0.44, 0.82],
	"crab_slide": [0.96, 0.32, 0.70]}
const TOUCH := {"marimba": [Vector3(-0.70, 0.56, 0), Vector3(-0.35, 0.56, 0), Vector3(0, 0.56, 0), Vector3(0.35, 0.56, 0), Vector3(0.70, 0.56, 0)],
	"sandpit": [Vector3(-0.45, 0.15, 0.4), Vector3(0.45, 0.15, 0.4), Vector3(0, 0.25, 0), Vector3(-0.45, 0.15, -0.4), Vector3(0.45, 0.15, -0.4)],
	"crab_slide": [Vector3(-0.60, 0.45, 0), Vector3(0, 0.40, 0), Vector3(0.60, 0.15, 0)],
	"pinwheel": [Vector3(0, 0.98, 0.1), Vector3(0, 0.4, 0)], "weathervane": [Vector3(0, 1.38, 0), Vector3(0, 0.6, 0)],
	"gramophone": [Vector3(0, 1.10, 0), Vector3(0, 0.45, 0)], "telescope": [Vector3(0, 1.15, 0), Vector3(0, 0.5, 0)], "wind_harp": [Vector3(0, 1.1, 0), Vector3(0, 0.5, 0)]}
const PAINT := {"pinwheel": HomeKit.CORAL, "beach_ball": HomeKit.CORAL, "drum": HomeKit.CORAL, "kite": HomeKit.CORAL, "music_box": HomeKit.CORAL,
	"weathervane": WHALE, "crab_slide": HomeKit.CORAL, "sandpit": HomeKit.CORAL, "bubble_bowl": HomeKit.SEA}
const MATTER := {"pinwheel": "wood", "beach_ball": "cloth", "bubble_bowl": "stone", "drum": "wood", "music_box": "wood", "kite": "cloth", "weathervane": "stone",
	"marimba": "wood", "wind_harp": "wood", "sandpit": "wood", "telescope": "wood", "gramophone": "wood", "crab_slide": "wood"}
const MOVES := {"pinwheel": {"wheel": HUB}, "kite": {"kite": KITE_AT, "string": Vector3.ZERO}, "weathervane": {"vane": Vector3(0, 1.20, 0)},
	"music_box": {"crab": Vector3(0, 0.55, 0.02), "key": Vector3(0.40, 0.36, 0)}, "gramophone": {"record": RECORD},
	"wind_harp": {"strings": Vector3.ZERO},
	"marimba": {"bar_0": Vector3.ZERO, "bar_1": Vector3.ZERO, "bar_2": Vector3.ZERO, "bar_3": Vector3.ZERO, "bar_4": Vector3.ZERO, "bar_5": Vector3.ZERO, "bar_6": Vector3.ZERO, "bar_7": Vector3.ZERO}}

const HUB := Vector3(0, 0.98, 0.10)
const WHALE := Color("3f7f92")
const RECORD := Vector3(0.0, 0.70, 0.08)
const SKIN := 0.60  ## How high the skin of the drum is, and how wide.
const SKIN_WIDE := 0.33
const BALL := 0.31
const SAND := Color("ecd09a")
const WET := Color("d8b274")
const SAND_TOP := 0.13

## For the small crabs that climb the slide, in its own space: the foot of the ladder, the place to sit at the top, and
## where the slide lets go of them. The way down is a curve, see on_slide().
const LADDER := Vector3(-0.90, 0.0, 0.0)
const TOP := Vector3(-0.52, 0.72, 0.0)
const BOTTOM := Vector3(0.88, 0.07, 0.0)


static func _hoop(m: MeshKit, at: Vector3, radius: Vector2, thick: float, color: Color, flat := true, count := 16) -> void:
	var ring := []
	var wide := []
	for i in count + 1:
		var a := i * TAU / count
		ring.append(at + (Vector3(cos(a) * radius.x, 0, sin(a) * radius.y) if flat else Vector3(cos(a) * radius.x, sin(a) * radius.y, 0)))
		wide.append(thick)
	m.tube(ring, wide, color, 6, count)


## A rounded block, soft at every edge. `half` is half its size.
static func _block(m: MeshKit, at: Vector3, half: Vector3, color: Variant, soft := 0.18, nu := 16, nv := 6, power := 5.0) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var a := u * TAU + PI / nu
		var k := pow(pow(absf(cos(a)), power) + pow(absf(sin(a)), power), -1.0 / power)
		var row: Array = [[-1.0, 0.0], [-1.0, 1.0 - soft], [-1.0 + soft, 1.0], [1.0 - soft, 1.0], [1.0, 1.0 - soft], [1.0, 0.0]][mini(roundi(v * 5.0), 5)] if nv <= 6 else [sin((v - 0.5) * PI), pow(cos((v - 0.5) * PI), 0.4)]
		return at + Vector3(cos(a) * k * half.x * row[1], row[0] * half.y, sin(a) * k * half.z * row[1]), color, true)


# --- Pinwheel ---------------------------------------------------------------------------------------------------------


static func _pinwheel(m: MeshKit) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.05, 0), Vector3(0.21, 0.12, 0.19), HomeKit.STONE, 14, 8, 0.06)
	m.part(2, "post")
	m.tube([Vector3(0, 0, 0), Vector3(0.012, 0.5, 0), Vector3(0, 1.02, 0)], [0.036, 0.030, 0.026], HomeKit.PALE_WOOD, 8, 6)
	HomeKit.binding(m, Vector3(0.008, 0.20, 0), 0.042, 0.07, 3)
	m.tube([Vector3(0, 0.98, -0.045), Vector3(0, 0.98, 0.08)], [0.014, 0.014], HomeKit.DARK_WOOD, 6, 1)


## Six folded sails, each with one corner brought in to the middle.
static func _pinwheel__wheel(m: MeshKit) -> void:
	for i in 6:
		var turn := Basis(Vector3.BACK, i * TAU / 6.0)
		var color: Color = [HomeKit.CORAL, HomeKit.CREAM][i % 2]
		m.surf(12, 7, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var out := 0.04 + 0.32 * v
			var wide := 0.035 + 0.125 * sin(clampf(v * 1.12, 0.0, 1.0) * PI * 0.80)
			if v > 0.99:
				wide = 0.03
			var side := cos(a)
			var curl := 0.105 * pow(maxf(0.0, side * 0.5 + 0.5), 1.6) * sin(PI * clampf(v * 0.9 + 0.12, 0.0, 1.0))
			return HUB + turn * Vector3(side * wide + 0.055 * v, out, sin(a) * 0.012 + curl),
			func(u: float, _v: float, _p: Vector3) -> Color: return color.darkened(0.13 * (0.5 - 0.5 * cos(u * TAU))), true)
	m.ball(HUB + Vector3(0, 0, 0.05), Vector3(0.056, 0.056, 0.045), HomeKit.GOLD, 12, 7)


# --- Beach ball -------------------------------------------------------------------------------------------------------


static func _beach_ball(m: MeshKit) -> void:
	var lean := Basis(Vector3(0.6, 0, 1).normalized(), 0.55)
	var middle := Vector3(0, BALL, 0)
	var colors := [HomeKit.CORAL, HomeKit.CREAM, HomeKit.GOLD, HomeKit.CREAM, Color("4f93a5"), HomeKit.CREAM]
	m.part(1, "shape")
	m.keep_shape = true
	for i in 6:
		m.surf(4, 12, func(u: float, v: float) -> Vector3:
			var a := (i + u) * TAU / 6.0
			var b := lerpf(0.05, 0.95, v) * PI
			return middle + lean * Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)) * BALL * (1.0 - 0.012 * absf(u * 2.0 - 1.0)), colors[i], false, true)
	for s: float in [1.0, -1.0]:
		m.ball(middle + lean * Vector3(0, s * BALL * 0.965, 0), Vector3(0.062, 0.030, 0.062), HomeKit.CREAM, 12, 5)
	m.ball(middle + lean * Vector3(0, BALL * 1.045, 0), Vector3(0.018, 0.014, 0.018), HomeKit.GOLD, 6, 4)


# --- Bubble bowl ------------------------------------------------------------------------------------------------------


static func _bubble_bowl(m: MeshKit) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.22], [0.03, 0.24], [0.08, 0.15], [0.13, 0.15], [0.18, 0.26], [0.28, 0.37], [0.37, 0.405], [0.40, 0.395], [0.40, 0.36], [0.33, 0.33], [0.31, 0.0]],
		func(_u: float, v: float, p: Vector3) -> Color: return HomeKit.SEA.lerp(HomeKit.CREAM, float(p.y > 0.34)).darkened(0.12 * float(v < 0.35)), 24)
	m.part(2, "hang")
	var foam := [[0.0, 0.0, 0.17], [0.19, 0.07, 0.12], [-0.17, 0.10, 0.13], [-0.13, -0.15, 0.12], [0.12, -0.17, 0.13], [0.02, 0.21, 0.11], [0.26, -0.07, 0.08], [-0.27, -0.03, 0.08]]
	m.glow = 0.12
	for f: Array in foam:
		m.ball(Vector3(f[0], 0.36 + f[2] * 0.25, f[1]), f[2], m.vary([Color("dff1f0"), Color("f6e3ea"), Color("fdf8ec")][foam.find(f) % 3], 0.02), 12, 7)
	m.glow = 0.0
	m.part(3, "hang")  # The wand, leaning in the suds.
	m.tube([Vector3(0.10, 0.38, 0.10), Vector3(0.23, 0.47, 0.17), Vector3(0.33, 0.535, 0.22)], [0.017, 0.017, 0.017], HomeKit.CORAL, 7, 4)
	var ring := []
	var wide := []
	var along := Vector3(0.10, 0.10, 0.0).normalized()
	var across := Vector3(-0.6, 0.6, 0.5).normalized()
	for i in 17:
		var a := i * TAU / 16.0
		ring.append(Vector3(0.405, 0.582, 0.255) + along * cos(a) * 0.105 + across * sin(a) * 0.105)
		wide.append(0.017)
	m.tube(ring, wide, HomeKit.CORAL, 6, 16)


## A bubble is a thin bright skin with nothing in it, so it is a ring that always faces whoever looks, with two highlights.
static func _bubble(m: MeshKit) -> void:
	m.glow = 0.35
	m.surf(24, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := v * TAU
		return Vector3(cos(a) * (0.108 + cos(b) * 0.0085), sin(a) * (0.108 + cos(b) * 0.0085), sin(b) * 0.0085),
		func(u: float, _v: float, _p: Vector3) -> Color:
			return Color("7fc9d8").lerp(Color("f39ac0"), 0.5 + 0.5 * sin(u * TAU + 0.6)).lerp(Color("ffe9a8"), 0.55 * maxf(0.0, sin(u * TAU * 2.0 + 1.0))), true)
	var shine := []
	for i in 6:
		var a := 1.75 + i * 0.17
		shine.append(Vector3(cos(a) * 0.074, sin(a) * 0.074, 0.01))
	m.tube(shine, [0.004, 0.012, 0.015, 0.015, 0.012, 0.004], Color("fffdf4"), 5, 6)
	m.ball(Vector3(0.058, -0.052, 0.01), Vector3(0.012, 0.012, 0.006), Color("fffdf4"), 6, 4)
	m.glow = 0.0


# --- Drum -------------------------------------------------------------------------------------------------------------


static func _drum(m: MeshKit) -> void:
	m.part(1, "post")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.23], [0.02, 0.25], [0.20, 0.285], [0.40, 0.325], [0.55, 0.335], [0.56, 0.0]], HomeKit.CORAL, 24)
	_hoop(m, Vector3(0, 0.045, 0), Vector2(0.262, 0.262), 0.028, HomeKit.DARK_WOOD, true, 20)
	m.part(2, "drape")
	HomeKit.turned(m, Vector3.ZERO, [[0.50, 0.342], [0.565, 0.352], [0.592, 0.335], [SKIN, 0.29], [SKIN + 0.004, 0.15], [SKIN + 0.004, 0.0]], func(_u: float, _v: float, p: Vector3) -> Color:
		return HomeKit.CREAM.darkened(0.14 * (1.0 - smoothstep(0.08, 0.17, Vector2(p.x, p.z).length()))), 24)
	m.part(3, "rope")
	_hoop(m, Vector3(0, 0.525, 0), Vector2(0.355, 0.355), 0.022, HomeKit.GOLD, true, 20)
	var zig := []
	var wide := []
	for i in 21:
		var a := i * TAU / 20.0
		zig.append(Vector3(cos(a) * (0.346 if i % 2 else 0.284), 0.50 if i % 2 else 0.09, sin(a) * (0.346 if i % 2 else 0.284)))
		wide.append(0.014)
	for i in 20:
		m.tube([zig[i], zig[i + 1]], [0.014, 0.014], HomeKit.ROPE, 5, 1)


# --- Music box --------------------------------------------------------------------------------------------------------


static func _music_box(m: MeshKit) -> void:
	var wood := Color("9a6a45")
	m.part(1, "lay")
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.18, 0.18]:
			m.ball(Vector3(x, 0.07, z), Vector3(0.062, 0.075, 0.062), HomeKit.DARK_WOOD, 8, 4)
	_block(m, Vector3(0, 0.31, 0), Vector3(0.36, 0.19, 0.27), wood, 0.12, 14)
	m.part(2, "hang")
	_block(m, Vector3(0, 0.49, 0), Vector3(0.375, 0.026, 0.285), HomeKit.GOLD, 0.3, 14)
	_block(m, Vector3(0, 0.505, 0), Vector3(0.315, 0.020, 0.225), HomeKit.CORAL, 0.3, 14)
	m.part(3, "hang")  # The lid stands open behind.
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.20), Vector3(0, 0.735, -0.315))
	_block(m, Vector3(0, -0.028, 0), Vector3(0.37, 0.045, 0.24), wood, 0.35, 14)
	_block(m, Vector3(0, 0.020, 0), Vector3(0.30, 0.012, 0.175), HomeKit.CORAL, 0.4, 14)
	m.xf = Transform3D()
	m.part(4, "hang")
	for s: float in [-1.0, 0.0, 1.0]:  # Shells along the front.
		m.surf(7, 3, func(u: float, v: float) -> Vector3:
			var b := lerpf(-1.3, 1.3, u)
			var r := 0.085 * v * (1.0 + 0.06 * cos(u * TAU * 4.0))
			return Vector3(s * 0.19 + sin(b) * r, 0.27 + cos(b) * r, 0.272 + 0.018 * sin(v * PI)), HomeKit.CREAM.darkened(0.05 * absf(s)), false, false)
		m.ball(Vector3(s * 0.19, 0.27, 0.272), Vector3(0.026, 0.02, 0.018), HomeKit.GOLD, 5, 4)


static func _music_box__crab(m: MeshKit) -> void:
	var at := Vector3(0, 0.535, 0.02)
	HomeKit.turned(m, at, [[0.0, 0.15], [0.018, 0.155], [0.028, 0.14], [0.028, 0.0]], HomeKit.CREAM, 16)
	at.y += 0.03
	var body := Color("ea7d5a")
	m.ball(at + Vector3(0, 0.055, 0.07), Vector3(0.075, 0.048, 0.060), body, 9, 6)
	for s: float in [-1.0, 1.0]:
		m.stick(at + Vector3(s * 0.028, 0.08, 0.10), at + Vector3(s * 0.034, 0.145, 0.115), 0.008, body, 5)
		m.ball(at + Vector3(s * 0.034, 0.152, 0.117), 0.019, Color("2c2a30"), 6, 4)
		m.ball(at + Vector3(s * 0.095, 0.06, 0.125), Vector3(0.036, 0.032, 0.044), body.lightened(0.08), 7, 5)
		for i in 2:
			m.stick(at + Vector3(s * 0.05, 0.045, 0.05 - i * 0.045), at + Vector3(s * 0.115, 0.004, 0.055 - i * 0.075), 0.011, body.darkened(0.08), 5)
	m.surf(14, 11, func(u: float, v: float) -> Vector3:  # Its shell, wound to a point.
		var a := u * TAU
		var whorl := 0.5 + 0.5 * cos((v * 3.0 + u) * TAU)
		var r := 0.100 * pow(1.0 - v, 0.65) * (0.84 + 0.16 * whorl) * sin(minf(1.0, v * 4.0 + 0.25) * PI * 0.5)
		return at + Vector3(0, 0.105, -0.035) + Basis(Vector3.RIGHT, -0.60) * Vector3(cos(a) * r, -0.065 + 0.235 * v, sin(a) * r),
		func(u: float, v: float, _p: Vector3) -> Color:
			return HomeKit.GOLD.lerp(Color("fff1cf"), 0.8 * pow(0.5 - 0.5 * cos((v * 3.0 + u) * TAU), 2.0)), true)


static func _music_box__key(m: MeshKit) -> void:
	m.tube([Vector3(0.34, 0.36, 0), Vector3(0.44, 0.36, 0)], [0.014, 0.014], HomeKit.BRASS, 6, 1)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.445, 0.36 + s * 0.050, 0), Vector3(0.016, 0.048, 0.036), HomeKit.BRASS, 7, 5)


# --- Kite -------------------------------------------------------------------------------------------------------------


const PEG := Vector3(-0.22, 0.34, 0.12)  ## Where the string is wound.
const KITE_AT := Vector3(0.08, 0.62, -0.02)
const ALOFT := Vector3(0.9, 4.3, -1.1)  ## Where it flies, from the foot of its peg.


## How the kite stands against its peg.
static func kite_rest() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.30) * Basis(Vector3.BACK, -0.16), KITE_AT)


## The kite's part of the thing, some way up: 0 on its peg, 1 in the sky. `time` moves it about. The wind
## blows the same way whichever way the peg looks.
static func fly(node: Node3D, up: float, time: float) -> void:
	var kite := node.get_node_or_null("kite") as Node3D
	var line := node.get_node_or_null("line") as Node3D
	var slack := node.get_node_or_null("string") as Node3D
	if kite == null or line == null or slack == null:
		return
	var back := node.basis.orthonormalized().inverse()
	var k := smoothstep(0.0, 1.0, up)
	var sky := ALOFT + Vector3(0.45 * sin(time * 0.55), 0.16 * sin(time * 1.1) + 0.10 * sin(time * 0.7), 0.25 * sin(time * 0.4))
	var from := node.basis.orthonormalized() * KITE_AT
	var at := from.lerp(sky, k) + Vector3(0.5 * sin(k * PI) * sin(k * 9.0), 0, 0)
	var tilt := Basis(Vector3.UP, -0.25 + 0.16 * sin(time * 0.55 + 1.4)) * Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.BACK, -0.22 + 0.17 * sin(time * 0.8))
	var rest := kite_rest().basis
	kite.position = back * at
	kite.basis = Basis(Quaternion(Basis.IDENTITY).slerp(Quaternion((back * tilt * rest.inverse()).orthonormalized()), k)).scaled(Vector3.ONE * (1.0 + 0.55 * k))
	slack.visible = k <= 0.0
	line.visible = k > 0.0
	var to := kite.position + kite.basis * (rest * Vector3(0, 0.02, 0.04)) - PEG
	var y := to.normalized()
	var x := y.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	line.position = PEG
	line.basis = Basis(x, to, x.cross(y))


static func _kite(m: MeshKit) -> void:
	m.part(1, "post")
	m.tube([Vector3(-0.22, 0, 0.12), Vector3(-0.225, 0.25, 0.12), Vector3(-0.21, 0.50, 0.12)], [0.050, 0.046, 0.040], HomeKit.WOOD, 8, 4)
	m.ball(Vector3(-0.21, 0.51, 0.12), Vector3(0.058, 0.040, 0.058), HomeKit.DARK_WOOD, 10, 6)
	m.ball(Vector3(-0.22, 0.02, 0.12), Vector3(0.12, 0.055, 0.11), HomeKit.STONE, 10, 5, 0.08)
	m.part(2, "rope")
	m.ball(PEG, Vector3(0.088, 0.085, 0.088), HomeKit.ROPE, 12, 7)
	HomeKit.binding(m, PEG, 0.087, 0.10, 5)


## A stretched diamond with crossed sticks and a tail of bows.
static func _kite__kite(m: MeshKit) -> void:
	m.xf = kite_rest()
	var corners := [Vector2(0, 0.40), Vector2(0.31, 0.10), Vector2(0, -0.46), Vector2(-0.31, 0.10)]
	var middle := Vector3(0, 0.10, 0.055)
	var paints := [HomeKit.GOLD, HomeKit.CORAL, HomeKit.CREAM, HomeKit.CORAL]
	for face: float in [1.0, -1.0]:  # A front and a back.
		for i in 4:
			var a := Vector3(corners[i].x, corners[i].y, 0)
			var b := Vector3(corners[(i + 1) % 4].x, corners[(i + 1) % 4].y, 0)
			var mid := middle + Vector3(0, 0, -0.008 if face < 0.0 else 0.0)
			var color: Color = paints[i]
			m.quad(mid, a, (a + b) * 0.5 * 0.985, b, color.darkened(0.0 if face > 0.0 else 0.10), Vector3(0, 0, -face))
	for i in 4:
		m.tube([Vector3(corners[i].x, corners[i].y, 0), Vector3(corners[(i + 1) % 4].x, corners[(i + 1) % 4].y, 0)], [0.014, 0.014], HomeKit.DARK_WOOD, 5, 1)
	m.tube([Vector3(0, 0.40, 0), middle + Vector3(0, 0, 0.010), Vector3(0, -0.46, 0)], [0.011, 0.011, 0.011], HomeKit.PALE_WOOD, 5, 6)
	m.tube([Vector3(-0.31, 0.10, 0), middle + Vector3(0, 0, 0.010), Vector3(0.31, 0.10, 0)], [0.011, 0.011, 0.011], HomeKit.PALE_WOOD, 5, 6)
	# The tail curls round on the ground until there is wind under it.
	var tail := []
	for i in 9:
		var t := i / 8.0
		tail.append(Vector3(0.36 * t + 0.05 * sin(t * 8.0), -0.46 + 0.06 * sin(t * PI) - 0.02 * t, 0.08 + 0.16 * sin(t * PI)))
	m.sway = 0.0
	m.tube(tail, tail.map(func(_p: Vector3) -> float: return 0.011), HomeKit.ROPE, 5, 14, func(_u: float, v: float) -> float: return 0.10 * v)
	for i: int in [2, 4, 6, 8]:
		m.sway = 0.10 * i / 8.0
		var p: Vector3 = tail[i]
		for s: float in [-1.0, 1.0]:
			m.ball(p + Vector3(s * 0.045, 0.015, 0.0), Vector3(0.045, 0.034, 0.018), [HomeKit.CORAL, HomeKit.GOLD, Color("4f93a5"), HomeKit.CORAL][i / 2 - 1], 7, 5)
	m.sway = 0.0
	m.xf = Transform3D()


## The string while it stands: from the peg, loosely, to the back of the kite.
static func _kite__string(m: MeshKit) -> void:
	var to := kite_rest() * Vector3(0, 0.10, 0.07)
	m.tube([PEG + Vector3(0.05, 0, 0.07), PEG.lerp(to, 0.5) + Vector3(0.02, -0.10, 0.13), to], [0.008, 0.008, 0.008], HomeKit.ROPE, 4, 8)


## A metre of string, to be stretched.
static func _line(m: MeshKit) -> void:
	m.tube([Vector3.ZERO, Vector3(0, 1, 0)], [0.013, 0.011], HomeKit.CANVAS, 4, 1)


# --- Weathervane ------------------------------------------------------------------------------------------------------


static func _weathervane(m: MeshKit) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.07, 0), Vector3(0.30, 0.13, 0.28), HomeKit.STONE, 12, 6, 0.06)
	m.ball(Vector3(0.02, 0.19, -0.01), Vector3(0.20, 0.09, 0.19), HomeKit.DARK_STONE, 10, 5, 0.06)
	m.part(2, "post")
	m.tube([Vector3(0, 0.1, 0), Vector3(0, 0.6, 0), Vector3(0, 1.14, 0)], [0.050, 0.042, 0.032], HomeKit.PALE_WOOD, 8, 3)
	HomeKit.binding(m, Vector3(0, 0.30, 0), 0.053, 0.08, 3)
	m.part(3, "hang")
	m.ball(Vector3(0, 0.86, 0), 0.058, HomeKit.BRASS, 8, 5)
	for i in 4:
		var way := Vector3(sin(i * PI * 0.5), 0, cos(i * PI * 0.5))
		m.stick(Vector3(0, 0.86, 0), Vector3(0, 0.86, 0) + way * 0.27, 0.016, HomeKit.IRON, 6)
		m.ball(Vector3(0, 0.86, 0) + way * 0.28, 0.034, HomeKit.BRASS if i else HomeKit.CORAL, 7, 4)
	m.ball(Vector3(0, 1.15, 0), 0.050, HomeKit.BRASS, 8, 5)


## A whale, nose first along +z, riding on an arrow.
static func _weathervane__vane(m: MeshKit) -> void:
	var y := 1.40
	m.tube([Vector3(0, 1.17, 0), Vector3(0, 1.30, 0)], [0.022, 0.022], HomeKit.IRON, 6, 1)
	m.tube([Vector3(0, 1.20, -0.44), Vector3(0, 1.20, 0.40)], [0.018, 0.018], HomeKit.IRON, 6, 1)
	m.tube([Vector3(0, 1.20, 0.36), Vector3(0, 1.20, 0.56)], [0.070, 0.004], HomeKit.BRASS, 8, 1)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0, 1.20 + s * 0.035, -0.42), Vector3(0.012, 0.045, 0.085), HomeKit.BRASS, 8, 5)
	m.surf(14, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var z := lerpf(0.42, -0.40, v)
		var r := 0.185 * pow(sin(minf(v * 1.9 + 0.02, 1.0) * PI * 0.5), 0.62) * lerpf(1.0, 0.16, smoothstep(0.30, 1.0, v))
		if v < 0.001 or v > 0.999:
			r = 0.0
		var up := 0.17 * smoothstep(0.55, 1.0, v)
		return Vector3(cos(a) * r * 0.86, y + up + sin(a) * r, z),
		func(u: float, v: float, _p: Vector3) -> Color:
			return WHALE.lerp(HomeKit.CREAM, smoothstep(0.35, 0.65, -sin(u * TAU)) * (1.0 - smoothstep(0.45, 0.75, v))), true)
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis(Vector3.UP, s * 0.55), Vector3(0, y + 0.165, -0.40))
		m.ball(Vector3(s * 0.080, 0, -0.03), Vector3(0.120, 0.024, 0.062), WHALE, 9, 5)
		m.xf = Transform3D(Basis(Vector3.BACK, s * -0.5), Vector3(s * 0.15, y - 0.08, 0.10))
		m.ball(Vector3(s * 0.05, 0, -0.03), Vector3(0.095, 0.020, 0.055), WHALE, 8, 5)
		m.xf = Transform3D()
		m.ball(Vector3(s * 0.134, y + 0.030, 0.225), Vector3(0.018, 0.024, 0.024), Color("22303a"), 6, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0, y + 0.16, 0.12), Vector3(0, y + 0.27, 0.12 + s * 0.02), Vector3(0, y + 0.30, 0.12 + s * 0.09), Vector3(0, y + 0.25, 0.12 + s * 0.13)], [0.016, 0.018, 0.020, 0.012], HomeKit.CREAM, 5, 6)


# --- Marimba ----------------------------------------------------------------------------------------------------------


const BARS := 8
const BAR_COLORS := ["b8493a", "d9694a", "e58b3f", "e9b44c", "9fb25a", "5f9a78", "4f93a5", "5b6f9c"]
const BAR_TOP := 0.60


static func bar_at(i: int) -> Vector3:
	return Vector3(-0.77 + i * 0.22, BAR_TOP - 0.02, 0)


static func bar_long(i: int) -> float:
	return 0.42 - i * 0.026


static func _marimba(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		var z := lerpf(0.30, 0.20, s * 0.5 + 0.5)
		for f: float in [-1.0, 1.0]:
			m.tube([Vector3(s * 0.90, 0.0, f * (z + 0.07)), Vector3(s * 0.86, 0.54, f * (z - 0.03))], [0.040, 0.034], HomeKit.DARK_WOOD, 8, 1)
		m.tube([Vector3(s * 0.88, 0.22, -z), Vector3(s * 0.88, 0.22, z)], [0.026, 0.026], HomeKit.WOOD, 7, 1)
	m.part(3, "lay")
	for f: float in [-1.0, 1.0]:
		m.tube([Vector3(-0.92, 0.535, f * 0.27), Vector3(0.92, 0.535, f * 0.17)], [0.032, 0.032], HomeKit.DARK_WOOD, 8, 1)
	m.part(4, "hang")
	for i in BARS:  # A gourd under each bar, smaller as the note goes up.
		var r := 0.108 - 0.006 * i
		var at := bar_at(i) - Vector3(0, 0.075, 0)
		HomeKit.turned(m, at, [[0.0, 0.055], [-0.05, r * 0.72], [-0.13, r], [-0.21, r * 0.80 - 0.004 * i], [-0.265 + 0.006 * i, 0.0]], m.vary(Color("c98d4e"), 0.05), 10)


static func _a_bar(m: MeshKit, i: int) -> void:
	var color := Color(BAR_COLORS[i])
	var at := bar_at(i)
	_block(m, at, Vector3(0.094, 0.027, bar_long(i)), color, 0.35, 16, 5, 7.0)
	for s: float in [-1.0, 1.0]:
		m.ball(at + Vector3(0, 0.026, s * lerpf(0.27, 0.17, i / 7.0)), Vector3(0.017, 0.011, 0.017), HomeKit.CREAM, 6, 4)


static func _marimba__bar_0(m: MeshKit) -> void: _a_bar(m, 0)
static func _marimba__bar_1(m: MeshKit) -> void: _a_bar(m, 1)
static func _marimba__bar_2(m: MeshKit) -> void: _a_bar(m, 2)
static func _marimba__bar_3(m: MeshKit) -> void: _a_bar(m, 3)
static func _marimba__bar_4(m: MeshKit) -> void: _a_bar(m, 4)
static func _marimba__bar_5(m: MeshKit) -> void: _a_bar(m, 5)
static func _marimba__bar_6(m: MeshKit) -> void: _a_bar(m, 6)
static func _marimba__bar_7(m: MeshKit) -> void: _a_bar(m, 7)


# --- Wind harp --------------------------------------------------------------------------------------------------------


const HARP_STRINGS := 7


static func _wind_harp(m: MeshKit) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.07, 0), Vector3(0.36, 0.12, 0.26), HomeKit.STONE, 12, 6, 0.06)
	m.part(2, "shape")  # The belly it hums with.
	m.ball(Vector3(0, 0.30, 0), Vector3(0.27, 0.19, 0.16), Color("b5763f"), 16, 8)
	_hoop(m, Vector3(0, 0.32, 0.150), Vector2(0.075, 0.060), 0.014, HomeKit.CREAM, false, 14)
	m.ball(Vector3(0, 0.32, 0.143), Vector3(0.070, 0.055, 0.020), HomeKit.DARK_WOOD.darkened(0.45), 12, 6)
	for s: float in [-1.0, 1.0]:
		m.part(3 if s < 0.0 else 4, "post")
		m.tube([Vector3(s * 0.16, 0.36, 0), Vector3(s * 0.36, 0.66, 0), Vector3(s * 0.33, 1.05, 0), Vector3(s * 0.31, 1.34, 0), Vector3(s * 0.43, 1.48, 0), Vector3(s * 0.40, 1.555, 0)],
			[0.062, 0.056, 0.048, 0.044, 0.036, 0.022], HomeKit.PALE_WOOD, 8, 14)
	m.part(5, "lay")
	m.tube([Vector3(-0.40, 1.31, 0.0), Vector3(0, 1.36, 0.0), Vector3(0.40, 1.31, 0.0)], [0.040, 0.046, 0.040], HomeKit.WOOD, 9, 8)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.285, 1.33, 0), Vector3(s * 0.345, 1.325, 0)], [0.056, 0.056], HomeKit.ROPE, 8, 1)
	m.part(6, "hang")
	m.surf(12, 5, func(u: float, v: float) -> Vector3:
		var b := lerpf(-1.35, 1.35, u)
		var r := 0.135 * v * (1.0 + 0.06 * cos(u * TAU * 5.0))
		return Vector3(sin(b) * r, 1.345 + cos(b) * r, 0.045 + 0.028 * sin(v * PI)), func(u: float, v: float, _p: Vector3) -> Color:
			return HomeKit.CORAL.lerp(HomeKit.CREAM, 0.5 - 0.5 * cos(u * TAU * 5.0) * v), false, false)
	m.surf(12, 4, func(u: float, v: float) -> Vector3:
		var b := lerpf(-1.35, 1.35, u)
		var r := 0.135 * v * (1.0 + 0.06 * cos(u * TAU * 5.0))
		return Vector3(-sin(b) * r, 1.345 + cos(b) * r, 0.035), HomeKit.CORAL, false, false)


static func _wind_harp__strings(m: MeshKit) -> void:
	for i in HARP_STRINGS:
		var x := (i - 3.0) / 3.0
		m.stick(Vector3(x * 0.155, 0.46 - 0.035 * x * x, 0.055), Vector3(x * 0.235, 1.345 - 0.012 * x * x, 0.030), 0.0125, [HomeKit.GOLD, HomeKit.CREAM][i % 2], 5)


# --- Sandpit ----------------------------------------------------------------------------------------------------------


static func _sandpit(m: MeshKit) -> void:
	m.part(1, "set")
	m.glow = -1.75
	m.surf(28, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 8.0) + pow(absf(sin(a)), 8.0), -0.125)
		var r := v * 0.90 * k
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		return p + Vector3(0, SAND_TOP + 0.012 * sin(p.x * 9.0 + sin(p.z * 5.0)) * (1.0 - v) + 0.035 * smoothstep(0.7, 1.0, v), 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return SAND.lerp(WET, 0.25 * smoothstep(0.75, 1.0, v)), true, false)
	m.glow = 0.0
	m.part(2, "lay")
	for i in 4:
		m.xf = Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		m.tube([Vector3(-0.92, 0.115, 0.93), Vector3(0, 0.125, 0.94), Vector3(0.92, 0.115, 0.93)], [0.085, 0.092, 0.085], m.vary([HomeKit.WOOD, HomeKit.PALE_WOOD][i % 2], 0.04), 10, 5)
	m.part(3, "set")
	for i in 4:
		m.xf = Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		m.ball(Vector3(0.93, 0.11, 0.93), Vector3(0.14, 0.13, 0.14), m.vary(HomeKit.STONE, 0.05), 12, 7, 0.06)
	m.xf = Transform3D()
	m.part(4, "hang")  # A bucket on its side, and a spade stuck in the sand.
	m.xf = Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.64, SAND_TOP, 0.62))
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.080], [0.16, 0.115], [0.18, 0.125], [0.18, 0.105], [0.09, 0.092], [0.09, 0.0]], HomeKit.CORAL, 16)
	m.tube(range(9).map(func(i: int) -> Vector3: return Vector3(cos(i * PI / 8.0) * 0.115, 0.17 + sin(i * PI / 8.0) * 0.115, 0)), range(9).map(func(_i: int) -> float: return 0.009), HomeKit.CREAM, 5, 8)
	m.xf = Transform3D(Basis(Vector3.BACK, 0.22) * Basis(Vector3.UP, 0.5), Vector3(-0.66, SAND_TOP, 0.66))
	m.ball(Vector3(0, 0.03, 0), Vector3(0.062, 0.085, 0.018), HomeKit.CORAL, 10, 6)
	m.stick(Vector3(0, 0.08, 0), Vector3(0, 0.27, 0), 0.016, HomeKit.PALE_WOOD, 6)
	m.tube([Vector3(-0.045, 0.28, 0), Vector3(0.045, 0.28, 0)], [0.018, 0.018], HomeKit.CORAL, 6, 1)
	m.xf = Transform3D()


## What is built in the sand, up to a number of scoops. There are three things to build, one after the other.
const BUILDS := 3
const SCOOPS := 4


static func _built(m: MeshKit, what: int, scoops: int) -> void:
	m.glow = -1.75
	m.xf = Transform3D(Basis(), Vector3(0, SAND_TOP - 0.01, -0.06))
	for i in scoops:
		[_castle, _sand_crab, _sand_whale][what].call(m, i)
	m.glow = 0.0
	m.xf = Transform3D()


## A tower turned out of a bucket, with teeth round the top.
static func _tower(m: MeshKit, at: Vector3, wide: float, tall: float, teeth := 6) -> void:
	HomeKit.turned(m, at, [[0.0, wide * 1.18], [0.03, wide * 1.06], [tall * 0.86, wide * 0.86], [tall * 0.88, wide * 0.98], [tall, wide * 0.98], [tall, 0.0]], func(_u: float, _v: float, p: Vector3) -> Color:
		return SAND.lerp(WET, 0.75 - 0.6 * smoothstep(0.0, tall, p.y - at.y)), 16)
	for i in teeth:
		var a := i * TAU / teeth
		m.ball(at + Vector3(cos(a) * wide * 0.80, tall + 0.018, sin(a) * wide * 0.80), Vector3(0.034, 0.042, 0.034), SAND, 7, 5)


static func _castle(m: MeshKit, i: int) -> void:
	match i:
		0:
			_tower(m, Vector3(0, 0, -0.05), 0.25, 0.42, 8)
		1:
			_tower(m, Vector3(-0.42, 0, 0.22), 0.15, 0.28)
			_tower(m, Vector3(0.42, 0, 0.22), 0.15, 0.28)
		2:
			for w: Array in [[Vector3(-0.42, 0, 0.22), Vector3(-0.13, 0, 0.30)], [Vector3(0.42, 0, 0.22), Vector3(0.13, 0, 0.30)], [Vector3(-0.42, 0, 0.20), Vector3(-0.22, 0, -0.10)], [Vector3(0.42, 0, 0.20), Vector3(0.22, 0, -0.10)]]:
				m.tube([w[0] + Vector3(0, 0.07, 0), w[1] + Vector3(0, 0.07, 0)], [0.080, 0.080], SAND.lerp(WET, 0.35), 8, 1)
			m.tube([Vector3(-0.13, 0.05, 0.31), Vector3(-0.10, 0.20, 0.31), Vector3(0, 0.25, 0.31), Vector3(0.10, 0.20, 0.31), Vector3(0.13, 0.05, 0.31)], [0.055, 0.052, 0.050, 0.052, 0.055], SAND, 8, 12)
		3:
			m.glow = 0.0
			m.stick(Vector3(0, 0.40, -0.05), Vector3(0.01, 0.74, -0.05), 0.012, HomeKit.PALE_WOOD, 6)
			for s: float in [1.0, -1.0]:
				m.quad(Vector3(0.01, 0.73, -0.05 + s * 0.004), Vector3(0.20, 0.665, -0.03 + s * 0.004), Vector3(0.12, 0.63, -0.05 + s * 0.004), Vector3(0.01, 0.59, -0.05 + s * 0.004), Color("4f93a5"), Vector3(0.08, 0.65, -s))
			for a: float in [-0.7, -0.25, 0.25, 0.7]:
				m.ball(Vector3(a * 0.95, 0.16 + 0.04 * absf(a), 0.36 - 0.03 * absf(a)), Vector3(0.036, 0.034, 0.02), [HomeKit.CREAM, Color("ef9a78")][int(absf(a) > 0.5)], 7, 5)
			_tower(m, Vector3(0, 0.0, -0.47), 0.13, 0.36)
			m.glow = -1.75


static func _sand_crab(m: MeshKit, i: int) -> void:
	var c := func(_u: float, _v: float, p: Vector3) -> Color: return SAND.lerp(WET, 0.7 - 0.7 * smoothstep(0.0, 0.25, p.y - SAND_TOP))
	match i:
		0:
			m.ball(Vector3(0, 0.05, 0), Vector3(0.36, 0.24, 0.28), c, 18, 9)
		1:
			for s: float in [-1.0, 1.0]:
				m.tube([Vector3(s * 0.28, 0.07, 0.16), Vector3(s * 0.47, 0.07, 0.28), Vector3(s * 0.44, 0.08, 0.42)], [0.065, 0.062, 0.06], c, 8, 6)
				m.ball(Vector3(s * 0.36, 0.09, 0.51), Vector3(0.14, 0.10, 0.11), c, 12, 7)
		2:
			for s: float in [-1.0, 1.0]:
				for k in 3:
					m.tube([Vector3(s * 0.28, 0.08, 0.02 - k * 0.12), Vector3(s * 0.48, 0.12, -0.02 - k * 0.17), Vector3(s * 0.64, 0.02, -0.05 - k * 0.20)], [0.05, 0.045, 0.030], c, 7, 6)
		3:
			m.glow = 0.0
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.10, 0.22, 0.18), Vector3(s * 0.11, 0.37, 0.21), 0.017, HomeKit.PALE_WOOD, 6)
				m.ball(Vector3(s * 0.11, 0.39, 0.21), 0.045, Color("33424c"), 9, 6)
			for k in 5:
				m.ball(Vector3(-0.18 + k * 0.09, 0.265 - 0.012 * absf(k - 2.0), -0.04 + 0.02 * absf(k - 2.0)), Vector3(0.036, 0.022, 0.036), [HomeKit.CREAM, Color("ef9a78")][k % 2], 7, 5)
			m.glow = -1.75


static func _sand_whale(m: MeshKit, i: int) -> void:
	var c := func(_u: float, _v: float, p: Vector3) -> Color: return SAND.lerp(WET, 0.7 - 0.7 * smoothstep(0.0, 0.25, p.y - SAND_TOP))
	match i:
		0:
			m.ball(Vector3(-0.18, 0.05, 0.05), Vector3(0.40, 0.30, 0.29), c, 18, 9)
		1:
			m.tube([Vector3(0.06, 0.09, 0.05), Vector3(0.33, 0.10, 0.0), Vector3(0.54, 0.16, -0.08), Vector3(0.60, 0.27, -0.12)], [0.21, 0.14, 0.085, 0.06], c, 12, 12)
		2:
			for s: float in [-1.0, 1.0]:
				m.xf = m.xf * Transform3D(Basis(), Vector3.ZERO)
				m.ball(Vector3(0.62, 0.31, -0.13 + s * 0.12), Vector3(0.075, 0.045, 0.125), c, 10, 6)
			m.ball(Vector3(-0.10, 0.05, 0.37), Vector3(0.16, 0.045, 0.10), c, 10, 5)
		3:
			m.glow = 0.0
			m.ball(Vector3(-0.42, 0.18, 0.225), 0.036, Color("33424c"), 8, 6)
			for k in 5:
				var a := -0.9 + k * 0.45
				m.blade(Vector3(-0.20, 0.32, 0.05), Vector3(sin(a) * 0.17, 0.26, 0.03 * cos(a * 3.0)), 0.026, Color("4f8a62"), Color("8fc06d"), 0.5, 0.03)
			m.glow = -1.75


static var _heaps := {}


static func built_mesh(what: int, scoops: int) -> ArrayMesh:
	var key := "%d %d" % [what, scoops]
	if not _heaps.has(key):
		var m := MeshKit.new(40 + what)
		_built(m, what, scoops)
		_heaps[key] = m.mesh()
	return _heaps[key]


static var _small := {}


static func small_mesh(what: String) -> ArrayMesh:
	if not _small.has(what):
		var m := MeshKit.new(9)
		if what == "bubble":
			_bubble(m)
		else:
			_line(m)
		_small[what] = m.mesh()
	return _small[what]


static func make_more() -> void:
	for what in BUILDS:
		for scoops in range(1, SCOOPS + 1):
			built_mesh(what, scoops)
	small_mesh("bubble")
	small_mesh("line")


# --- Telescope --------------------------------------------------------------------------------------------------------


static func _telescope(m: MeshKit) -> void:
	var head := Vector3(0, 0.98, 0)
	for i in 3:
		m.part(1 + i, "post")
		var a := PI + i * TAU / 3.0
		var foot := Vector3(sin(a) * 0.40, 0.0, cos(a) * 0.40)
		m.tube([foot, foot.lerp(head, 0.5) + Vector3(0, 0.015, 0), head - Vector3(0, 0.03, 0)], [0.028, 0.036, 0.034], HomeKit.WOOD, 8, 4)
		m.ball(foot + Vector3(0, 0.03, 0), Vector3(0.044, 0.036, 0.044), HomeKit.BRASS, 8, 5)
	m.part(4, "rope")
	_hoop(m, Vector3(0, 0.44, 0), Vector2(0.225, 0.225), 0.012, HomeKit.ROPE, true, 12)
	m.ball(head, Vector3(0.075, 0.065, 0.075), HomeKit.BRASS, 12, 7)
	m.part(5, "hang")
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.30), Vector3(0, 1.13, 0))  # +y runs along the tube, up and out.
	HomeKit.turned(m, Vector3.ZERO, [[-0.50, 0.0], [-0.50, 0.050], [-0.47, 0.058], [-0.44, 0.042], [-0.34, 0.044], [-0.33, 0.062], [-0.29, 0.062], [-0.28, 0.054], [-0.08, 0.056]], HomeKit.BRASS, 16)
	HomeKit.turned(m, Vector3.ZERO, [[-0.10, 0.056], [-0.09, 0.076], [0.22, 0.080], [0.23, 0.060]], Color("7d3f2f"), 16)
	HomeKit.turned(m, Vector3.ZERO, [[0.21, 0.060], [0.215, 0.092], [0.25, 0.095], [0.26, 0.086], [0.44, 0.092], [0.45, 0.112], [0.50, 0.114], [0.505, 0.094], [0.46, 0.088]], HomeKit.BRASS, 16)
	m.glow = 0.25
	m.ball(Vector3(0, 0.465, 0), Vector3(0.090, 0.022, 0.090), Color("8fd0dc"), 14, 5)
	m.glow = 0.0
	m.xf = Transform3D()


# --- Gramophone -------------------------------------------------------------------------------------------------------


static func _gramophone(m: MeshKit) -> void:
	var wood := Color("93603f")
	m.part(1, "set")
	_block(m, Vector3(0, 0.055, 0), Vector3(0.42, 0.055, 0.40), HomeKit.STONE, 0.4, 16)
	m.part(2, "lay")
	_block(m, Vector3(0, 0.36, 0), Vector3(0.37, 0.27, 0.355), wood, 0.10, 16)
	_block(m, Vector3(0, 0.635, 0), Vector3(0.41, 0.032, 0.395), HomeKit.DARK_WOOD, 0.4, 16)
	m.part(3, "hang")
	for x: float in [-0.16, 0.16]:
		_block(m, Vector3(x, 0.36, 0.352), Vector3(0.130, 0.185, 0.016), wood.lightened(0.14), 0.3, 10)
		m.ball(Vector3(x * 0.32, 0.36, 0.378), 0.020, HomeKit.BRASS, 6, 4)
	HomeKit.turned(m, Vector3(RECORD.x, 0.655, RECORD.z), [[0.0, 0.29], [0.026, 0.29], [0.028, 0.0]], HomeKit.BRASS, 20)
	m.tube([Vector3(0.39, 0.42, 0), Vector3(0.455, 0.42, 0), Vector3(0.455, 0.32, 0.03)], [0.016, 0.016, 0.016], HomeKit.IRON, 5, 4)
	m.ball(Vector3(0.462, 0.30, 0.035), Vector3(0.030, 0.040, 0.030), HomeKit.CREAM, 6, 4)
	m.part(4, "shape")  # The horn is a great shell, wound at the back and open at the front.
	var path := [Vector3(0.24, 0.66, -0.29), Vector3(0.21, 0.85, -0.31), Vector3(0.08, 1.02, -0.25), Vector3(-0.02, 1.12, -0.06), Vector3(-0.05, 1.18, 0.16), Vector3(-0.06, 1.20, 0.34)]
	var along := func(t: float) -> Vector3:
		var x := clampf(t, 0.0, 1.0) * 5.0
		var i := mini(int(x), 4)
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		return a.cubic_interpolate(b, path[i - 1] if i else a * 2.0 - b, path[i + 2] if i < 4 else b * 2.0 - a, x - i)
	var ring := func(u: float, t: float, less: float) -> Vector3:
		var at: Vector3 = along.call(t)
		var way: Vector3 = (along.call(minf(t + 0.03, 1.0)) - along.call(t - 0.03)).normalized()
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK).normalized() if t > 0.3 else way.cross(Vector3.BACK).normalized()
		var r := lerpf(0.035, 0.135, smoothstep(0.0, 0.75, t)) + 0.185 * pow(t, 5.0)
		r *= 1.0 + 0.055 * cos(u * TAU * 9.0) * smoothstep(0.35, 1.0, t)
		return at + (side * cos(u * TAU) + side.cross(way) * sin(u * TAU)) * maxf(0.004, r - less)
	m.surf(18, 11, func(u: float, v: float) -> Vector3: return ring.call(u, v, 0.0), func(u: float, v: float, _p: Vector3) -> Color:
		return Color("f4dfc0").lerp(Color("d98a63"), 0.65 * pow(0.5 - 0.5 * cos(u * TAU * 9.0), 1.5) * smoothstep(0.2, 0.8, v) + 0.25 * (0.5 + 0.5 * sin(v * 38.0)) * (1.0 - v)), true, true)
	var base := m.indices.size()
	m.surf(18, 7, func(u: float, v: float) -> Vector3: return ring.call(u, 1.0 - 0.72 * v, 0.014 * minf(1.0, v * 8.0)), func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("f6b7a0").lerp(Color("8a4238"), smoothstep(0.05, 0.75, v)), true, true)
	_face_middle(m, base)
	m.ball(Vector3(0.24, 0.68, -0.29), Vector3(0.060, 0.045, 0.060), HomeKit.BRASS, 8, 5)
	m.part(5, "hang")  # The arm, resting on the record.
	m.tube([Vector3(0.24, 0.72, -0.27), Vector3(0.28, 0.785, -0.12), Vector3(0.23, 0.775, 0.06), Vector3(0.165, 0.735, 0.13)], [0.020, 0.019, 0.017, 0.022], HomeKit.BRASS, 6, 7)


## Turns the last of what was drawn to face inwards, for the inside of something hollow.
static func _face_middle(m: MeshKit, from: int) -> void:
	var middle := Vector3.ZERO
	for i in range(from, m.indices.size()):
		middle += m.points[m.indices[i]]
	middle /= maxf(1.0, m.indices.size() - from)
	var out := 0.0
	for i in range(from, m.indices.size()):
		out += m.normals[m.indices[i]].dot((m.points[m.indices[i]] - middle).normalized())
	if out <= 0.0:
		return
	var done := {}
	for i in range(from, m.indices.size(), 3):
		var b := m.indices[i + 1]
		m.indices[i + 1] = m.indices[i + 2]
		m.indices[i + 2] = b
		for j in 3:
			var k := m.indices[i + j]
			if not done.has(k):
				done[k] = true
				m.normals[k] = -m.normals[k]


static func _gramophone__record(m: MeshKit) -> void:
	HomeKit.turned(m, RECORD - Vector3(0, 0.014, 0), [[0.0, 0.0], [0.0, 0.255], [0.014, 0.260], [0.022, 0.250], [0.024, 0.105]], Color("2f2b36"), 18)
	HomeKit.turned(m, RECORD - Vector3(0, 0.014, 0), [[0.022, 0.108], [0.028, 0.100], [0.028, 0.0]], HomeKit.CORAL, 12)
	m.ball(RECORD + Vector3(0, 0.022, 0), Vector3(0.014, 0.020, 0.014), HomeKit.BRASS, 6, 4)
	m.ball(RECORD + Vector3(0.062, 0.013, 0), Vector3(0.020, 0.006, 0.020), HomeKit.CREAM, 7, 4)  # So that it can be seen to turn.
	m.ball(RECORD + Vector3(-0.19, 0.008, 0), Vector3(0.045, 0.006, 0.012), Color("6d6678"), 7, 4)
	m.ball(RECORD + Vector3(0.13, 0.008, 0.14), Vector3(0.012, 0.006, 0.040), Color("6d6678"), 7, 4)


# --- The slide for small crabs ----------------------------------------------------------------------------------------


## A point on the slide, from the top (0) to where it lets go (1).
static func on_slide(t: float) -> Vector3:
	return Vector3(lerpf(TOP.x + 0.12, BOTTOM.x, t), BOTTOM.y + (TOP.y - BOTTOM.y - 0.02) * (0.5 + 0.5 * cos(PI * pow(t, 0.80))), 0)


static func _crab_slide(m: MeshKit) -> void:
	m.part(1, "post")
	for z: float in [-1.0, 1.0]:
		m.tube([Vector3(-0.80, 0, z * 0.21), Vector3(-0.74, 0.86, z * 0.20)], [0.036, 0.030], HomeKit.DARK_WOOD, 8, 1)
		m.tube([Vector3(-0.38, 0, z * 0.21), Vector3(-0.40, 0.70, z * 0.20)], [0.034, 0.030], HomeKit.DARK_WOOD, 8, 1)
		m.ball(Vector3(-0.74, 0.88, z * 0.20), 0.042, HomeKit.GOLD, 9, 6)
	m.part(2, "lay")
	HomeKit.boards(m, Vector3(-0.58, TOP.y - 0.035, 0), Vector2(0.42, 0.40), 3, 0.05, HomeKit.WOOD)
	m.part(3, "lay")  # The ladder.
	for z: float in [-1.0, 1.0]:
		m.stick(Vector3(-0.97, 0, z * 0.145), Vector3(-0.79, TOP.y + 0.03, z * 0.13), 0.026, HomeKit.PALE_WOOD, 7)
	for i in 5:
		var t := (i + 0.7) / 5.4
		m.tube([Vector3(lerpf(-0.97, -0.79, t), t * (TOP.y + 0.03), -0.15), Vector3(lerpf(-0.97, -0.79, t), t * (TOP.y + 0.03), 0.15)], [0.019, 0.019], HomeKit.WOOD, 6, 1)
	m.part(4, "shape")
	m.surf(14, 18, func(u: float, v: float) -> Vector3:  # A smooth trough, thick enough to be seen from below.
		var at := on_slide(v)
		var way := (on_slide(minf(v + 0.02, 1.0)) - on_slide(maxf(v - 0.02, 0.0))).normalized()
		var up := Vector3(-way.y, way.x, 0)
		var a := u * TAU
		var x := cos(a) * 0.185
		var lip := 0.075 * pow(absf(cos(a)), 6.0)
		if v < 0.001 or v > 0.999:
			return at + Vector3(0, 0, x) + up * (lip - 0.02 + sin(a) * 0.012)
		return at + Vector3(0, 0, x) + up * (lip - 0.02 + sin(a) * 0.024), func(_u: float, _v: float, _p: Vector3) -> Color: return Color("f0c56a"), true)
	m.part(5, "lay")
	for z: float in [-1.0, 1.0]:
		var rail := range(11).map(func(i: int) -> Vector3: return on_slide(i / 10.0) + Vector3(0, 0.062, z * 0.188))
		m.tube(rail, rail.map(func(_p: Vector3) -> float: return 0.030), HomeKit.CORAL, 8, 18)
	m.part(6, "set")
	m.ball(Vector3(0.36, 0.05, 0), Vector3(0.13, 0.08, 0.17), HomeKit.STONE, 12, 6, 0.06)
	m.stick(Vector3(0.33, 0.08, 0), on_slide(0.62) - Vector3(0, 0.03, 0), 0.040, HomeKit.DARK_WOOD, 8)
	m.part(7, "hang")
	m.stick(Vector3(-0.74, 0.88, -0.20), Vector3(-0.74, 1.12, -0.20), 0.012, HomeKit.PALE_WOOD, 6)
	for s: float in [1.0, -1.0]:
		m.quad(Vector3(-0.735, 1.11, -0.20 + s * 0.004), Vector3(-0.54, 1.045, -0.19 + s * 0.004), Vector3(-0.60, 1.02, -0.19 + s * 0.004), Vector3(-0.735, 0.97, -0.20 + s * 0.004), Color("4f93a5"), Vector3(-0.65, 1.04, -s))


# --- What else is on them ---------------------------------------------------------------------------------------------


static func dress(node: Node3D, thing: Dictionary, look: Look, _sim: Sim) -> void:
	match thing.id:
		"kite":
			var line := look.put_mesh(small_mesh("line"), node, PEG, false)
			var hold := Node3D.new()  # Not a mesh of the thing itself, so that it is never joined up with what stands still.
			node.remove_child(line)
			hold.name = "line"
			line.position = Vector3.ZERO
			hold.add_child(line)
			node.add_child(hold)
			fly(node, float(HomeSet.own(thing, "up", false)), 0.0)
		"sandpit":
			var scoops := int(HomeSet.own(thing, "scoops", 0))
			if scoops > 0:
				look.put_mesh(built_mesh(int(HomeSet.own(thing, "builds", 0)) % BUILDS, scoops), node)
		"marimba", "wind_harp":
			# These parts move for a moment only. As meshes of the thing itself they are joined up with it in between.
			for name: String in MOVES[thing.id]:
				var holder := node.get_node(name)
				var part := holder.get_child(0) as MeshInstance3D
				holder.remove_child(part)
				node.remove_child(holder)
				holder.free()
				part.name = name
				node.add_child(part)
