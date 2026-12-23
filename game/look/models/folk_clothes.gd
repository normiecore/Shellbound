class_name FolkClothes
extends RefCounted
## What clothes for one person are cut from: a body of any outline, panels, straps, buttons and collars that lie on that
## outline, sleeves, legs, shoes and boots. An outline is a list of [height, how wide], from the neck down to the hem.
## Everything is drawn on a person of the usual size, and stretched with them.


## How wide a body with this outline is at this height.
static func girth(shape: Array, y: float) -> float:
	var last := shape.size() - 1
	if y >= shape[0][0]:
		return shape[0][1]
	for i in last:
		if y >= shape[i + 1][0]:
			var before: float = shape[maxi(i - 1, 0)][1]
			var after: float = shape[mini(i + 2, last)][1]
			return cubic_interpolate(shape[i][1], shape[i + 1][1], before, after, (shape[i][0] - y) / (shape[i][0] - shape[i + 1][0]))
	return shape[last][1]


## A point on the outline, or `out` off it. Angle 0 is to their left (x above 0), a quarter turn is the front.
static func on(shape: Array, deep: float, angle: float, y: float, out := 0.0) -> Vector3:
	var r := girth(shape, y)
	return Vector3(cos(angle) * (r + out), y, sin(angle) * (r * deep + out))


static func body(m: MeshKit, shape: Array, color: Variant, deep := 0.86, nu := 16, nv := 10) -> void:
	var last := shape.size() - 1
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var x := v * last
		var i := mini(int(x), last - 1)
		return on(shape, deep, u * TAU, lerpf(shape[i][0], shape[i + 1][0], x - i)), color, true)


## Cloth laid over a body, full in the middle and round at its edges: an apron, a pocket, the front of a coat.
## `half` is how far round it reaches from its middle, at the top and at the bottom. Only its outside is drawn.
static func panel(m: MeshKit, shape: Array, deep: float, top: float, bottom: float, half: Vector2, color: Variant, thick := 0.020, middle := PI * 0.5, nu := 8, nv := 5, off := 0.0) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var x := _to_edges(u)
		var y := _to_edges(v)
		var full := pow(maxf(1.0 - pow(absf(x), 6.0), 0.0), 0.5) * pow(maxf(1.0 - pow(absf(y), 6.0), 0.0), 0.5)
		var k := y * 0.5 + 0.5
		return on(shape, deep, middle - x * lerpf(half.x, half.y, k), lerpf(top, bottom, k), off - 0.006 + (thick + 0.006) * full), color)


## 0 to 1 becomes -1 to 1, with more steps near the ends, where cloth turns over.
static func _to_edges(k: float) -> float:
	var x := k * 2.0 - 1.0
	return signf(x) * lerpf(absf(x), 1.0 - pow(1.0 - absf(x), 2.0), 0.65)


## A strap or a seam that follows the body through these points: [angle, height].
static func strap(m: MeshKit, shape: Array, deep: float, through: Array, radius: float, color: Variant, off := 0.0, sides := 5, segments := 0) -> void:
	m.tube(through.map(func(p: Array) -> Vector3: return on(shape, deep, p[0], p[1], off)), through.map(func(_p: Array) -> float: return radius), color, sides, segments if segments > 0 else (through.size() - 1) * 2)


static func button(m: MeshKit, shape: Array, deep: float, angle: float, y: float, radius: float, color: Color, off := 0.010) -> void:
	m.ball(on(shape, deep, angle, y, off), Vector3(radius, radius, radius * 0.8), color, 7, 4)


## A soft roll round the neck.
static func collar(m: MeshKit, color: Variant, wide := 0.182, fat := 0.045, y := 0.985, nu := 14) -> void:
	m.surf(nu, 5, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (wide + fat * cos(a)), y + fat * 1.1 * sin(a) + 0.012 * -sin(u * TAU), 0.012 + sin(u * TAU) * (wide * 0.88 + fat * cos(a))), color, true)


## An arm hanging from the shoulder at the side `s`. `bare` leaves the lower half without a sleeve, under a rolled cuff.
static func arm(m: MeshKit, s: float, sleeve: Variant, skin: Color, bare := false, cuff: Variant = null, fat := 1.0, hand: Variant = null, tall := 1.0) -> void:
	var path := [Vector3(0, 0.078, 0), Vector3(0, 0.040, 0), Vector3(0, 0.0, 0), Vector3(s * 0.05, -0.10, 0.0), Vector3(s * 0.1, -0.2, 0.0), Vector3(s * 0.108, -0.28, 0.015), Vector3(s * 0.11, -0.36, 0.03)]
	if bare:
		m.tube(path.slice(3), [0.050, 0.056, 0.054, 0.046], skin, 7, 4)
		m.tube([path[0], path[1], path[2], path[3], Vector3(s * 0.078, -0.150, 0)], [0.030, 0.076 * fat, 0.082 * fat, 0.080 * fat, 0.078 * fat], sleeve, 7, 5)
	else:
		m.tube(path, [0.030, 0.074 * fat, 0.081 * fat, 0.079 * fat, 0.074 * fat, 0.073 * fat, 0.072 * fat], sleeve, 8, 7)
	if cuff != null:
		var at: Vector3 = Vector3(s * 0.078, -0.150, 0) if bare else Vector3(s * 0.110, -0.345, 0.027)
		var way: Vector3 = Vector3(s * 0.45, -0.9, 0) if bare else Vector3(s * 0.05, -0.98, 0.18)
		m.tube([at - way * 0.024, at + way * 0.024], [0.088 * fat, 0.088 * fat], cuff, 8, 1)
	var palm: Color = skin if hand == null else hand
	m.ball(Vector3(s * 0.11, -0.41, 0.03), Vector3(0.058, 0.068 / tall, 0.062), palm, 8, 5)  # `tall` keeps the hands of a child round.
	m.ball(Vector3(s * 0.075, -0.405, 0.070), Vector3(0.024, 0.034 / tall, 0.024), palm, 6, 4)


## A leg from the hip. `bare` ends the trousers above the knee, with this much of the leg covered.
static func leg(m: MeshKit, trousers: Variant, skin := Color.WHITE, bare := 0.0, sock: Variant = null) -> void:
	if bare > 0.0:
		m.tube([Vector3(0, -bare + 0.02, 0), Vector3(0, -0.20, 0), Vector3(0, -0.31, 0)], [0.058, 0.061, 0.052], skin, 7, 3)
		m.tube([Vector3(0, 0.02, 0), Vector3(0, -bare * 0.5, 0), Vector3(0, -bare, 0)], [0.088, 0.094, 0.100], trousers, 8, 2)
	else:
		m.tube([Vector3(0, 0.02, 0), Vector3(0, -0.08, 0), Vector3(0, -0.165, 0), Vector3(0, -0.24, 0), Vector3(0, -0.31, 0)], [0.085, 0.085, 0.082, 0.080, 0.078], trousers, 8, 6)
	if sock != null:
		m.tube([Vector3(0, -0.225, 0), Vector3(0, -0.26, 0), Vector3(0, -0.32, 0)], [0.070, 0.068, 0.066], sock, 7, 2)


static func shoe(m: MeshKit, color: Color, sole: Variant = null) -> void:
	m.stuff = "smooth"
	m.ball(Vector3(0, -0.350, 0.05), Vector3(0.1, 0.070, 0.15), color, 10, 6)
	if sole != null:
		m.ball(Vector3(0, -0.392, 0.05), Vector3(0.106, 0.026, 0.156), sole, 10, 3)


## A boot, for "over", which bends with the ankle. `high` is where its top is, below the hip.
static func boot(m: MeshKit, color: Color, top: Color, sole: Color, high := -0.180) -> void:
	m.stuff = "smooth"
	m.tube([Vector3(0, -0.345, 0.010), Vector3(0, high, 0.004)], [0.090, 0.088], color, 8, 2)
	m.ball(Vector3(0, -0.345, 0.056), Vector3(0.108, 0.078, 0.160), color, 9, 5)
	m.tube([Vector3(0, high - 0.018, 0.004), Vector3(0, high + 0.018, 0.004)], [0.098, 0.098], top, 8, 1)
	m.ball(Vector3(0, -0.400, 0.057), Vector3(0.114, 0.022, 0.162), sole, 9, 3)


## A block with round corners, for boards, books, bags and boxes. `round_` near 1 is a ball, near 0 a brick.
static func block(m: MeshKit, at: Vector3, half: Vector3, color: Variant, turn := Vector3.ZERO, round_ := 0.35, nu := 12, nv := 6) -> void:
	var b := Basis.from_euler(turn)
	var soft := func(x: float) -> float: return signf(x) * pow(absf(x), round_)
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var a := u * TAU + PI / nu
		return at + b * (Vector3(soft.call(sin(v * PI)) * soft.call(cos(a)), soft.call(cos(v * PI)), soft.call(sin(v * PI)) * soft.call(sin(a))) * half), color, true)
