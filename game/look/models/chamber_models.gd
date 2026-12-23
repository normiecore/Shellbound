class_name ChamberModels
extends RefCounted
## The quiet chamber under the Sounding Caves: a round room of worn rock with a still pool in it, the steps down, the bell
## somebody lived in, and what the glow worms draw. In its own space: y is up from the floor, +z is towards the view.

const MIDDLE := Vector3(0, 0, -1.0)  ## Of the pool and the room.
const POOL := Vector2(2.45, 2.65)  ## Half as wide, half as deep.
const ROOM := Vector2(4.5, 4.3)
const HIGH := 7.9
const WATER := -0.12
const LEDGE := Vector2i(-3, -2)
const STEP_UP := Vector2i(-3, -1)
const BELL := Vector3(2.15, 0.0, -3.55)
const DOOR := Vector3(-3.05, 0.0, 1.75)
const WORMS := 420
const ROCK := [Color("7c6a78"), Color("94808a"), Color("665a70"), Color("a08c90")]
const BRONZE := Color("b98a4e")
const GREEN := Color("6fa694")


## How far out the edge of the water is along an angle, from MIDDLE.
static func rim(a: float) -> float:
	var r := 1.0 / sqrt(pow(cos(a) / POOL.x, 2.0) + pow(sin(a) / POOL.y, 2.0))
	return r * (1.0 + 0.035 * sin(a * 3.0 + 0.6) + 0.025 * sin(a * 7.0))


static func wall(a: float) -> float:
	var r := 1.0 / sqrt(pow(cos(a) / ROOM.x, 2.0) + pow(sin(a) / ROOM.y, 2.0))
	return r * (1.0 + 0.03 * sin(a * 5.0 + 1.0))


static func in_pool(x: float, z: float, more := 0.0) -> bool:
	var p := Vector2(x - MIDDLE.x, z - MIDDLE.z)
	return p.length() < rim(p.angle()) + more


## Height of the floor.
static func floor_at(x: float, z: float) -> float:
	var y := 0.05 * sin(x * 1.7) * cos(z * 1.3)
	y += 0.85 * smoothstep(0.95, 0.50, maxf(absf(x - LEDGE.x + 0.15), absf(z - LEDGE.y)))
	y = maxf(y, 0.42 * smoothstep(0.75, 0.42, maxf(absf(x - STEP_UP.x + 0.15), absf(z - STEP_UP.y))))
	return y


static func at(t: Vector2i) -> Vector3:
	return Vector3(t.x, floor_at(t.x, t.y), t.y)


static func can_walk(t: Vector2i) -> bool:
	if t in [LEDGE, STEP_UP]:
		return true
	if absi(t.x) > 3 or t.y > 3 or in_pool(t.x, t.y, 0.18) or Vector2(t.x - BELL.x, t.y - BELL.z).length() < 0.95:
		return false
	var p := Vector2(t.x - MIDDLE.x, t.y - MIDDLE.z)
	return p.length() < wall(p.angle()) - 0.55 or t.y > 0


static func _stone(p: Vector3, m: MeshKit) -> Color:
	var layer := p.y * 1.9 + 0.5 * sin(p.x * 1.1 + p.z * 0.9)
	var c: Color = ROCK[posmod(floori(layer), 4)]
	c = c.lerp(ROCK[posmod(floori(layer) + 1, 4)], smoothstep(0.75, 1.0, layer - floorf(layer)))
	return m.vary(c, 0.05)


## The floor out from the water, with a lip that goes down under it.
static func ground(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "rock"
	m.surf(64, 13, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := rim(a)
		var row := roundi(v * 13.0)
		var far := wall(a) + 0.35 if sin(a) < 0.25 else lerpf(wall(a) + 0.35, 12.0, smoothstep(0.25, 0.7, sin(a)))
		var out: float = r - [0.16, 0.05, 0.0][row] if row < 3 else lerpf(r + 0.10, far, pow((row - 3) / 10.0, 1.3))
		var x := MIDDLE.x + cos(a) * out
		var z := MIDDLE.z + sin(a) * out
		return Vector3(x, [-0.75, -0.16, -0.04][row] if row < 3 else floor_at(x, z), z),
		func(_u: float, _v: float, p: Vector3) -> Color: return _stone(p + Vector3(0, 0.4 * sin(p.x * 2.0 + p.z), 0), m), true, false)


## The walls and the roof, seen only from inside. The near half turns its back to the view and is not drawn.
static func walls(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "rock"
	m.surf(56, 22, func(u: float, v: float) -> Vector3:
		return on_wall(u * TAU, v), func(_u: float, _v: float, p: Vector3) -> Color: return _stone(p, m), true, false)


static func on_wall(a: float, v: float) -> Vector3:
	var up := v * PI * 0.5
	var r := wall(a) * pow(cos(up), 0.62)
	r *= 1.0 + 0.035 * sin(a * 9.0 + v * 6.0) * cos(up) + 0.05 * sin(a * 4.0 - v * 9.0) * cos(up)
	r += 0.10 * absf(sin(v * 26.0 + sin(a * 3.0))) * cos(up)
	return Vector3(MIDDLE.x + cos(a) * r, -0.12 + HIGH * sin(up), MIDDLE.z + sin(a) * r)


## A point a little in front of the wall at the back, at this height and this far across.
static func before_wall(x: float, y: float) -> Vector3:
	var up := asin(clampf(y / HIGH, 0.0, 0.995))
	var s := pow(cos(up), 0.62) * 0.90
	var z := MIDDLE.z - ROOM.y * sqrt(maxf(0.0, s * s - pow(x / ROOM.x, 2.0)))
	return Vector3(x, y, z)


## Everything that lies about: broken points on the floor and hanging ones above, and the steps.
static func rocks(m: MeshKit) -> void:
	m.stuff = "rock"
	for p: Array in [[-3.9, -3.3, 0.40, 1.9], [-3.3, -3.75, 0.26, 1.0], [2.9, -4.35, 0.24, 0.8], [3.75, -3.6, 0.44, 2.3], [-1.9, -4.45, 0.20, 0.55], [3.75, 0.4, 0.30, 0.8], [-3.95, 0.35, 0.34, 1.2], [3.3, 3.6, 0.42, 0.5]]:
		_point(m, Vector3(p[0], floor_at(p[0], p[1]) - 0.1, p[1]), p[3], p[2], 1.0)
	for p: Array in [[-2.5, -3.2, 1.5, 0.30], [-1.9, -3.7, 0.8, 0.2], [2.7, -2.6, 1.7, 0.34], [2.2, -3.4, 0.8, 0.22], [3.2, -1.4, 1.0, 0.26], [-3.3, -1.4, 0.9, 0.25]]:
		var s := Vector2((p[0] - MIDDLE.x) / ROOM.x, (p[1] - MIDDLE.z) / ROOM.y).length()
		_point(m, Vector3(p[0], HIGH * sin(acos(clampf(pow(s, 1.0 / 0.62), 0.0, 1.0))) + 0.15, p[1]), -p[2], p[3], 1.0)
	# The flat place at the back on the left. Its near edge is worn round.
	for i in 5:
		m.box(DOOR + Vector3(-0.30 * i, 0.13 + 0.26 * i, 0.05 * i), Vector3(0.62, 0.26 + 0.52 * i, 1.25), m.vary(ROCK[1], 0.04), Vector3(0, 0.10, 0), 0.03)
	for i in 9:  # An arch round them.
		var a := lerpf(-0.15, PI + 0.15, i / 8.0)
		m.ball(DOOR + Vector3(-0.95, 1.25 + 1.05 * sin(a), 0.05 - 0.95 * cos(a)), Vector3(0.42, 0.34, 0.34), _stone(Vector3(i, i * 0.7, 0), m), 9, 6, 0.10)


static func _point(m: MeshKit, foot: Vector3, long: float, wide: float, dark: float) -> void:
	m.surf(9, 7, func(u: float, v: float) -> Vector3:
		var r := wide * (pow(1.0 - v, 1.35) * 0.95 + 0.05) * (1.0 + 0.10 * sin(v * 21.0 + foot.x)) * (1.0 + 0.6 * smoothstep(0.2, 0.0, v)) * float(v < 1.0)
		return foot + Vector3(cos(u * TAU) * r, long * v, sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return (ROCK[1] as Color).lerp(Color("c9bdb8"), 0.5 * v) * dark, true, long < 0.0)


## The water: a sheet out to the lip. Red is how near the edge a point is.
static func water() -> ArrayMesh:
	var points := PackedVector3Array([MIDDLE + Vector3(0, WATER, 0)])
	var colors := PackedColorArray([Color.BLACK])
	var indices := PackedInt32Array()
	var round_ := 48
	for j in range(1, 7):
		for i in round_:
			var a := i * TAU / round_
			var k := j / 6.0
			points.append(MIDDLE + Vector3(cos(a), 0, sin(a)) * rim(a) * k + Vector3(0, WATER, 0))
			colors.append(Color(k, 0, 0))
	for i in round_:
		var n := (i + 1) % round_
		indices.append_array([0, 1 + i, 1 + n])
		for j in 5:
			var a := 1 + j * round_
			indices.append_array([a + i, a + round_ + i, a + n, a + n, a + round_ + i, a + round_ + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The bell, mouth down, about the middle of its mouth. `size` is how high it is.
static func bell(m: MeshKit, size: float) -> void:
	var paint := func(u: float, v: float, p: Vector3) -> Color:
		var old := 0.5 + 0.5 * sin(u * TAU * 3.0 + v * 7.0) * sin(u * TAU * 2.0 - v * 5.0)
		var c := BRONZE.lerp(GREEN, clampf(0.62 * old + 0.25 * smoothstep(0.75, 1.0, v), 0.0, 0.85))
		return c.lerp(Color("6d4a2c"), 0.55 * float(absf(v - 0.40) < 0.022 or absf(v - 0.88) < 0.022)).darkened(0.10 * sin(p.y * 30.0))
	m.stuff = "brass"
	var shape := [[0.50, 0.0], [0.485, 0.05], [0.43, 0.14], [0.375, 0.28], [0.345, 0.45], [0.33, 0.62], [0.30, 0.74], [0.225, 0.83], [0.10, 0.875], [0.0, 0.88]]
	var along := func(v: float, inset: float) -> Vector2:
		var i := mini(floori(v * 9.0), 8)
		var a: Array = shape[i]
		var b: Array = shape[i + 1]
		var k := v * 9.0 - i
		return Vector2(maxf(lerpf(a[0], b[0], k) - inset, 0.0), lerpf(a[1], b[1], k) - (0.03 if inset > 0.0 and v > 0.5 else 0.0)) * size
	m.surf(22, 18, func(u: float, v: float) -> Vector3:
		var r: Vector2 = along.call(v, 0.0)
		return Vector3(cos(u * TAU) * r.x, r.y, sin(u * TAU) * r.x), paint, true, true)
	m.surf(18, 9, func(u: float, v: float) -> Vector3:
		var r: Vector2 = along.call(v, 0.035)
		return Vector3(cos(u * TAU) * r.x, r.y, sin(u * TAU) * r.x), Color("4b3a2c"), true, false)
	var loop := []
	for i in 7:
		var a := lerpf(-0.2, PI + 0.2, i / 6.0)
		loop.append(Vector3(cos(a) * 0.085, 0.89 + 0.10 * sin(a), 0) * size)
	m.tube(loop, [0.030 * size, 0.030 * size, 0.030 * size, 0.030 * size, 0.030 * size, 0.030 * size, 0.030 * size], BRONZE, 7, 14)
	m.stick(Vector3(0, 0.80, 0) * size, Vector3(0, 0.10, 0) * size, 0.020 * size, Color("6d4a2c"), 6)
	m.ball(Vector3(0, 0.06, 0) * size, 0.075 * size, Color("8a6236"), 10, 7)
	# Somebody has scratched a small crab in it, as they did in the teapot.
	var mark := Color("f3dcb8")
	var on := func(a: float, y: float) -> Vector3:
		var r := lerpf(0.375, 0.345, clampf((y - 0.28) / 0.17, 0.0, 1.0)) + 0.006
		return Vector3(sin(a) * r, y, cos(a) * r) * size
	var line := func(from: Vector2, to: Vector2) -> void: m.stick(on.call(from.x, from.y), on.call(to.x, to.y), 0.007 * size, mark, 4)
	for i in 8:
		line.call(Vector2(cos(i * TAU / 8.0) * 0.20, 0.56 + 0.055 * sin(i * TAU / 8.0)), Vector2(cos((i + 1) * TAU / 8.0) * 0.20, 0.56 + 0.055 * sin((i + 1) * TAU / 8.0)))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			line.call(Vector2(side * (0.10 + 0.07 * i), 0.515), Vector2(side * (0.16 + 0.10 * i), 0.465))
		line.call(Vector2(side * 0.19, 0.58), Vector2(side * 0.33, 0.64))


# --- What the worms draw ----------------------------------------------------------------------------------------------


## Each picture is lines, across from -1 to 1 and up from -1 to 1.
static func pictures() -> Array:
	var ring := func(x: float, y: float, w: float, h: float, from := 0.0, to := TAU) -> Array:
		var out := []
		for i in 17:
			var a := lerpf(from, to, i / 16.0)
			out.append(Vector2(x + cos(a) * w, y + sin(a) * h))
		return out
	# A small person, with a scarf that blows about.
	var small := func(x: float, y: float, s: float, wave: float) -> Array:
		return [ring.call(x, y + 0.60 * s, 0.13 * s, 0.13 * s), [Vector2(x - 0.02 * s, y + 0.46 * s), Vector2(x - 0.17 * s, y + 0.02 * s), Vector2(x + 0.17 * s, y + 0.02 * s), Vector2(x + 0.02 * s, y + 0.46 * s)],
			[Vector2(x - 0.07 * s, y), Vector2(x - 0.08 * s, y - 0.20 * s)], [Vector2(x + 0.07 * s, y), Vector2(x + 0.08 * s, y - 0.20 * s)],
			[Vector2(x + 0.04 * s, y + 0.36 * s), Vector2(x + 0.20 * s, y + lerpf(0.24, 0.52, wave) * s), Vector2(x + 0.27 * s, y + lerpf(0.10, 0.74, wave) * s)],
			[Vector2(x - 0.04 * s, y + 0.44 * s), Vector2(x - 0.20 * s, y + 0.42 * s), Vector2(x - 0.32 * s, y + 0.48 * s)]]
	var bell_ := func(x: float, y: float, s: float) -> Array:
		return [[Vector2(x - 0.36 * s, y), Vector2(x - 0.26 * s, y + 0.16 * s), Vector2(x - 0.22 * s, y + 0.44 * s), Vector2(x - 0.12 * s, y + 0.60 * s), Vector2(x, y + 0.63 * s), Vector2(x + 0.12 * s, y + 0.60 * s), Vector2(x + 0.22 * s, y + 0.44 * s), Vector2(x + 0.26 * s, y + 0.16 * s), Vector2(x + 0.36 * s, y), Vector2(x - 0.36 * s, y)],
			ring.call(x, y + 0.68 * s, 0.05 * s, 0.05 * s)]
	# Whoever lives in it, seen from the front: wide, with eyes on stalks, legs to both sides and two claws held up.
	var crab := func(x: float, y: float, s: float) -> Array:
		var out := [ring.call(x, y, 0.30 * s, 0.17 * s)]
		for side: float in [-1.0, 1.0]:
			out.append([Vector2(x + side * 0.08 * s, y + 0.16 * s), Vector2(x + side * 0.10 * s, y + 0.27 * s)])
			out.append(ring.call(x + side * 0.10 * s, y + 0.31 * s, 0.04 * s, 0.04 * s))
			for i in 3:
				var from := Vector2(x + side * (0.27 - 0.07 * i) * s, y - (0.07 + 0.045 * i) * s)
				out.append([from, from + Vector2(side * (0.17 - 0.03 * i), 0.02) * s, from + Vector2(side * (0.25 - 0.05 * i), -0.15 + 0.02 * i) * s])
			out.append([Vector2(x + side * 0.28 * s, y + 0.05 * s), Vector2(x + side * 0.44 * s, y + 0.10 * s), Vector2(x + side * 0.47 * s, y + 0.22 * s)])
			var gap := PI * 0.5 + side * 0.35  # Open at the top, a little inwards.
			out.append(ring.call(x + side * 0.47 * s, y + 0.34 * s, 0.10 * s, 0.12 * s, gap + 0.45, gap + TAU - 0.45))
		return out
	# At first: under the bell, with only its eyes, claws and feet out.
	var one: Array = small.call(-0.62, -0.42, 1.05, 0.55) + bell_.call(0.42, -0.42, 1.0)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			one.append([Vector2(0.42 + side * (0.10 + 0.14 * i), -0.42), Vector2(0.42 + side * (0.13 + 0.19 * i), -0.62)])
		one.append([Vector2(0.42 + side * 0.32, -0.36), Vector2(0.42 + side * 0.44, -0.30)])
		one.append(ring.call(0.42 + side * 0.48, -0.20, 0.07, 0.09, PI * 0.5 + side * 0.35 + 0.5, PI * 0.5 + side * 0.35 + TAU - 0.5))
		one.append(ring.call(0.42 + side * 0.08, -0.29, 0.035, 0.035))
	one += [[Vector2(-1.0, -0.68), Vector2(-0.3, -0.70), Vector2(0.4, -0.67), Vector2(1.0, -0.69)]]
	# Later: out of it, and big.
	var two: Array = small.call(-0.80, -0.47, 0.72, 0.4) + bell_.call(0.82, -0.60, 0.42) + crab.call(0.12, -0.10, 1.45)
	two += [[Vector2(-1.0, -0.62), Vector2(-0.4, -0.64), Vector2(0.4, -0.64), Vector2(1.0, -0.62)]]
	# And off through the water, with a wave.
	var three: Array = small.call(-0.70, 0.30, 0.85, 1.0)
	three += [[Vector2(-1.0, 0.12), Vector2(-0.72, 0.13), Vector2(-0.45, 0.10), Vector2(-0.38, -0.08)]]
	three.append(range(13).map(func(i: int) -> Vector2: return Vector2(-0.36 + i * 0.113, 0.035 * sin(i * 1.57))))
	three += crab.call(0.34, -0.62, 1.15)
	three += [ring.call(-0.42, -0.40, 0.035, 0.035), ring.call(-0.35, -0.28, 0.025, 0.025), [Vector2(-0.6, -0.92), Vector2(0.1, -0.95), Vector2(0.95, -0.91)]]
	return [one, two, three]


## Where every worm hangs, a row for each picture after the one where they hang any old how.
static func places() -> ImageTexture:
	var all := pictures()
	var image := Image.create(WORMS, all.size() + 1, false, Image.FORMAT_RGBAF)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var loose := []
	for i in WORMS:
		var p: Vector3
		if i % 4 == 0:  # Some lower on the walls, to left and right.
			var a := rng.randf_range(-PI, 0.0)
			p = on_wall(a, rng.randf_range(0.14, 0.42))
			p = p.lerp(MIDDLE + Vector3(0, p.y, 0), 0.06)
		else:
			p = on_wall(rng.randf_range(-PI - 0.2, 0.2), sqrt(rng.randf_range(0.16, 0.98)))
			p = p.lerp(MIDDLE + Vector3(0, p.y, 0), 0.05)
		loose.append(p)
		image.set_pixel(i, 0, Color(p.x, p.y, p.z, rng.randf_range(0.35, 1.0)))
	for n in all.size():
		var dots := _dotted(all[n], roundi(WORMS * 0.86))
		# From left to right in both, so that nobody has far to walk.
		var order := range(WORMS)
		order.sort_custom(func(a: int, b: int) -> bool: return loose[a].x < loose[b].x)
		dots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		for k in WORMS:
			var i: int = order[k]
			var d := k * dots.size() / float(WORMS)
			if k > 0 and floori(d) == floori((k - 1) * dots.size() / float(WORMS)):  # Nobody needs this one. It looks on, dimly.
				image.set_pixel(i, n + 1, Color(loose[i].x, loose[i].y, loose[i].z, 0.10))
				continue
			var spot: Vector2 = dots[floori(d)]
			var p := before_wall(spot.x * 2.6, 3.95 + spot.y * 2.25)
			image.set_pixel(i, n + 1, Color(p.x, p.y, p.z, 0.95))
	return ImageTexture.create_from_image(image)


## Points the same way apart along all the lines.
static func _dotted(lines: Array, count: int) -> Array[Vector2]:
	var total := 0.0
	for line: Array in lines:
		for i in line.size() - 1:
			total += line[i].distance_to(line[i + 1])
	var apart := total / count
	var out: Array[Vector2] = []
	var left := 0.0
	for line: Array in lines:
		left = 0.0
		for i in line.size() - 1:
			var long: float = line[i].distance_to(line[i + 1])
			while left < long:
				out.append(line[i].lerp(line[i + 1], left / long))
				left += apart
			left -= long
	return out
