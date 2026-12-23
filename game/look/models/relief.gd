class_name Relief
extends RefCounted
## Low raised shapes, like icing on a cake or patches sewn on a flag: blobs and strokes laid on a surface, and the small
## pictures made of them. Everything is laid down flat and looking up, and `place`, which takes (x, y, how high above the
## surface), says where that is. facing() lays it on something upright.

const PICTURES := ["teacup", "crab", "sun", "fish", "heart", "moon", "star", "whale"]


## Sets the kit up so that what is laid flat stands upright, facing `turn` round from +z, with (0, 0) at `at`.
static func facing(m: MeshKit, at: Vector3, turn := 0.0, lean := 0.0) -> void:
	m.xf = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI * 0.5 - lean), at)


## The plain way of laying things down, `size` metres to a unit.
static func flat(size := 1.0) -> Callable:
	return func(x: float, y: float, high: float) -> Vector3: return Vector3(x * size, high, -y * size)


static func arc(middle: Vector2, radius: Variant, from: float, to: float, count: int) -> Array:
	var r: Vector2 = radius if radius is Vector2 else Vector2.ONE * float(radius)
	return range(count + 1).map(func(i: int) -> Vector2: return middle + Vector2.from_angle(deg_to_rad(lerpf(from, to, float(i) / count))) * r)


## A raised patch inside `outline`, which must show all of itself from `middle`.
static func blob(m: MeshKit, outline: Array, lift: float, color: Color, place: Callable, middle := Vector2.ZERO, base := 0.0, sways: Variant = null) -> void:
	var n := outline.size()
	var rows := [[1.0, 0.0], [0.90, 0.85], [0.0, 1.0]]
	var spot := func(u: float, v: float) -> Vector2: return middle + ((outline[roundi(u * n) % n] as Vector2) - middle) * float(rows[roundi(v * 2)][0])
	m.surf(n, 2, func(u: float, v: float) -> Vector3:
		var p: Vector2 = spot.call(u, v)
		return place.call(p.x, p.y, base + lift * float(rows[roundi(v * 2)][1])), color, true, false,
		null if sways == null else func(u: float, v: float) -> float: return sways.call(spot.call(u, v).x))


static func disc(m: MeshKit, middle: Vector2, radius: Variant, lift: float, color: Color, place: Callable, base := 0.0, sways: Variant = null, sides := 14) -> void:
	blob(m, arc(middle, radius, 0.0, 360.0, sides).slice(0, -1), lift, color, place, middle, base, sways)


## A raised line with round ends. `wide` is half its width: one number, or one for each point.
static func stroke(m: MeshKit, path: Array, wide: Variant, lift: float, color: Color, place: Callable, base := 0.0, sways: Variant = null) -> void:
	var rows := []  # [where, which way is across, half width, how high]
	for i in path.size():
		var along: Vector2 = ((path[mini(i + 1, path.size() - 1)] as Vector2) - path[maxi(i - 1, 0)]).normalized()
		var half: float = wide if wide is float else wide[i]
		var across := Vector2(-along.y, along.x)
		if i == 0:
			rows.append([path[i] - along * half, across, half * 0.12, 0.0])
			if half > lift * 1.6:  # Wide enough for the end to be seen to be round.
				rows.append([path[i] - along * half * 0.66, across, half * 0.75, 0.8])
		rows.append([path[i], across, half, 1.0])
		if i == path.size() - 1:
			if half > lift * 1.6:
				rows.append([path[i] + along * half * 0.66, across, half * 0.75, 0.8])
			rows.append([path[i] + along * half, across, half * 0.12, 0.0])
	var n := rows.size() - 1
	var side := [[-1.0, 0.0], [-0.62, 1.0], [0.62, 1.0], [1.0, 0.0]]
	var spot := func(u: float, v: float) -> Vector2:
		var row: Array = rows[roundi(v * n)]
		return row[0] + row[1] * row[2] * float(side[roundi(u * 3)][0])
	m.surf(3, n, func(u: float, v: float) -> Vector3:
		var p: Vector2 = spot.call(u, v)
		return place.call(p.x, p.y, base + lift * float(side[roundi(u * 3)][1]) * float(rows[roundi(v * n)][3])), color, false, false,
		null if sways == null else func(u: float, v: float) -> float: return sways.call(spot.call(u, v).x))


## A thick board with soft edges and round corners, standing up and facing +z. `square` is 2 for an oval, 6 for a board.
static func slab(m: MeshKit, at: Vector3, size: Vector3, color: Variant, square := 6.0, sides := 28) -> void:
	var rows := [[0.0, -1.0], [0.92, -1.0], [1.0, -0.55], [1.0, 0.55], [0.95, 1.0], [0.0, 1.0]]
	m.surf(sides, rows.size() - 1, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / square)  # More of its points go where it is round.
		var y := signf(sin(a)) * pow(absf(sin(a)), 2.0 / square)
		var row: Array = rows[roundi(v * (rows.size() - 1))]
		return at + Vector3(x * row[0] * size.x * 0.5, y * row[0] * size.y * 0.5, row[1] * size.z * 0.5), color, true)


## One of PICTURES on its own round patch, one unit in radius.
static func picture(m: MeshKit, which: String, lift: float, place: Callable, sways: Variant = null) -> void:
	var cream := Color("fbf0d8")
	var coral := Color("d9573f")
	var blue := Color("2f6f96")
	var night := Color("2c3566")
	var gold := Color("f0b63f")
	var ink := Color("3a3040")
	var back: Color = {"sun": Color("8fc7cf"), "moon": night, "star": coral, "fish": Color("bfe0dc"), "whale": Color("f3d9a0")}.get(which, cream)
	disc(m, Vector2.ZERO, 1.0, lift * 0.4, back, place, 0.0, sways, 20)
	var on := lift * 0.4
	var put := func(outline: Array, color: Color, middle := Vector2.ZERO, over := 0.0) -> void: blob(m, outline, lift, color, place, middle, on + over * lift, sways)
	var line := func(path: Array, wide: Variant, color: Color, over := 0.0) -> void: stroke(m, path, wide, lift, color, place, on + over * lift, sways)
	match which:
		"teacup":
			line.call(arc(Vector2(0.44, 0.02), Vector2(0.24, 0.22), 100, -110, 7), 0.075, blue)
			put.call([Vector2(-0.56, 0.30), Vector2(0.50, 0.30), Vector2(0.49, 0.02), Vector2(0.38, -0.24), Vector2(0.18, -0.42), Vector2(-0.24, -0.42), Vector2(-0.44, -0.24), Vector2(-0.55, 0.02)], blue, Vector2(-0.03, -0.05))
			line.call([Vector2(-0.40, 0.06), Vector2(0.34, 0.06)], 0.055, cream, 0.6)
			line.call([Vector2(-0.52, -0.54), Vector2(0.46, -0.54)], 0.085, coral)
			for x: float in [-0.22, 0.16]:
				line.call([Vector2(x, 0.46), Vector2(x + 0.07, 0.55), Vector2(x - 0.02, 0.66), Vector2(x + 0.05, 0.77)], 0.045, Color("b9a68c"))
		"crab":
			for s: float in [-1.0, 1.0]:
				for i in 3:
					line.call([Vector2(s * 0.38, -0.10 - i * 0.12), Vector2(s * (0.78 - i * 0.13), -0.24 - i * 0.20)], [0.075, 0.035], coral.darkened(0.14))
				line.call([Vector2(s * 0.40, 0.10), Vector2(s * 0.60, 0.40)], 0.075, coral)
				line.call(arc(Vector2(s * 0.52, 0.56), 0.15, 90 - s * 60, 90 + s * 215, 5), [0.05, 0.10, 0.12, 0.12, 0.10, 0.04], coral)
				line.call([Vector2(s * 0.16, 0.16), Vector2(s * 0.18, 0.40)], 0.05, coral)
				disc(m, Vector2(s * 0.18, 0.46), 0.115, lift, cream.lightened(0.5), place, on + lift * 0.5, sways, 8)
				disc(m, Vector2(s * 0.16, 0.45), 0.055, lift, ink, place, on + lift * 0.9, sways, 6)
			disc(m, Vector2(0, -0.10), Vector2(0.50, 0.37), lift * 1.4, coral, place, on, sways, 14)
			line.call(arc(Vector2(0, -0.10), Vector2(0.16, 0.12), 210, 330, 3), 0.03, ink, 0.9)
		"sun":
			for i in 10:
				var way := Vector2.from_angle(i * TAU / 10.0 + 0.16)
				line.call([way * 0.58, way * 0.80], [0.085, 0.05], gold)
			disc(m, Vector2.ZERO, 0.46, lift * 1.5, gold.lightened(0.12), place, on, sways, 18)
		"fish":
			put.call([Vector2(0.36, 0.0), Vector2(0.62, 0.30), Vector2(0.80, 0.36), Vector2(0.72, 0.0), Vector2(0.80, -0.36), Vector2(0.62, -0.30)], coral, Vector2(0.60, 0.0))
			put.call([Vector2(-0.18, 0.28), Vector2(0.02, 0.56), Vector2(0.26, 0.50), Vector2(0.24, 0.20)], coral, Vector2(0.08, 0.32))
			disc(m, Vector2(-0.12, 0.0), Vector2(0.60, 0.36), lift * 1.4, Color("ef8a3a"), place, on, sways, 18)
			for x: float in [-0.06, 0.18]:
				line.call(arc(Vector2(x - 0.16, 0.0), Vector2(0.18, 0.25), 62, -62, 5), 0.045, cream, 0.75)
			disc(m, Vector2(-0.46, 0.08), 0.085, lift, ink, place, on + lift * 0.8, sways, 8)
		"heart":
			put.call(range(20).map(func(i: int) -> Vector2:
				var a := i * TAU / 20.0
				return Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 1.5) * 0.040), coral, Vector2(0, 0.0))
		"moon":
			line.call(arc(Vector2(0.10, 0.0), 0.46, 70, 290, 12), range(13).map(func(i: int) -> float: return 0.02 + 0.19 * sin(i / 12.0 * PI)), gold.lightened(0.25))
			for p: Vector3 in [Vector3(0.36, 0.22, 0.09), Vector3(0.52, -0.18, 0.06), Vector3(0.12, -0.04, 0.05)]:
				disc(m, Vector2(p.x, p.y), p.z, lift, cream, place, on, sways, 7)
		"star":
			put.call(range(10).map(func(i: int) -> Vector2: return Vector2.from_angle(PI * 0.5 + i * TAU / 10.0) * (0.72 if i % 2 == 0 else 0.36)), cream)
		"whale":
			line.call([Vector2(0.36, -0.12), Vector2(0.62, 0.06), Vector2(0.66, 0.30)], [0.20, 0.11, 0.07], blue)
			for s: float in [-1.0, 1.0]:
				line.call([Vector2(0.66, 0.32), Vector2(0.66 + s * 0.16, 0.46)], [0.07, 0.05], blue)
			put.call([Vector2(-0.70, 0.02), Vector2(-0.60, 0.22), Vector2(-0.36, 0.33), Vector2(0.0, 0.30), Vector2(0.34, 0.12), Vector2(0.54, -0.06), Vector2(0.40, -0.28), Vector2(0.06, -0.42), Vector2(-0.36, -0.42), Vector2(-0.62, -0.26)], blue, Vector2(-0.12, -0.06))
			line.call([Vector2(-0.56, -0.20), Vector2(-0.30, -0.30), Vector2(0.02, -0.30)], 0.055, cream, 0.75)
			disc(m, Vector2(-0.44, 0.03), 0.055, lift, ink, place, on + lift * 0.8, sways, 7)
			for s: float in [-1.0, 1.0]:
				line.call([Vector2(-0.30, 0.42), Vector2(-0.30 + s * 0.06, 0.62), Vector2(-0.30 + s * 0.20, 0.66)], 0.045, Color("6fb0c0"))
