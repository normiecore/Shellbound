extends RefCounted
## Lamps, lights and small fires. See FurnitureModels for what these constants mean.

const HEIGHT := {"candle_jars": 0.42, "candle_jars_off": 0.42, "shell_lamp": 0.52, "shell_lamp_off": 0.52, "spark_jar": 0.62,
	"stone_lantern": 1.20, "stone_lantern_off": 1.20, "harbour_lamp": 2.20, "harbour_lamp_off": 2.20, "fire_bowl": 0.80, "fire_bowl_off": 0.55,
	"lighthouse": 3.50, "lighthouse_off": 3.50}
const LAMPS := {"candle_jars": [Vector3(0, 0.30, 0.02), 0.55], "shell_lamp": [Vector3(0, 0.42, 0.10), 0.70], "stone_lantern": [Vector3(0, 0.74, 0.30), 0.80],
	"harbour_lamp": [Vector3(0, 0.95, 0.75), 0.80], "fire_bowl": [Vector3(0, 0.70, 0), 1.05], "lighthouse": [Vector3(0, 2.85, 0), 1.30]}
const UNDER := {"candle_jars": [0.40, 0.36, 0.78], "shell_lamp": [0.36, 0.34, 0.80], "spark_jar": [0.36, 0.34, 0.80], "stone_lantern": [0.40, 0.40, 0.82],
	"harbour_lamp": [0.40, 0.40, 0.82], "fire_bowl": [0.50, 0.50, 0.82], "lighthouse": [1.05, 1.05, 0.88]}
const TOUCH := {"harbour_lamp": [Vector3(0, 0.6, 0), Vector3(-0.30, 1.6, 0), Vector3(0.30, 1.6, 0)],
	"lighthouse": [Vector3(0, 0.6, 0.6), Vector3(0, 1.5, 0.4), Vector3(0, 2.3, 0), Vector3(0, 2.95, 0)]}
const MATTER := {"candle_jars": "stone", "shell_lamp": "stone", "spark_jar": "stone", "stone_lantern": "stone", "harbour_lamp": "wood", "fire_bowl": "stone", "lighthouse": "stone"}
const PAINT := {"lighthouse": RED, "harbour_lamp": HomeKit.CORAL}
const MOVES := {"spark_jar": {"water": Vector3(0, 0.10, 0)}}
const STARTS_OFF := {"fire_bowl": true}
const RED := Color("d2452f")
const GLINTS := 5  ## How many drawings there are of the sparks, from dim to bright.
const LAMP_ROOM := Vector3(0, 2.76, 0)
const BEAM := 1.75  ## How far out the solid part of a lighthouse's beam reaches.


static func make_more() -> void:
	for i in GLINTS:
		ObjectModels.get_mesh("spark_jar__water%d" % (i + 1))
	ObjectModels.get_mesh("lighthouse__beam")


## The beam turns, and reaches over other tiles, so it isn't part of the drawing. play/home/light.gd turns it.
static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if thing.id != "lighthouse" or not sim.is_on(thing):
		return
	var beam := Node3D.new()
	beam.name = "beam"
	beam.position = LAMP_ROOM
	beam.visible = false
	node.add_child(beam)
	look.put_mesh(ObjectModels.get_mesh("lighthouse__beam"), beam, Vector3.ZERO, false)


## Three jam jars on a flat stone, each with a stub of candle in it.
static func _candle_jars(m: MeshKit) -> void:
	_jars(m, true)


static func _candle_jars_off(m: MeshKit) -> void:
	_jars(m, false)


static func _jars(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.025, 0), Vector3(0.40, 0.045, 0.34), HomeKit.STONE, 16, 5, 0.05)
	var jars := [[Vector3(-0.17, 0.06, 0.05), 0.095, 0.21, HomeKit.SEA], [Vector3(0.05, 0.06, -0.11), 0.105, 0.31, Color("e9dcc0")], [Vector3(0.18, 0.06, 0.10), 0.085, 0.16, HomeKit.GOLD]]
	for i in 3:
		var at: Vector3 = jars[i][0]
		var wide: float = jars[i][1]
		var tall: float = jars[i][2]
		m.part(2 + i, "hang")
		m.glow = 0.30 if lit else 0.0  # The light comes through the glass.
		HomeKit.turned(m, at, [[0.0, wide * 0.6], [0.01, wide * 0.95], [tall * 0.70, wide], [tall * 0.86, wide * 0.80], [tall, wide * 0.84], [tall - 0.01, wide * 0.70], [tall * 0.45, wide * 0.72], [tall * 0.42, 0.0]],
				(jars[i][3] as Color).lightened(0.10 if lit else 0.0), 12)
		m.glow = 0.0
		HomeKit.binding(m, at + Vector3(0, tall * 0.80, 0), wide * 0.95, 0.035, 2)
		m.tube([at + Vector3(0, tall * 0.42, 0), at + Vector3(0, tall * 0.78, 0)], [wide * 0.42, wide * 0.40], HomeKit.CANVAS, 7, 1)
		if lit:
			HomeKit.flame(m, at + Vector3(0, tall * 0.80, 0), 0.11)
		else:
			m.stick(at + Vector3(0, tall * 0.78, 0), at + Vector3(0.004, tall * 0.78 + 0.03, 0), 0.006, HomeKit.IRON, 4)


## A big whelk standing on its lip, with a light inside that comes out pink.
static func _shell_lamp(m: MeshKit) -> void:
	_whelk(m, true)


static func _shell_lamp_off(m: MeshKit) -> void:
	_whelk(m, false)


static func _whelk(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.03, 0), Vector3(0.30, 0.05, 0.27), HomeKit.DARK_STONE, 16, 5, 0.06)
	var cream := Color("f0dcc0")
	var rust := Color("c9805e")
	m.part(2, "shape")
	m.glow = 0.22 if lit else 0.0
	m.surf(26, 22, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := 0.06 + 0.46 * v
		var whorl := 0.5 + 0.5 * cos((v * 3.4 + u) * TAU)  # The turns of the shell climb round it.
		var r := lerpf(0.20, 0.235, sin(minf(v * 2.2, 1.0) * PI)) * pow(1.0 - v, 0.62) * (0.86 + 0.14 * whorl) + 0.006
		return Vector3(cos(a) * r, y, sin(a) * r * 0.94), func(u: float, v: float, _p: Vector3) -> Color:
			var whorl := 0.5 + 0.5 * cos((v * 3.4 + u) * TAU)
			return cream.lerp(rust, 0.75 * pow(1.0 - whorl, 2.0) + 0.25 * v), true)
	m.part(3, "light")  # The mouth of the shell, where the light is.
	m.glow = 1.0 if lit else 0.0
	m.surf(14, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := 1.0 - v
		return Vector3(cos(a) * 0.085 * k + 0.02, 0.235 + sin(a) * 0.125 * k, 0.225 - 0.05 * v + 0.012 * cos(a * 2.0) * k), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("f7b9a0").lerp(Color("ffe3b8"), v) if lit else Color("d99a86").lerp(Color("8a5a58"), v), true, true)
	m.glow = 0.0
	m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.092 + 0.02, 0.235 + sin(i * TAU / 12.0) * 0.132, 0.222)), range(13).map(func(_i: int) -> float: return 0.017), Color("f8e8d2"), 6, 12)
	m.part(4, "hang")
	for i in 4:
		var a := 0.6 + i * 1.5
		m.ball(Vector3(cos(a) * 0.23, 0.065, sin(a) * 0.20), Vector3(0.035, 0.022, 0.030), m.vary([Color("f3e6c4"), Color("ef9a78"), Color("9fc7b4")][i % 3], 0.04), 8, 5)


## A fat jar of the sea on a stone, corked, with a rope to carry it by.
static func _spark_jar(m: MeshKit) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.03, 0), Vector3(0.33, 0.055, 0.31), HomeKit.STONE, 16, 5, 0.05)
	m.part(3, "set")
	HomeKit.turned(m, Vector3(0, 0.505, 0), [[0.0, 0.10], [0.03, 0.125], [0.085, 0.130], [0.105, 0.10], [0.11, 0.0]], Color("b98a5a"), 14)
	m.part(4, "rope")
	HomeKit.binding(m, Vector3(0, 0.485, 0), 0.128, 0.065, 2)
	m.tube([Vector3(-0.13, 0.485, 0), Vector3(-0.235, 0.41, 0.05), Vector3(-0.255, 0.28, 0.10), Vector3(-0.22, 0.20, 0.17)], [0.016, 0.016, 0.016, 0.022], HomeKit.ROPE, 5, 8)
	m.ball(Vector3(-0.215, 0.18, 0.18), Vector3(0.035, 0.03, 0.035), HomeKit.ROPE, 7, 5)


static func _spark_jar__water(m: MeshKit) -> void:
	_sea(m, 0.0)


static func _spark_jar__water1(m: MeshKit) -> void:
	_sea(m, 0.2)


static func _spark_jar__water2(m: MeshKit) -> void:
	_sea(m, 0.4)


static func _spark_jar__water3(m: MeshKit) -> void:
	_sea(m, 0.6)


static func _spark_jar__water4(m: MeshKit) -> void:
	_sea(m, 0.8)


static func _spark_jar__water5(m: MeshKit) -> void:
	_sea(m, 1.0)


## The sea in its jar. Glow below nothing is blue: see the paint.
static func _sea(m: MeshKit, awake: float) -> void:
	var deep := Color("2f7f96")
	var pale := Color("7cc7c6")
	m.part(2, "shape")
	m.glow = -0.72 * awake
	HomeKit.turned(m, Vector3(0, 0.075, 0), [[0.0, 0.0], [0.0, 0.15], [0.025, 0.205], [0.12, 0.245], [0.22, 0.245], [0.31, 0.205], [0.365, 0.135], [0.43, 0.118]], func(_u: float, v: float, _p: Vector3) -> Color:
		return deep.lerp(pale, smoothstep(0.25, 1.0, v)), 18)
	m.glow = -1.0 * awake
	for i in 17:
		var t := (i + 0.5) / 17.0
		var a := i * 2.399
		var y := 0.125 + 0.24 * t
		var r := 0.246 - 0.9 * pow(absf(t - 0.42), 3.0)
		var big := 0.014 + 0.011 * absf(sin(i * 2.3))
		m.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * big, Color("dff6ee"), 6, 4)
	m.glow = 0.0


## Four stones and the light between the second and the third.
static func _stone_lantern(m: MeshKit) -> void:
	_stones(m, true)


static func _stone_lantern_off(m: MeshKit) -> void:
	_stones(m, false)


## A rounded square block turned on its middle: `shape` is a list of [height, half its width].
static func _block(m: MeshKit, at: Vector3, shape: Array, color: Variant, square := 5.0, sides := 20) -> void:
	m.surf(sides, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), square) + pow(absf(sin(a)), square), -1.0 / square)
		var row: Array = shape[roundi(v * (shape.size() - 1))]
		return at + Vector3(cos(a) * k * row[1], row[0] + (row[2] * pow(absf(sin(2.0 * a)), 4.0) if row.size() > 2 else 0.0), sin(a) * k * row[1]), color, true)


static func _stones(m: MeshKit, lit: bool) -> void:
	var grey := Color("aaa79e")
	m.part(1, "set")
	_block(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.30], [0.05, 0.325], [0.11, 0.30], [0.14, 0.17], [0.14, 0.0]], m.vary(grey, 0.02))
	m.part(2, "set")
	HomeKit.turned(m, Vector3(0, 0.13, 0), [[0.0, 0.135], [0.12, 0.11], [0.26, 0.105], [0.36, 0.13], [0.37, 0.0]], m.vary(grey.darkened(0.05), 0.02), 14)
	m.part(3, "set")
	_block(m, Vector3(0, 0.47, 0), [[0.0, 0.0], [0.0, 0.14], [0.06, 0.255], [0.115, 0.265], [0.135, 0.22], [0.135, 0.0]], m.vary(grey, 0.02))
	m.part(4, "light")
	_block(m, Vector3(0, 0.60, 0), [[0.0, 0.0], [0.0, 0.185], [0.02, 0.20], [0.25, 0.20], [0.27, 0.18], [0.27, 0.0]], grey.darkened(0.10), 8.0)
	m.glow = 1.0 if lit else 0.0
	for i in 4:  # A round window in each side.
		var turn := Basis(Vector3.UP, i * PI * 0.5)
		var flat := Transform3D(turn, turn * Vector3(0, 0.735, 0.196))
		var was := m.xf
		m.xf = was * flat
		m.ball(Vector3.ZERO, Vector3(0.115, 0.098, 0.022), Color("ffe3a8") if lit else Color("5f5a58"), 12, 5)
		m.xf = was
	m.glow = 0.0
	m.part(5, "set")
	_block(m, Vector3(0, 0.85, 0), [[0.02, 0.0], [0.02, 0.22], [0.0, 0.36, 0.055], [0.045, 0.385, 0.075], [0.10, 0.30, 0.03], [0.17, 0.17, 0.0], [0.215, 0.07, 0.0], [0.22, 0.0]], grey.lerp(HomeKit.LEAF, 0.10), 4.0, 24)
	m.ball(Vector3(0, 1.115, 0), Vector3(0.075, 0.085, 0.075), m.vary(grey, 0.02), 9, 6)
	m.part(6, "hang")
	for i in 7:  # Moss on the side the weather comes from.
		m.ball(Vector3(-0.27 + 0.045 * i, 0.935 + 0.022 * i, -0.12 + 0.05 * sin(i * 2.1)), Vector3(0.062, 0.022, 0.055), m.vary(HomeKit.LEAF, 0.05), 7, 4, 0.1)
	for i in 4:
		m.ball(Vector3(0.24 - 0.07 * i, 0.125, 0.23 + 0.012 * sin(i * 2.0)), Vector3(0.058, 0.025, 0.045), m.vary(HomeKit.LEAF, 0.05), 7, 4, 0.1)


## A post off the end of a harbour wall, with a red glass on one arm and a green one on the other.
static func _harbour_lamp(m: MeshKit) -> void:
	_harbour(m, true)


static func _harbour_lamp_off(m: MeshKit) -> void:
	_harbour(m, false)


static func _harbour(m: MeshKit, lit: bool) -> void:
	var white := Color("f1e8d6")
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.31], [0.06, 0.33], [0.13, 0.29], [0.16, 0.20], [0.26, 0.17], [0.28, 0.0]], HomeKit.STONE, 16)
	m.part(2, "post")
	HomeKit.turned(m, Vector3(0, 0.24, 0), [[0.0, 0.085], [0.70, 0.078], [1.72, 0.066], [1.74, 0.0]], white, 12)
	for y: float in [0.62, 1.30]:
		m.tube([Vector3(0, y, 0), Vector3(0, y + 0.16, 0)], [0.090, 0.088], HomeKit.CORAL, 12, 1)
	m.part(3, "lay")
	m.tube([Vector3(-0.31, 1.845, 0), Vector3(-0.16, 1.90, 0), Vector3(0, 1.915, 0), Vector3(0.16, 1.90, 0), Vector3(0.31, 1.845, 0)], [0.030, 0.036, 0.042, 0.036, 0.030], HomeKit.DARK_WOOD, 8, 10)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.05, 1.60, 0), Vector3(s * 0.15, 1.72, 0), Vector3(s * 0.18, 1.88, 0)], [0.022, 0.022, 0.022], HomeKit.DARK_WOOD, 6, 5)
	HomeKit.turned(m, Vector3(0, 1.93, 0), [[0.0, 0.085], [0.05, 0.095], [0.09, 0.06], [0.10, 0.0]], HomeKit.BRASS, 12)
	m.ball(Vector3(0, 2.11, 0), Vector3(0.062, 0.075, 0.062), HomeKit.BRASS, 9, 7)
	for s: float in [-1.0, 1.0]:
		m.part(4 if s < 0.0 else 5, "light")
		var x := s * 0.315
		m.stick(Vector3(x, 1.85, 0), Vector3(x, 1.77, 0), 0.014, HomeKit.IRON, 5)
		HomeKit.turned(m, Vector3(x, 1.69, 0), [[0.0, 0.0], [0.0, 0.135], [0.025, 0.14], [0.07, 0.07], [0.105, 0.03], [0.11, 0.0]], HomeKit.BRASS, 12)
		m.glow = (-2.9 if s < 0.0 else -0.13) if lit else 0.0
		var glass := Color("ff2a16") if s < 0.0 else Color("0fae4a")
		HomeKit.turned(m, Vector3(x, 1.45, 0), [[0.0, 0.075], [0.03, 0.115], [0.12, 0.130], [0.21, 0.115], [0.245, 0.09]], glass if lit else glass.darkened(0.25), 14)
		m.glow = 0.0
		HomeKit.turned(m, Vector3(x, 1.41, 0), [[0.0, 0.0], [0.0, 0.06], [0.02, 0.095], [0.05, 0.095], [0.055, 0.0]], HomeKit.BRASS, 12)
	m.part(6, "hang")  # A lifebuoy, in case of anything.
	for i in 4:
		for k in 2:
			var from := i * TAU / 4.0 + k * TAU / 8.0
			m.tube(range(4).map(func(j: int) -> Vector3: return Vector3(cos(from + j * TAU / 24.0) * 0.155, 1.03 + sin(from + j * TAU / 24.0) * 0.155, 0.115)), [0.047, 0.047, 0.047, 0.047], HomeKit.CORAL if k else HomeKit.CANVAS, 6, 2)


## A wide stone bowl on three feet, for a fire that is only for sitting at.
static func _fire_bowl(m: MeshKit) -> void:
	_bowl(m, true)


static func _fire_bowl_off(m: MeshKit) -> void:
	_bowl(m, false)


static func _bowl(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.ball(Vector3(cos(a) * 0.22, 0.07, sin(a) * 0.22), Vector3(0.085, 0.10, 0.085), HomeKit.DARK_STONE, 9, 6)
	m.part(2, "set")
	var grey := Color("9c9a97")
	HomeKit.turned(m, Vector3(0, 0.12, 0), [[0.0, 0.0], [0.0, 0.16], [0.05, 0.28], [0.15, 0.40], [0.25, 0.455], [0.29, 0.455], [0.30, 0.42], [0.23, 0.37], [0.18, 0.30], [0.17, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("4a4344") if v > 0.72 else grey, 22)
	for i in 14:  # A line of dimples somebody pressed round it.
		var a := i * TAU / 14.0
		m.ball(Vector3(cos(a) * 0.435, 0.335, sin(a) * 0.435), Vector3(0.028, 0.028, 0.028), Color("d9d2c2"), 5, 3)
	m.part(3, "lay")
	for i in 5:  # Split logs leaning on one another.
		var a := i * TAU / 5.0 + 0.3
		var c := Vector3(cos(a), 0, sin(a))
		m.tube([c * 0.29 + Vector3(0, 0.33, 0), c * 0.03 + Vector3(0, 0.53, 0)], [0.052, 0.044], m.vary(HomeKit.DARK_WOOD.darkened(0.15 if lit else 0.0), 0.03), 7, 1)
		m.ball(c * 0.30 + Vector3(0, 0.325, 0), Vector3(0.040, 0.040, 0.040), Color("d9b98a"), 6, 4)
	m.part(4, "light")
	if not lit:
		return
	m.glow = 0.85
	m.ball(Vector3(0, 0.325, 0), Vector3(0.24, 0.055, 0.24), Color("f07a2e"), 14, 5, 0.1)
	m.glow = 0.0
	_tongue(m, Vector3(0, 0.36, 0.0), 0.44, 0.04)
	_tongue(m, Vector3(-0.15, 0.34, 0.06), 0.29, -0.06)
	_tongue(m, Vector3(0.14, 0.34, 0.08), 0.25, 0.06)
	_tongue(m, Vector3(0.05, 0.34, -0.15), 0.31, 0.05)


## A lighthouse of a size for a garden, red and white, on a heap of rocks.
static func _lighthouse(m: MeshKit) -> void:
	_tower(m, true)


static func _lighthouse_off(m: MeshKit) -> void:
	_tower(m, false)


static func _tower(m: MeshKit, lit: bool) -> void:
	var white := Color("f6efe0")
	var wide := func(y: float) -> float: return lerpf(0.60, 0.375, pow(clampf((y - 0.14) / 2.26, 0.0, 1.0), 0.85))
	m.part(1, "set")
	m.surf(26, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r: float = [0.90, 0.92, 0.84, 0.72, 0.60, 0.0][roundi(v * 5)] + 0.035 * sin(a * 5.0 + 1.0)  * (1.0 - v)
		return Vector3(cos(a) * r, [0.0, 0.07, 0.14, 0.17, 0.18, 0.18][roundi(v * 5)], sin(a) * r), HomeKit.STONE, true)
	for i in 11:
		var a := 0.95 + i * (TAU - 1.0) / 10.6 + PI * 0.5 - 0.45
		var big := 0.13 + 0.05 * absf(sin(i * 1.7))
		m.ball(Vector3(cos(a) * 0.79, 0.09, sin(a) * 0.79), Vector3(big, big * 0.85, big), m.vary(HomeKit.STONE.lerp(HomeKit.DARK_STONE, 0.5 * float(i % 2)), 0.04), 8, 6, 0.07)
	# White, red, white, red, white. Every band is laid on the one below it.
	var bands := [[0.14, 0.62, white], [0.62, 1.07, RED], [1.07, 1.52, white], [1.52, 1.97, RED], [1.97, 2.40, white]]
	for i in 5:
		m.part(2 + i, "set")
		var low: float = bands[i][0]
		var high: float = bands[i][1]
		HomeKit.turned(m, Vector3.ZERO, [[low, wide.call(low)], [lerpf(low, high, 0.5), wide.call(lerpf(low, high, 0.5))], [high, wide.call(high)]], bands[i][2], 26)
	m.part(3, "hang")  # The door, its step and two windows on the way up.
	m.box(Vector3(0, 0.16, 0.70), Vector3(0.42, 0.10, 0.24), HomeKit.STONE.lightened(0.1))
	_porthole(m, 0.0, 0.20, wide, 0.155, 0.44, Color("e8d9bd"), 0.018, 0.0)
	_porthole(m, 0.0, 0.20, wide, 0.120, 0.395, Color("2f6f86"), 0.040, 0.0)
	m.ball(Vector3(0.065, 0.38, 0.615), 0.020, HomeKit.BRASS, 7, 5)
	for each: Array in [[0.38, 1.17], [-0.42, 2.03]]:
		_porthole(m, each[0], each[1], wide, 0.098, 0.25, Color("d8c7a6"), 0.016, 0.0)
		_porthole(m, each[0], each[1] + 0.032, wide, 0.066, 0.185, Color("ffe0a0") if lit else Color("5b7f8c"), 0.034, 0.95 if lit else 0.0)
	m.part(7, "lay")  # The gallery, with its rail.
	HomeKit.turned(m, Vector3(0, 2.36, 0), [[0.0, 0.36], [0.06, 0.47], [0.085, 0.565], [0.125, 0.565], [0.135, 0.52], [0.135, 0.0]], Color("4c5560"), 24)
	for i in 10:
		var a := (i + 0.5) * TAU / 10.0
		m.stick(Vector3(cos(a) * 0.525, 2.48, sin(a) * 0.525), Vector3(cos(a) * 0.525, 2.66, sin(a) * 0.525), 0.014, white, 5)
	m.tube(range(21).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 20.0) * 0.525, 2.665, sin(i * TAU / 20.0) * 0.525)), range(21).map(func(_i: int) -> float: return 0.019), white, 5, 20)
	m.part(8, "light")
	m.glow = 1.0 if lit else 0.0
	HomeKit.turned(m, Vector3(0, 2.49, 0), [[0.0, 0.27], [0.10, 0.285], [0.42, 0.285], [0.50, 0.27]], Color("ffe9b0") if lit else Color("9fc3c8"), 18)
	m.glow = 0.0
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		m.stick(Vector3(cos(a) * 0.288, 2.49, sin(a) * 0.288), Vector3(cos(a) * 0.288, 3.00, sin(a) * 0.288), 0.015, Color("4c5560"), 4)
	m.part(9, "set")
	HomeKit.turned(m, Vector3(0, 2.97, 0), [[0.0, 0.0], [0.0, 0.34], [0.03, 0.365], [0.07, 0.35], [0.19, 0.25], [0.29, 0.11], [0.33, 0.04], [0.33, 0.0]], RED, 22)
	m.ball(Vector3(0, 3.33, 0), Vector3(0.065, 0.065, 0.065), HomeKit.BRASS, 9, 7)
	m.stick(Vector3(0, 3.36, 0), Vector3(0, 3.50, 0), 0.014, HomeKit.BRASS, 5)


## A plate with a round top, bent to the wall of the tower: a door or a window. `turn` is which way round it is.
static func _porthole(m: MeshKit, turn: float, foot: float, wide: Callable, half: float, tall: float, color: Color, out: float, glow: float) -> void:
	m.glow = glow
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var side := (u - 0.5) * 2.0
		var y := foot + v * tall
		var arch := maxf(0.0, (v * tall - (tall - half)) / half)
		var x := side * half * sqrt(maxf(0.0, 1.0 - arch * arch))
		var rim := float(absf(side) > 0.99 or v < 0.01 or v > 0.99)
		var r: float = wide.call(y) + lerpf(out, -0.02, rim)
		var a := turn + x / r
		return Vector3(sin(a) * r, y, cos(a) * r), color, false, true)
	m.glow = 0.0


## An arm of light, widest and faintest at its end, about the middle of the lamp room.
static func _lighthouse__beam(m: MeshKit) -> void:
	const START := 0.27
	var size := func(z: float) -> float: return lerpf(0.09, 0.46, (z - START) / (BEAM - START))
	for i in 6:  # A stretch at a time, because the glow is the same all over whatever is drawn in one go.
		var from := lerpf(START, BEAM, i / 6.0)
		var to := lerpf(START, BEAM, (i + 1) / 6.0)
		m.glow = lerpf(1.0, 0.55, i / 5.0)
		m.surf(12, 1, func(u: float, v: float) -> Vector3:
			var z := lerpf(from, to, v)
			return Vector3(cos(u * TAU) * size.call(z) * 1.1, sin(u * TAU) * size.call(z) * 0.62 - 0.05 * (z - START), z), Color("ffe9b0"), true)
	m.ball(Vector3(0, -0.05 * (BEAM - START), BEAM), Vector3(0.506, 0.285, 0.05), Color("ffe9b0"), 12, 5)
	m.glow = 0.0


## A tongue of fire, fat below and drawn out to a point that leans a little.
static func _tongue(m: MeshKit, at: Vector3, tall: float, lean: float) -> void:
	for inner in 2:
		m.glow = 1.0
		var k := 1.0 - 0.42 * inner
		var rows := [[0.0, 0.0], [0.02, 0.15], [0.20, 0.245], [0.42, 0.20], [0.72, 0.085], [1.0, 0.0]]
		m.surf(8, 5, func(u: float, v: float) -> Vector3:
			var row: Array = rows[roundi(v * 5)]
			var up: float = row[0]
			return at + Vector3(cos(u * TAU) * row[1] * tall * k + lean * up * up * k, up * tall * k, sin(u * TAU) * row[1] * tall * k + 0.05 * inner * tall), Color("fff0b8") if inner else Color("ff9a2e"), true)
	m.glow = 0.0
