class_name PearlModels
extends RefCounted
## A place somebody has sat for years, at the edge of the pool inside the Sounding Caves: a stone worn into a seat, a lamp
## made of a shell, a card of music, a comb, and three great shells on stumps in the water, which ring. In the landing's
## own space.

const STONE := Vector3(-2.42, 0.55, -2.62)  ## The foot of the seat.
const HIGH := 0.34  ## Of the seat over its foot.
## The three that ring, low to high: where the hinge of each stands, and how large it is.
const SHELLS := [[Vector3(-2.95, 0.80, -3.95), 0.66], [Vector3(-1.98, 0.70, -4.05), 0.52], [Vector3(-1.22, 0.62, -3.55), 0.40]]
const LAMP := Vector3(-3.02, 0.60, -3.02)
const CREAM := Color("f6e6cf")
const GLAZE := [Color("d98a72"), Color("e9b98c"), Color("a9d3c6")]


## The middle of one of the three, for a finger.
static func middle(i: int) -> Vector3:
	return SHELLS[i][0] + Vector3(0, SHELLS[i][1] * 0.52, 0)


## What never rings. Drawn with the cave's own paint, in which anything that glows is glass.
static func things(m: MeshKit) -> void:
	m.keep_shape = true
	_seat(m)
	for s: Array in SHELLS:  # Stumps, their feet under water, broad enough to stand something on.
		_stand(m, s[0], 0.15 + 0.13 * s[1])
	CaveModels.crystals(m, Vector3(-1.98, 0.56, -2.22), Vector3(0.45, 1, 0.35), 0.26, Color("8877c4"), 6)
	CaveModels.crystals(m, Vector3(-3.45, 0.30, -4.05), Vector3(-0.2, 1, 0.3), 0.40, Color("4fb3ad"), 6)
	_lamp(m)
	_card(m, STONE + Vector3(-0.47, 0.03, 0.36))
	_comb(m, STONE + Vector3(0.27, HIGH + 0.035, 0.12))


## Soft layers, as the rock outside has, with a dip in the top that somebody made by sitting in it.
static func _seat(m: MeshKit) -> void:
	var rows := [[0.98, -0.12], [1.06, 0.04], [1.02, 0.12], [0.93, 0.15], [0.97, 0.20], [0.98, 0.27], [0.90, 0.335], [0.72, 0.352], [0.46, 0.325], [0.22, 0.305], [0.0, 0.30]]
	m.surf(26, rows.size() - 1, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r: Array = rows[roundi(v * (rows.size() - 1))]
		var out: float = r[0] * (1.0 + 0.05 * sin(a * 3.0 + 0.7) + 0.03 * sin(a * 5.0))
		var front := smoothstep(0.2, 1.0, sin(a)) * smoothstep(0.35, 0.85, r[0])  # Worn lowest where the legs go.
		return STONE + Vector3(cos(a) * out * 0.50, r[1] - 0.045 * front * smoothstep(0.2, 0.3, r[1]), sin(a) * out * 0.42),
		func(u: float, v: float, _p: Vector3) -> Color:
			var row := roundi(v * (rows.size() - 1))
			if row >= 6:
				return Color("c9ab98").lerp(Color("f3e5d2"), smoothstep(6.0, 9.0, row))
			return [Color("7b5a58"), Color("a57a6c"), Color("cbab94"), Color("8f6660"), Color("b98f7c"), Color("d2b49c")][row].darkened(0.06 * sin(u * TAU * 4.0)), true)


static func _stand(m: MeshKit, top: Vector3, wide: float) -> void:
	var foot := -0.15
	var high := top.y - foot + 0.03
	var o := top.x * 4.0
	m.surf(11, 9, func(u: float, v: float) -> Vector3:
		var r := wide * (0.74 + 0.75 * pow(1.0 - v, 3.0) + 0.10 * sin(v * 17.0 + o)) * (1.0 + 0.07 * sin(u * TAU * 3.0 + o))
		if v == 1.0:
			r = 0.0
		return Vector3(top.x + cos(u * TAU) * r, foot + high * minf(v * 1.125, 1.0), top.z + sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("957068").lerp(Color("f0e4d0"), 0.25 * float(sin(v * 17.0 + o) > 0.0) + 0.6 * v), true)


## A round shell with its mouth turned to the seat, and a light inside it.
static func _lamp(m: MeshKit) -> void:
	CaveModels._stump(m, LAMP - Vector3(0, 0.10, 0), 0.34, 0.16)
	var at := LAMP + Vector3(0, 0.30, 0)
	var turn := Basis(Vector3.UP, 0.35)
	m.glow = 0.8
	m.surf(30, 7, func(u: float, v: float) -> Vector3:  # One whorl and a bit, wider and wider.
		var a := u * TAU * 1.45
		var thick := 0.030 + 0.075 * u
		var ring := 0.022 + 0.085 * u
		var b := v * TAU
		return at + turn * Vector3(-cos(a) * (ring + cos(b) * thick), sin(a) * (ring + cos(b) * thick) + 0.02, sin(b) * thick * 1.05),
		func(u: float, v: float, _p: Vector3) -> Color:
			var stripe := smoothstep(0.2, 0.7, sin(u * 46.0)) * smoothstep(0.35, 0.6, absf(v - 0.5) * 2.0) * smoothstep(0.98, 0.85, u)
			return Color("ffd9a0").lerp(Color("c9744c"), 0.65 * stripe).lerp(Color("fff3cf"), smoothstep(0.86, 1.0, u)), false, false)
	var end := TAU * 1.45
	m.ball(at + turn * Vector3(-cos(end) * 0.107, sin(end) * 0.107 + 0.02, 0), Vector3(0.088, 0.070, 0.088), Color("fff6d8"), 10, 7)
	m.glow = 0.0


## Folded once and stood up. Three dots on it: low, high, middle.
static func _card(m: MeshKit, at: Vector3) -> void:
	var turn := Basis(Vector3.UP, -0.25)
	var paper := Color("f4e8d0")
	for s: float in [-1.0, 1.0]:
		var side := turn * Basis(Vector3.UP, s * 0.42)
		var hinge := at + Vector3(0, 0.0, 0.0)
		var a := hinge
		var b := hinge + side * Vector3(s * 0.15, 0, 0.02)
		m.quad(a, b, b + Vector3(0, 0.21, -0.03), a + Vector3(0, 0.21, -0.03), paper if s > 0.0 else paper.darkened(0.07), at + turn * Vector3(0, 0.1, -1))
		for i in 3:
			var y := 0.06 + 0.045 * i
			var out := side * Vector3(0, 0, 0.005)
			m.stick(a.lerp(b, 0.12) + Vector3(0, y, -0.03 * y / 0.21) + out, a.lerp(b, 0.90) + Vector3(0, y, -0.03 * y / 0.21) + out, 0.0022, Color("8a5a86"), 3)
			if s > 0.0:
				var up: float = [0.06, 0.15, 0.105][i]
				m.ball(a.lerp(b, 0.25 + 0.26 * i) + Vector3(0, up, -0.03 * up / 0.21) + out * 1.6, Vector3(0.017, 0.014, 0.008), Color("7a3f5e"), 7, 4)


static func _comb(m: MeshKit, at: Vector3) -> void:
	var turn := Basis.from_euler(Vector3(0, 0.7, 0.06))
	m.tube([at + turn * Vector3(-0.07, 0, -0.005), at + turn * Vector3(0, 0, -0.022), at + turn * Vector3(0.07, 0, -0.005)], [0.011, 0.014, 0.011], Color("e6a8a0"), 6, 5)
	for i in 7:
		var x := -0.06 + 0.02 * i
		m.stick(at + turn * Vector3(x, 0, -0.015), at + turn * Vector3(x, -0.004, 0.048), 0.0045, Color("f0c2b6"), 4)


## The three that ring, in one drawing: fans with a hinge below, open to whoever stands before them.
static func shells(m: MeshKit) -> void:
	m.keep_shape = true
	for i in 3:
		_fan(m, SHELLS[i][0], SHELLS[i][1], GLAZE[i], 9 - i, 0.10 - 0.16 * i)


static func _fan(m: MeshKit, at: Vector3, size: float, glaze: Color, ribs: int, yaw: float) -> void:
	var turn := Basis.from_euler(Vector3(-0.16, yaw, 0))
	var half := 1.12
	for back in [false, true]:
		m.surf(ribs * 4, 9, func(u: float, v: float) -> Vector3:
			var a := (u * 2.0 - 1.0) * half * (1.0 - 0.15 * (1.0 - v))
			var rib := cos(u * TAU * ribs)  # The ribs come out at the edge as scallops.
			var far := size * (0.05 + 0.95 * sin(v * PI * 0.5)) * (1.0 - 0.13 * pow(absf(u * 2.0 - 1.0), 3.0) + 0.035 * rib * smoothstep(0.55, 1.0, v))
			var deep := size * (0.30 * pow(v, 1.7) - 0.20 + 0.020 * rib * smoothstep(0.1, 0.5, v)) + size * 0.10 * pow(absf(u * 2.0 - 1.0), 2.0)
			if back:
				deep -= size * 0.055 * (1.0 - pow(v, 6.0))
			return at + turn * Vector3(sin(a) * far, cos(a) * far - 0.01, deep),
			func(u: float, v: float, _p: Vector3) -> Color:
				var rib := 0.5 + 0.5 * cos(u * TAU * ribs)
				var c := glaze.darkened(0.12).lerp(CREAM, 0.55 * rib + 0.10)
				for ring: float in [0.45, 0.66, 0.82]:  # Years of growing.
					c = c.lerp(glaze.darkened(0.22), 0.55 * smoothstep(0.07, 0.02, absf(v - ring)))
				c = c.lerp(CREAM.lightened(0.3), smoothstep(0.93, 1.0, v))
				return c if not back else c.darkened(0.25), false, not back)
	for s: float in [-1.0, 1.0]:  # The hinge.
		m.ball(at + turn * Vector3(s * size * 0.10, 0.005, -size * 0.19), Vector3(size * 0.13, size * 0.055, size * 0.055), glaze.darkened(0.15), 8, 5)
	m.ball(at + turn * Vector3(0, 0.0, -size * 0.15), Vector3(size * 0.10, size * 0.075, size * 0.085), CREAM, 8, 5)
