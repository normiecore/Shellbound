extends RefCounted
## Lamps, lights and small fires. See FurnitureModels for what these constants mean.

const HEIGHT := {"candle_jars": 0.42, "candle_jars_off": 0.42, "shell_lamp": 0.52, "shell_lamp_off": 0.52}
const LAMPS := {"candle_jars": [Vector3(0, 0.30, 0.02), 0.55], "shell_lamp": [Vector3(0, 0.42, 0.10), 0.70]}
const UNDER := {"candle_jars": [0.40, 0.36, 0.78], "shell_lamp": [0.36, 0.34, 0.80]}
const MATTER := {"candle_jars": "stone", "shell_lamp": "stone"}


## Three jam jars on a flat stone, each with a stub of candle in it.
static func _candle_jars(m: MeshKit) -> void:
	_jars(m, true)


static func _candle_jars_off(m: MeshKit) -> void:
	_jars(m, false)


static func _jars(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	m.ball(Vector3(0, 0.025, 0), Vector3(0.40, 0.045, 0.34), HomeKit.STONE, 18, 5, 0.05)
	var jars := [[Vector3(-0.17, 0.06, 0.05), 0.095, 0.21, HomeKit.SEA], [Vector3(0.05, 0.06, -0.11), 0.105, 0.31, Color("e9dcc0")], [Vector3(0.18, 0.06, 0.10), 0.085, 0.16, HomeKit.GOLD]]
	for i in 3:
		var at: Vector3 = jars[i][0]
		var wide: float = jars[i][1]
		var tall: float = jars[i][2]
		m.part(2 + i, "hang")
		m.glow = 0.30 if lit else 0.0  # The light comes through the glass.
		HomeKit.turned(m, at, [[0.0, wide * 0.6], [0.01, wide * 0.95], [tall * 0.70, wide], [tall * 0.86, wide * 0.80], [tall, wide * 0.84], [tall - 0.01, wide * 0.70], [tall * 0.45, wide * 0.72], [tall * 0.42, 0.0]],
				(jars[i][3] as Color).lightened(0.10 if lit else 0.0), 14)
		m.glow = 0.0
		HomeKit.binding(m, at + Vector3(0, tall * 0.80, 0), wide * 0.88, 0.035, 2)
		m.tube([at + Vector3(0, tall * 0.42, 0), at + Vector3(0, tall * 0.78, 0)], [wide * 0.42, wide * 0.40], HomeKit.CANVAS, 9, 1)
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
