extends RefCounted
## What comes off the workbench: feeders, of which no two need be alike, and channels that carry water. The rules are in
## core/workshop.gd. See FurnitureModels for what these constants mean.

const HEIGHT := {"feeder": 1.20, "channel_driftwood": 0.11, "channel_clay": 0.11, "channel_copper": 0.11}
const UNDER := {"feeder": [0.44, 0.42, 0.78], "channel_driftwood": [0.50, 0.30, 0.45], "channel_clay": [0.50, 0.30, 0.45], "channel_copper": [0.50, 0.30, 0.45]}
const MATTER := {"feeder": "wood", "channel_driftwood": "wood", "channel_clay": "stone", "channel_copper": "stone"}
const TOUCH := {"feeder": [Vector3(0, 0.45, 0), Vector3(0, 0.95, 0)]}
const RIM := {"driftwood": Color("d8b27a"), "clay": Color("e6c49a"), "copper": Color("73a996")}  ## Where the colour goes.
const PAINT := {"channel_driftwood": RIM.driftwood, "channel_clay": RIM.clay, "channel_copper": RIM.copper}

const WOOD := Color("a5825c")
const CLAY := Color("c9714f")
const COPPER := Color("c67a4c")
const BODY := {"driftwood": WOOD, "clay": CLAY, "copper": COPPER}
const WATER := Color("63b3c4")
const DISH := {"driftwood": 0.62, "clay": 0.34, "copper": 0.60}  ## How high the food lies.
const WIDE := {"driftwood": 0.25, "clay": 0.30, "copper": 0.24}  ## And how far it is spread.


static func _stuff(of: String) -> String:
	return {"driftwood": "wood", "clay": "thrown", "copper": "iron"}[of]


# --- Feeders ----------------------------------------------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	if thing.id != "feeder":
		return ""
	var with := Workshop.tidy(thing.get("look"))
	return "%s,%s,%s,%d,%d" % [with.of, with.paint, with.mark, Workshop.food(thing), Workshop.left(thing).size()]


static func own_mesh(_id: String, own: String) -> ArrayMesh:
	var about := own.split(",")
	var m := MeshKit.new(5)
	_draw(m, about[0], about[1], about[2], about[3].to_int(), about[4].to_int())
	return m.mesh()


static func _feeder(m: MeshKit) -> void:
	_draw(m, "driftwood", "", "", 3, 0)


static func colour(of: String, paint: String) -> Color:
	return RIM[of] if paint == "" else Pottery.colour(paint)


static func _draw(m: MeshKit, of: String, paint: String, mark: String, food: int, left: int) -> void:
	var glaze := colour(of, paint)
	m.stuff = _stuff(of)
	match of:
		"driftwood": _table(m, glaze, mark)
		"clay": _bowl(m, glaze, mark)
		"copper": _hanging(m, glaze, mark)
	m.stuff = ""
	m.part(6, "hang")
	var at := Vector3(0, DISH[of], 0)
	for i in food * 4:  # Round fruit, some of each colour, in a heap that goes down.
		var a := i * 2.4
		var r: float = WIDE[of] * 0.72 * sqrt((i % 12 + 0.5) / 12.0)
		m.ball(at + Vector3(cos(a) * r, 0.035 + 0.05 * (i / 12), sin(a) * r), 0.042, m.vary([Color("c8405a"), Color("e8a13a"), Color("7d4a8c")][i % 3], 0.04), 7, 5)
	for i in left:  # Seeds, larger than life so that they are seen, at the front edge.
		m.ball(at + Vector3(-0.10 + 0.10 * i, 0.045, WIDE[of] * 0.92), Vector3(0.034, 0.026, 0.048), Color("fff0b8"), 8, 6)


## The pattern goes round something that is `wide` across there: `at` gives the point at an angle and a height from 0 to 1.
static func _marks(m: MeshKit, mark: String, glaze: Color, at: Callable, thick := 0.012) -> void:
	var light := Color("fff4dc") if glaze.get_luminance() < 0.72 else Color("2f6f78")
	match mark:
		"bands":
			for h: float in [0.28, 0.72]:
				m.tube(range(25).map(func(i: int) -> Vector3: return at.call(i * TAU / 24.0, h)), range(25).map(func(_i: int) -> float: return thick), light, 5, 24)
		"waves":
			m.tube(range(49).map(func(i: int) -> Vector3: return at.call(i * TAU / 48.0, 0.5 + 0.28 * sin(i * TAU / 6.0))), range(49).map(func(_i: int) -> float: return thick), light, 5, 48)
		"dots":
			for i in 12:
				m.ball(at.call(i * TAU / 12.0, 0.5), thick * 2.1, light, 7, 5)


## A tray on a post, under a round roof.
static func _table(m: MeshKit, glaze: Color, mark: String) -> void:
	m.part(1, "post")
	m.tube([Vector3(0.015, 0, 0), Vector3(-0.01, 0.30, 0.01), Vector3(0, 0.60, 0)], [0.062, 0.050, 0.055], WOOD, 9, 4)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		m.tube([Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24), Vector3(cos(a) * 0.03, 0.24, sin(a) * 0.03)], [0.030, 0.026], WOOD.darkened(0.10), 7, 1)
	m.part(2, "lay")
	HomeKit.turned(m, Vector3.ZERO, [[0.575, 0.0], [0.575, 0.30], [0.60, 0.325], [0.655, 0.325], [0.655, 0.295], [0.62, 0.285], [0.615, 0.0]], WOOD.lightened(0.10), 20)
	m.part(3, "post")
	for i in 3:
		var a := i * TAU / 3.0 + PI / 6.0
		m.stick(Vector3(cos(a) * 0.27, 0.62, sin(a) * 0.27), Vector3(cos(a) * 0.25, 0.98, sin(a) * 0.25), 0.018, WOOD.darkened(0.05), 6)
	m.part(4, "shape")
	var line := [[0.955, 0.37], [0.975, 0.39], [1.00, 0.375], [1.07, 0.26], [1.13, 0.13], [1.165, 0.04], [1.17, 0.0]]
	HomeKit.turned(m, Vector3.ZERO, [[0.955, 0.0]] + line, glaze, 24)
	m.part(5, "hang")
	m.ball(Vector3(0, 1.175, 0), 0.036, WOOD, 9, 6)
	_marks(m, mark, glaze, func(a: float, h: float) -> Vector3:
		var r := lerpf(0.365, 0.20, h)
		return Vector3(cos(a) * r, lerpf(1.012, 1.105, h), sin(a) * r))


## A wide bowl on a foot, low enough for whoever hops.
static func _bowl(m: MeshKit, glaze: Color, mark: String) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.19], [0.03, 0.195], [0.07, 0.13], [0.16, 0.11], [0.20, 0.14]], CLAY, 20)
	m.part(2, "shape")
	HomeKit.turned(m, Vector3.ZERO, [[0.19, 0.0], [0.19, 0.15], [0.22, 0.26], [0.29, 0.345], [0.37, 0.375], [0.395, 0.372], [0.39, 0.345], [0.345, 0.325], [0.33, 0.0]],
		func(_u: float, v: float, _p: Vector3) -> Color: return CLAY.lightened(0.10) if v > 0.90 or v < 0.10 else glaze, 26)
	m.part(5, "hang")
	_marks(m, mark, glaze, func(a: float, h: float) -> Vector3:
		var r := lerpf(0.325, 0.378, h)
		return Vector3(cos(a) * r, lerpf(0.262, 0.355, h), sin(a) * r))


## A bright dish hung from a crook.
static func _hanging(m: MeshKit, glaze: Color, mark: String) -> void:
	m.part(1, "post")
	m.tube([Vector3(-0.30, 0, 0), Vector3(-0.31, 0.60, 0), Vector3(-0.27, 1.02, 0), Vector3(-0.10, 1.17, 0), Vector3(0.0, 1.11, 0)], [0.030, 0.027, 0.025, 0.022, 0.018], COPPER.darkened(0.16), 9, 16)
	HomeKit.turned(m, Vector3(-0.30, 0, 0), [[0.0, 0.0], [0.0, 0.13], [0.025, 0.13], [0.05, 0.04]], COPPER.darkened(0.16), 14)
	m.part(3, "rope")
	for i in 3:
		var a := i * TAU / 3.0 + PI * 0.5
		m.stick(Vector3(cos(a) * 0.275, 0.665, sin(a) * 0.275), Vector3(0, 1.10, 0), 0.008, COPPER.darkened(0.05), 5)
	m.part(4, "shape")
	HomeKit.turned(m, Vector3.ZERO, [[0.50, 0.0], [0.505, 0.10], [0.54, 0.20], [0.60, 0.265], [0.665, 0.29], [0.68, 0.285], [0.67, 0.265], [0.61, 0.24], [0.59, 0.0]],
		func(_u: float, v: float, _p: Vector3) -> Color: return COPPER.lightened(0.12) if v > 0.55 or v < 0.10 else glaze, 26)
	m.part(5, "hang")
	_marks(m, mark, glaze, func(a: float, h: float) -> Vector3:
		var r := lerpf(0.235, 0.288, h)
		return Vector3(cos(a) * r, lerpf(0.565, 0.655, h), sin(a) * r), 0.010)


# --- Channels ---------------------------------------------------------------------------------------------------------


static func _channel_driftwood(m: MeshKit) -> void: channel(m, "driftwood", "alone", false)
static func _channel_clay(m: MeshKit) -> void: channel(m, "clay", "alone", false)
static func _channel_copper(m: MeshKit) -> void: channel(m, "copper", "alone", false)


## One length of it, as it joins its neighbours. Low enough to step over, and it lies on the ground.
static func channel(m: MeshKit, of: String, shape: String, wet: bool) -> void:
	m.stuff = _stuff(of)
	m.part(1, "set")
	var ways: Array = [Joins.E, Joins.W] if shape == "alone" else Joins._ways(shape)
	var long := 0.40 if shape == "alone" else 0.5
	if shape in ["alone", "straight"]:
		_run(m, of, wet, func(t: float) -> Array: return [Vector3(lerpf(-long, long, t), 0, 0), Joins.E], 4)
	elif shape == "corner":  # From the north round to the east.
		_run(m, of, wet, func(t: float) -> Array:
			var a := t * PI * 0.5
			return [Vector3(0.5 - 0.5 * cos(a), 0, -0.5 + 0.5 * sin(a)), Vector3(sin(a), 0, cos(a))], 8)
	elif shape == "end":  # Rounded off, with a full half circle.
		_run(m, of, wet, func(t: float) -> Array: return [Joins.E * lerpf(0.0, 0.5, t), Joins.E], 2)
		_wall(m, of, func(t: float) -> Array: return [Vector3.ZERO, Vector3(-sin(t * PI), 0, -cos(t * PI))], 10)
		if wet:
			m.stuff = "smooth"
			m.surf(10, 1, func(u: float, v: float) -> Vector3: return Vector3(-sin(u * PI), 0, -cos(u * PI)) * 0.122 * v + Vector3(0, 0.068, 0), func(_u: float, _v: float, _p: Vector3) -> Color: return WATER, false, true)
	else:
		for way: Vector3 in ways:
			_run(m, of, wet, func(t: float) -> Array: return [way * lerpf(MEET, 0.5, t), way], 2)
		_floor(m, 0.033, MEET, _tint(of, 6))
		if shape == "tee":
			_wall(m, of, func(t: float) -> Array: return [Joins.E * lerpf(-MEET, MEET, t), Joins.S], 2)
		if wet:
			m.stuff = "smooth"
			_floor(m, 0.068, MEET, WATER)
	m.stuff = ""


const MEET := 0.165  ## How far from the middle the arms of a crossing begin.
const SIDE := [[0.185, 0.0], [0.180, 0.082], [0.165, 0.100], [0.145, 0.100], [0.130, 0.082], [0.105, 0.040], [0.0, 0.032]]


static func _tint(of: String, i: int) -> Color:
	return RIM[of] if i in [2, 3, 4] else (BODY[of] as Color).darkened(0.20 if i > 4 else 0.0)


static func _run(m: MeshKit, of: String, wet: bool, line: Callable, steps: int) -> void:
	var last := SIDE.size() - 1
	m.surf(steps, last * 2, func(u: float, v: float) -> Vector3:
		var k := roundi(v * last * 2) - last
		var p: Array = SIDE[last - absi(k)]
		var at: Array = line.call(u)
		return at[0] + (at[1] as Vector3).cross(Vector3.UP) * p[0] * signf(k) + Vector3(0, p[1], 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return _tint(of, last - absi(roundi(v * last * 2) - last)), false, true)
	if wet:
		var was := m.stuff
		m.stuff = "smooth"
		m.surf(steps, 2, func(u: float, v: float) -> Vector3:
			var at: Array = line.call(u)
			return at[0] + (at[1] as Vector3).cross(Vector3.UP) * lerpf(-0.122, 0.122, v) + Vector3(0, 0.068, 0), func(_u: float, v: float, _p: Vector3) -> Color: return WATER, false, true)
		m.stuff = was


## One wall and the floor in front of it, `to` the side that line(t) gives as [where, outwards].
static func _wall(m: MeshKit, of: String, line: Callable, steps: int) -> void:
	var last := SIDE.size() - 1
	m.surf(steps, last, func(u: float, v: float) -> Vector3:
		var p: Array = SIDE[last - roundi(v * last)]
		var at: Array = line.call(u)
		return at[0] + (at[1] as Vector3) * p[0] + Vector3(0, p[1], 0), func(_u: float, v: float, _p: Vector3) -> Color: return _tint(of, last - roundi(v * last)), false, true)


## A flat square in the middle, where channels meet.
static func _floor(m: MeshKit, high: float, half: float, color: Color) -> void:
	m.surf(1, 1, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-half, half, u), high, lerpf(half, -half, v)), func(_u: float, _v: float, _p: Vector3) -> Color: return color, false, true)
