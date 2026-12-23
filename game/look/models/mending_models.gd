class_name MendingModels
extends RefCounted
## The mending tray: a low table with a round place turned in it for a plate, a rack behind for four mended ones, a pot of
## gold, a saucer of blue and white bits that fit nothing, and a candle for the evening. Also the cloth over the next plate.

const HIGH := 0.20  ## Top of the board.
const PLACE := Vector3(0, HIGH, 0.085)  ## Middle of the plate that is being mended.
const WOOD := Color("b58a5e")
const PALE := Color("c9a273")
const DARK := Color("7f5d45")
const GOLD := Color("e9a92e")
const CREAM := Color("f6ecd6")
const BLUE := Color("2f5aa8")
const LAMP := Vector3(0.395, 0.375, -0.275)
const LEAN := 0.20  ## How far a plate in the rack leans back.

const SPREAD := Rect2(-0.45, -0.372, 0.90, 0.832)  ## What the picture of the wood covers.

static var _cloth: ArrayMesh
static var _board: ArrayMesh


## How a plate stands in the rack: two below and two above, each a little over its neighbour.
static func slot(i: int) -> Transform3D:
	var x: float = [-0.205, 0.205, -0.205, 0.205][i % 4]
	var y: float = [0.262, 0.262, 0.655, 0.655][i % 4]
	var stand := Basis(Vector3.RIGHT, PI * 0.5 - LEAN)
	return Transform3D(stand, Vector3(x, y + PlateModels.R * cos(LEAN), -0.415 - PlateModels.R * sin(LEAN) * 0.5 + 0.010 * (i % 2)))


static func tray(m: MeshKit) -> void:
	# Legs, then the top in three boards.
	for x: float in [-0.40, 0.40]:
		for z: float in [-0.40, 0.41]:
			m.part(1 if x < 0.0 else 2, "post")
			m.stick(Vector3(x, 0, z), Vector3(x * 0.98, HIGH - 0.03, z * 0.98), 0.038, DARK, 8)
	m.part(3, "lay")
	m.glow = -3.0  # Plain wood, without the specks that show large from so near.
	for i in 3:
		m.box(Vector3((i - 1) * 0.308, HIGH - 0.028, 0.0), Vector3(0.302, 0.044, 0.955), m.vary(WOOD, 0.025), Vector3.ZERO, 0.003)
	# A rim all round, round enough to rest a wrist on.
	m.part(4, "lay")
	var rim := []
	for i in 41:
		var a := i * TAU / 40.0
		var k := pow(pow(absf(cos(a)), 9.0) + pow(absf(sin(a)), 9.0), -1.0 / 9.0)
		rim.append(Vector3(cos(a) * k * 0.463, HIGH + 0.004, sin(a) * k * 0.472))
	m.tube(rim, rim.map(func(_p: Vector3) -> float: return 0.026), PALE, 7, 52)
	m.glow = 0.0
	# Where the plate goes: a ring turned in the wood, darker inside.
	m.part(5, "shape")
	var r := PlateModels.R + 0.009
	m.surf(48, 7, func(u: float, v: float) -> Vector3:
		var out: float = [0.0, 0.5, 0.93, 0.97, 1.02, 1.07, 1.10, 1.13][roundi(v * 7.0)] * r
		var up: float = [-0.004, -0.004, -0.004, 0.004, 0.0075, 0.0060, 0.002, -0.006][roundi(v * 7.0)]
		return PLACE + Vector3(cos(u * TAU) * out, up, sin(u * TAU) * out),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("8c6547") if v < 0.36 else (Color("6d4d39") if v < 0.5 else Color("d3ae7f")), true)
	_rack(m)
	_pot(m)
	_saucer(m)
	_candle(m)


static func _rack(m: MeshKit) -> void:
	for x: float in [-0.435, 0.0, 0.435]:
		m.part(6 if x <= 0.0 else 7, "post")
		m.stick(Vector3(x, HIGH - 0.02, -0.462), Vector3(x, 0.98 if x else 0.94, -0.462), 0.022, DARK, 8)
		if x:
			m.ball(Vector3(x, 0.995, -0.462), 0.032, PALE, 10, 7)
	for y: float in [0.262, 0.655]:
		m.part(8 if y < 0.5 else 9, "lay")
		m.glow = -3.0
		m.box(Vector3(0, y - 0.022, -0.420), Vector3(0.93, 0.028, 0.105), PALE, Vector3.ZERO, 0.002)
		m.glow = 0.0
		m.tube([Vector3(-0.455, y + 0.008, -0.366), Vector3(0, y + 0.008, -0.366), Vector3(0.455, y + 0.008, -0.366)], [0.013, 0.013, 0.013], DARK, 7, 4)
		m.tube([Vector3(-0.44, y + 0.225, -0.466), Vector3(0, y + 0.225, -0.466), Vector3(0.44, y + 0.225, -0.466)], [0.013, 0.013, 0.013], DARK, 7, 4)


## A squat pot with the brush across it.
static func _pot(m: MeshKit) -> void:
	var at := Vector3(-0.262, HIGH, -0.262)
	m.part(10, "shape")
	_turned(m, at, [[0.0, 0.0], [0.036, 0.0], [0.052, 0.018], [0.055, 0.036], [0.046, 0.052], [0.043, 0.058], [0.049, 0.064], [0.045, 0.068], [0.038, 0.062], [0.036, 0.050]],
		func(v: float) -> Color: return BLUE if v > 0.24 and v < 0.42 else CREAM)
	m.part(11, "hang")
	m.surf(20, 3, func(u: float, v: float) -> Vector3: return at + Vector3(cos(u * TAU) * v * 0.039, 0.053 + 0.004 * (1.0 - v * v), sin(u * TAU) * v * 0.039), GOLD, true)
	m.tube([at + Vector3(0.052, 0.075, -0.004), at + Vector3(0.105, 0.040, 0.022), at + Vector3(0.150, 0.0075, 0.040)], [0.0055, 0.0065, 0.0045], DARK, 7, 6)
	m.tube([at + Vector3(0.056, 0.074, -0.004), at + Vector3(0.030, 0.082, -0.016), at + Vector3(0.004, 0.066, -0.026)], [0.0075, 0.0095, 0.003], GOLD, 7, 5)


## Bits that belong to nothing here.
static func _saucer(m: MeshKit) -> void:
	var at := Vector3(0.258, HIGH, -0.268)
	m.part(12, "shape")
	_turned(m, at, [[0.0, 0.002], [0.030, 0.002], [0.058, 0.013], [0.064, 0.018], [0.060, 0.022], [0.052, 0.017], [0.028, 0.009], [0.0, 0.009]],
		func(v: float) -> Color: return BLUE if v > 0.38 and v < 0.62 else CREAM)
	m.part(13, "hang")
	for b: Array in [[Vector3(-0.016, 0.018, 0.008), Vector3(0.036, 0.010, 0.024), 0.4, CREAM], [Vector3(0.018, 0.019, -0.012), Vector3(0.030, 0.010, 0.030), 1.3, Color("8fb0d6")], [Vector3(0.012, 0.024, 0.020), Vector3(0.028, 0.009, 0.020), 2.3, BLUE],
			[Vector3(-0.014, 0.024, -0.020), Vector3(0.024, 0.009, 0.026), 0.9, CREAM]]:
		m.box(at + b[0], b[1], b[3], Vector3(0.18, b[2], 0.12), 0.004)


static func _candle(m: MeshKit) -> void:
	var at := Vector3(LAMP.x, HIGH, LAMP.z)
	m.part(14, "shape")
	_turned(m, at, [[0.0, 0.0], [0.038, 0.0], [0.046, 0.010], [0.042, 0.016], [0.024, 0.014], [0.020, 0.030], [0.0, 0.030]], func(v: float) -> Color: return BLUE if v > 0.35 and v < 0.5 else CREAM)
	m.part(15, "light")
	m.stick(at + Vector3(0, 0.02, 0), at + Vector3(0, 0.110, 0), 0.016, Color("fff3d8"), 9)
	m.glow = 1.0
	m.ball(at + Vector3(0, 0.143, 0), Vector3(0.012, 0.026, 0.012), Color("ffd27a"), 9, 8)
	m.glow = 0.0


## Something made on a wheel: [how far out, how high] from its foot over the edge and in again.
static func _turned(m: MeshKit, at: Vector3, line: Array, color: Callable) -> void:
	var last := line.size() - 1
	m.surf(22, last, func(u: float, v: float) -> Vector3:
		var p: Array = line[roundi(v * last)]
		return at + Vector3(cos(u * TAU) * p[0], p[1], sin(u * TAU) * p[0]), func(_u: float, v: float, _p: Vector3) -> Color: return color.call(v), true)


## The top of the table with its grain, laid over the plain boards.
static func board() -> ArrayMesh:
	if _board == null:
		var sheet := PlateModels.Sheet.new()
		const N := 14
		for y in N + 1:
			for x in N + 1:
				var uv := Vector2(x, y) / N
				sheet.add(Vector3(lerpf(SPREAD.position.x, SPREAD.end.x, uv.x), HIGH, lerpf(SPREAD.position.y, SPREAD.end.y, uv.y)), Vector3.UP, PlateModels.PAINTED)
				sheet.uv[-1] = uv
		for y in N:
			for x in N:
				var k := y * (N + 1) + x
				sheet.i.append_array([k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1])
		_board = sheet.mesh()
	return _board


## A linen cloth over a heap of pieces, round its own middle.
static func cloth() -> ArrayMesh:
	if _cloth == null:
		var m := MeshKit.new(5)
		m.glow = -3.0  # Linen doesn't shine.
		m.surf(40, 40, func(u: float, v: float) -> Vector3:
			var p := Vector2(u - 0.5, v - 0.5) * 0.44
			p += Vector2(sin(v * 9.0 + 1.0), sin(u * 8.0)) * 0.008
			var d := p.length()
			var a := atan2(p.y, p.x)
			# What lies under it shows as a few soft corners. From there folds run out to the hem.
			var heap := 0.074 * smoothstep(0.200, 0.060, d * (1.0 + 0.10 * sin(a * 3.0 + 0.8)))
			for lump: Array in [[-0.070, -0.055, 0.045, 0.020], [0.075, -0.030, 0.050, 0.017], [-0.020, 0.075, 0.050, 0.019], [0.050, 0.070, 0.040, 0.012], [0.005, -0.085, 0.040, 0.013]]:
				heap += lump[3] * exp(-((p.x - lump[0]) * (p.x - lump[0]) + (p.y - lump[1]) * (p.y - lump[1])) / (lump[2] * lump[2]))
			var fold := 0.013 * (0.5 + 0.5 * sin(a * 11.0 + 0.7 + 3.0 * d / 0.2)) * smoothstep(0.075, 0.150, d) * smoothstep(0.32, 0.17, d)
			return Vector3(p.x, 0.012 + heap + fold, p.y),
			func(u: float, v: float, p: Vector3) -> Color:
				var line := 0.0
				for k: float in [u, v]:
					for at: Array in [[0.085, 0.016], [0.130, 0.006], [0.915, 0.016], [0.870, 0.006]]:
						line = maxf(line, smoothstep(at[1] + 0.012, at[1], absf(k - at[0])))
				var a := atan2(p.z, p.x)
				var d := Vector2(p.x, p.z).length()
				var low := (0.5 - 0.5 * sin(a * 11.0 + 0.7 + 3.0 * d / 0.2)) * smoothstep(0.075, 0.150, d) * smoothstep(0.32, 0.17, d)
				return Color("fff6e2").lerp(Color("3f6bb0"), line * 0.92).darkened(0.16 * low), false, false)
		_cloth = m.mesh()
	return _cloth


static func make_all() -> void:
	cloth()
