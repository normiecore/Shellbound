class_name CupModels
extends RefCounted
## Painted cups and the dresser they stand on. A cup on the dresser is small, so it only hints at its picture. The cup
## in the hand is drawn from nearer, and the real picture is laid on it by a paint of its own (see `printed`).

const WHITE := Color("f6f3ea")
const BLUE := Color("2c4a93")
const WOOD := Color("c9ab80")
const DARK := Color("8d6c50")
const SEA := Color("4c8088")
const TALL := 0.17  ## A cup, without its foot in the shelf.
const ROUND := 0.105
const ROWS := [0.628, 0.885, 1.145]  ## Where the cups on each board of the dresser stand.
const ROOM := 15
const HEIGHT := {"tea_dresser": 1.5, "doorstep_shell": 0.3}

static var _printed: Shader


static func has(id: String) -> bool:
	return id in ["tea_dresser", "doorstep_shell"]


## Meshes worth smoothing, for tools/improve_meshes.py.
static func make_all() -> void:
	ObjectModels.get_mesh("tea_dresser")
	ObjectModels.get_mesh("doorstep_shell")
	for style in 6:
		shelf_cups([["", style]])
	held("")


## One tile wide: a cupboard below, and boards above for cups.
static func _tea_dresser(m: MeshKit) -> void:
	for x: float in [-0.43, 0.43]:
		m.part(1 if x < 0.0 else 2, "post")
		m.box(Vector3(x, 0.30, 0.0), Vector3(0.07, 0.60, 0.44), DARK, Vector3.ZERO, 0.006)
		m.box(Vector3(x, 1.03, -0.11), Vector3(0.055, 0.94, 0.22), DARK, Vector3.ZERO, 0.006)
	m.part(3, "lay")
	m.box(Vector3(0, 0.31, -0.03), Vector3(0.82, 0.50, 0.36), SEA, Vector3.ZERO, 0.005)
	m.box(Vector3(0, 0.05, 0.0), Vector3(0.84, 0.07, 0.40), DARK, Vector3.ZERO, 0.005)
	m.part(4, "lay")
	for x: float in [-0.205, 0.205]:  # Two doors, each with a wave cut into it.
		m.box(Vector3(x, 0.31, 0.16), Vector3(0.375, 0.42, 0.035), Color("5d959b"), Vector3.ZERO, 0.005)
		m.box(Vector3(x, 0.31, 0.180), Vector3(0.27, 0.28, 0.016), Color("447880"), Vector3.ZERO, 0.004)
		m.tube([Vector3(x - 0.10, 0.29, 0.190), Vector3(x - 0.05, 0.34, 0.190), Vector3(x, 0.29, 0.190), Vector3(x + 0.05, 0.34, 0.190), Vector3(x + 0.10, 0.29, 0.190)], [0.012, 0.012, 0.012, 0.012, 0.012], Color("e9dcc0"), 5, 14)
		m.ball(Vector3(x * 0.17, 0.33, 0.195), 0.024, Color("e2b45c"), 8, 6)
	m.part(5, "lay")
	m.box(Vector3(0, 0.605, 0.0), Vector3(0.96, 0.045, 0.50), WOOD, Vector3.ZERO, 0.005)
	m.part(6, "lay")
	for i in 3:  # The back, plank by plank.
		m.box(Vector3(-0.27 + i * 0.27, 1.05, -0.21), Vector3(0.262, 0.86, 0.022), m.vary(Color("6d9a9c"), 0.03), Vector3.ZERO, 0.004)
	for y: float in [0.865, 1.125]:
		m.part(7 if y < 1.0 else 8, "lay")
		m.box(Vector3(0, y, -0.09), Vector3(0.84, 0.04, 0.24), WOOD, Vector3.ZERO, 0.004)
	m.part(9, "hang")
	m.box(Vector3(0, 1.48, -0.10), Vector3(0.96, 0.05, 0.28), WOOD, Vector3.ZERO, 0.005)
	for i in 5:  # A row of half shells along the top.
		m.ball(Vector3(-0.36 + i * 0.18, 1.515, -0.03), Vector3(0.085, 0.065, 0.045), m.vary(Color("efe2c8"), 0.02), 10, 6)


## A scallop shell lying open, with something small wrapped in a leaf inside.
static func _doorstep_shell(m: MeshKit) -> void:
	m.surf(36, 10, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := v * (0.30 + 0.018 * absf(sin(a * 7.0)) * v)
		return Vector3(cos(a) * r, 0.015 + 0.13 * v * v * v, sin(a) * r * 0.92), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("fbe9df").lerp(Color("e58d72"), smoothstep(0.2, 1.0, v) * (0.45 + 0.4 * absf(sin(u * TAU * 7.0)))), true)
	m.ball(Vector3(0, 0.09, 0.0), Vector3(0.13, 0.085, 0.10), Color("6f9f52"), 14, 9)
	m.ball(Vector3(0.05, 0.10, 0.03), Vector3(0.11, 0.07, 0.09), Color("86b45f"), 12, 8)
	m.tube([Vector3(-0.13, 0.10, 0.02), Vector3(0.0, 0.185, 0.02), Vector3(0.14, 0.10, 0.03)], [0.012, 0.012, 0.012], Color("e9dcc0"), 6, 12)
	for x: float in [-0.04, 0.04]:
		m.ball(Vector3(x, 0.195, 0.02), Vector3(0.042, 0.022, 0.026), Color("e9dcc0"), 8, 6)


## How many cups stand on each board when there are `count` of them: evenly, so that nothing looks missing.
static func rows(count: int) -> Array[int]:
	count = mini(count, ROOM)
	var out: Array[int] = [0, 0, 0]
	for i in count:
		out[[1, 0, 2][i % 3]] += 1
	return out


## Where cup `i` of `count` stands. They spread out along each board.
static func spot(i: int, count: int) -> Transform3D:
	var on := rows(count)
	var row := 0
	while i >= on[row] and row < 2:
		i -= on[row]
		row += 1
	var gap := minf(0.235, 0.80 / maxi(on[row], 1))
	return Transform3D(Basis(Vector3.UP, 0.45 + 0.35 * sin(i * 2.4 + row)), Vector3((i - (on[row] - 1) * 0.5) * gap, ROWS[row], [0.06, -0.075, -0.075][row]))


## All the cups that fit, joined into one. `list` holds [glaze, style] for each: glaze is "" for white painted in blue.
static func shelf_cups(list: Array) -> ArrayMesh:
	var m := MeshKit.new(5)
	for i in mini(list.size(), ROOM):
		m.xf = spot(i, list.size())
		_cup(m, list[i][0], int(list[i][1]), 16, 1)
	return m.mesh()


## One small cup by itself, for a page.
static func shelf_cup(glaze: String, style: int) -> ArrayMesh:
	var m := MeshKit.new(5)
	_cup(m, glaze, absi(style) % 6, 24, 2)
	return m.mesh()


static func _cup(m: MeshKit, glaze: String, style: int, sides: int, fine: int) -> void:
	var body := WHITE if glaze == "" else Color(glaze)
	var ink := BLUE if glaze == "" else WHITE.lerp(body, 0.12)
	if glaze != "":
		m.stuff = "clay"  # Or the kit takes a brown cup for wood and a yellow one for shell.
	# Up the outside, over the lip and down the inside.
	var line := [Vector2(0.0, 0.004), Vector2(0.052, 0.0), Vector2(0.060, 0.012), Vector2(0.086, 0.045), Vector2(0.100, 0.095), Vector2(ROUND, TALL), Vector2(0.096, TALL + 0.004), Vector2(0.090, 0.10), Vector2(0.070, 0.045), Vector2(0.0, 0.034)]
	m.surf(sides, (line.size() - 1) * fine, func(u: float, v: float) -> Vector3:
		var p := _along(line, v)
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), func(u: float, v: float, p: Vector3) -> Color:
			if v > 0.61:
				return WHITE.darkened(0.05) if glaze == "" else WHITE
			if p.y > TALL - 0.012:
				return ink
			if p.y < 0.02:
				return ink.lerp(body, 0.4)
			return ink.lerp(body, 1.0 - _hint(style, u, p.y / TALL)), true)
	m.tube([Vector3(0.090, 0.135, 0), Vector3(0.150, 0.130, 0), Vector3(0.160, 0.080, 0), Vector3(0.088, 0.055, 0)], [0.014, 0.013, 0.013, 0.013], ink if fine == 1 else body, 6 if fine == 1 else 10, 8 if fine == 1 else 20)


static func _along(line: Array, v: float) -> Vector2:
	var x := v * (line.size() - 1)
	var i := mini(int(x), line.size() - 2)
	return (line[i] as Vector2).lerp(line[i + 1], x - i)


## How much blue there is at a point of a small cup: six simple patterns, so neighbours look different.
static func _hint(style: int, u: float, h: float) -> float:
	if style < 0:
		return 0.0  # Left plain, for a picture.
	match style % 6:
		0: return smoothstep(0.35, 0.15, absf(h - 0.52 - 0.12 * sin(u * TAU * 4.0)))  # A wave.
		1: return smoothstep(0.2, 0.7, sin(u * TAU * 5.0)) * smoothstep(0.40, 0.2, absf(h - 0.55))  # Spots.
		2: return smoothstep(0.55, 0.2, h)  # Dipped.
		3: return smoothstep(0.3, 0.8, absf(sin(u * TAU * 3.0))) * smoothstep(0.95, 0.4, h)  # Leaves.
		4: return smoothstep(0.62, 0.72, h) * 0.8 + smoothstep(0.30, 0.22, h) * 0.8  # Two bands.
	return smoothstep(0.5, 0.9, sin(u * TAU * 2.0 + h * 5.0))  # A sprig going round.


## One cup seen close to, facing the camera (+z) with its handle to the right. Its picture goes on with `printed`.
static func held(glaze: String) -> ArrayMesh:
	var m := MeshKit.new(6)
	m.keep_shape = true
	_cup(m, glaze, -1, 64, 5)
	for p in m.points:  # Where on the picture each point is. Outside 0 to 1 there is only glaze, and so at the back and inside.
		var u := 0.5 - wrapf(atan2(p.z, p.x) - PI * 0.5, -PI, PI) / 2.5
		var r := Vector2(p.x, p.z).length()
		var on: bool = u > -0.1 and u < 1.1 and r > 0.04 and r > lerpf(0.075, 0.101, clampf((p.y - 0.03) / 0.12, 0.0, 1.0)) - 0.008 * float(p.y > 0.03) and p.y < TALL
		m.anchors.append(Vector2(u, 1.0 - (p.y - 0.022) / (TALL - 0.034) if on else -1.0))
	return m.mesh()


## The usual paint, with a picture on the side of the cup: in blue on white, in white on a coloured glaze.
static func printed(look: Look, picture: Texture2D, glaze := "") -> ShaderMaterial:
	if _printed == null:
		_printed = Shader.new()
		_printed.code = look.paint.shader.code.replace("// VARIANT HERE", "#define PRINTED")
	var out := look.paint.duplicate() as ShaderMaterial
	out.shader = _printed
	out.set_shader_parameter("picture", picture)
	if glaze != "":
		out.set_shader_parameter("print_ink", Vector3(0.86, 0.83, 0.74))
	return out
