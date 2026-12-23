extends RefCounted
## A short-beaked echidna: a low dome of cream spines with dark tips over brown fur, a bare beak like a pencil, front feet like
## spades and hind feet that point backwards. The Tasmanian race has fur that nearly hides its spines.

const KINDS := [
	{"id": "honey", "name": "Honey", "fur": "877159", "face": "9f8a6f", "beak": "4a4346", "spine": "eadcb8", "tip": "3a2b28", "rows": 10, "long": 0.058, "thick": 0.0082, "dark": 0.60},
	{"id": "tasmanian", "name": "Tasmanian, long-furred", "fur": "5c493c", "face": "6b5647", "beak": "3a3437", "spine": "e6d8b8", "tip": "cbb68e", "rows": 7, "long": 0.044, "thick": 0.0074, "dark": 0.85},
	{"id": "pale", "name": "Kangaroo Island, pale", "fur": "c4b294", "face": "cfc0a6", "beak": "6d6262", "spine": "f4ecd8", "tip": "b89c74", "rows": 10, "long": 0.068, "thick": 0.0066, "dark": 0.75},
	{"id": "sooty", "name": "Sooty", "fur": "2c282d", "face": "3a353a", "beak": "28252b", "spine": "dfc384", "tip": "1f1b20", "rows": 10, "long": 0.056, "thick": 0.0086, "dark": 0.48},
]
const ABOUT := {"size": 0.40, "coat": "fur", "speed": 0.32, "stride": 0.17, "gait": "walk", "reach": 0.3}
const BACK := [Vector3(0, 0.070, -0.105), Vector3(0, 0.077, -0.045), Vector3(0, 0.077, 0.025), Vector3(0, 0.075, 0.085)]
const ROUND := [Vector3(0.080, 0.066, 0.052), Vector3(0.108, 0.088, 0.062), Vector3(0.100, 0.082, 0.060), Vector3(0.062, 0.054, 0.048)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var fur := Color(k.fur)
	var face := Color(k.face)
	var beak := Color(k.beak)
	var furry: bool = k.id == "tasmanian"
	var m := a.kit
	a.joint("body", Vector3(0, 0.070, -0.010))
	a.loft(BACK, ROUND, func(u: float, v: float, _p: Vector3) -> Color:
		return fur.lerp(face, 0.6 * smoothstep(-0.2, -0.8, Figure.up_of(u))).darkened(0.12 * sin(u * 60.0 + v * 9.0) * sin(v * 40.0)), 14, 9)
	_spines(a, k, furry)
	# Head: a small furred cone that runs straight into the beak.
	a.joint("head", Vector3(0, 0.079, 0.085), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.079, 0.080), Vector3(0, 0.079, 0.122), Vector3(0, 0.069, 0.158), Vector3(0, 0.059, 0.200), Vector3(0, 0.053, 0.236)],
			[Vector2(0.050, 0.046), Vector3(0.042, 0.036, 0.036), Vector3(0.020, 0.017, 0.019), Vector2(0.0110, 0.0100), Vector2(0.0085, 0.0075)],
			func(_u: float, v: float, _p: Vector3) -> Color: return face.lerp(beak, smoothstep(0.44, 0.56, v)), 12, 11)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.0042, 0.0595, 0.241), Vector3(0.0022, 0.0018, 0.0022), beak.darkened(0.6), 4, 3)
		m.ball(Vector3(s * 0.046, 0.085, 0.104), Vector3(0.004, 0.010, 0.006), fur.darkened(0.45), 5, 4)
	m.glow = 0.0
	a.eyes(Vector3(0.0325, 0.091, 0.137), 0.0098, null, Vector3(0.78, 0.22, 0.58))
	# Feet turned out: spades in front, and behind a foot that points backwards with one long claw for scratching.
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := 0.056 if front else -0.074
		var toe := Vector3(s * 0.50, 0, 0.86) if front else Vector3(s * 0.62, 0, -0.78)
		var foot := Vector3(s * 0.098, 0.015, z + (0.012 if front else -0.012))
		a.joint(leg, Vector3(s * 0.070, 0.054, z), "body")
		a.loft([Vector3(s * 0.058, 0.058, z), Vector3(s * 0.090, 0.034, z), foot + toe * 0.012], [0.034, 0.028, Vector2(0.023, 0.014)], fur.lerp(face, 0.4), 7, 5, Vector3.RIGHT, 0.6)
		for i in 3:
			var across := Vector3(toe.z, 0, -toe.x) * (i - 1)
			var from := foot + toe * 0.022 + across * 0.013
			var long := 0.030 if front else (0.040 if (i == 0) == (s > 0.0) else 0.022)
			var d := (toe + across * 0.22).normalized()
			_cone(a, from + Vector3(0, -0.002, 0), from + d * long + Vector3(0, -0.009, 0), 0.0068, beak.lerp(Color("a89a88"), 0.45), beak.lerp(Color("a89a88"), 0.7), 0.6)


## Rows of spines laid back over the dome, each row between the ones of the row before.
static func _spines(a: Animal, k: Dictionary, furry: bool) -> void:
	var rows: int = k.rows
	var spine := Color(k.spine)
	for i in rows:
		var v := i / (rows - 1.0)
		var at := _place(v)
		var c: Vector3 = at[0]
		var r: Vector3 = at[1]
		var count := roundi(lerpf(6.0, 13.5, sin(PI * lerpf(0.10, 0.82, v))))
		for j in count:
			var x := (j + fposmod(i * 0.618 + 0.1, 1.0)) / count * 2.0 - 1.0
			var turn := x * 1.82 + 0.07 * a.kit.rng.randf_range(-1, 1)
			var n := Vector3(sin(turn), cos(turn), 0)
			var root := c + Vector3(n.x * r.x, n.y * (r.y if n.y > 0.0 else r.z), 0)
			# Flat along the flanks, and spread like a fan over the rump.
			var d := (n * lerpf(0.80, 0.62, v) + Vector3(0, 0.14, lerpf(-1.15, -0.62, v)) + Vector3(0.10 * a.kit.rng.randf_range(-1, 1), 0, 0)).normalized()
			var long: float = float(k.long) * a.kit.rng.randf_range(0.86, 1.12) * lerpf(1.0, 0.72, smoothstep(0.75, 1.0, v))
			_cone(a, root - d * 0.012, root + d * long, k.thick, a.kit.vary(spine, 0.05), Color(k.tip), k.dark)
			if furry:  # Tufts of long fur stand between them.
				var turn2 := turn + 1.72 / count
				var n2 := Vector3(sin(turn2), cos(turn2), 0)
				a.kit.glow = Figure.FACE
				for h in 2:
					var c2: Array = _place(minf(v + h * 0.075, 1.0))
					var root2: Vector3 = c2[0] + Vector3(n2.x * c2[1].x, n2.y * (c2[1].y if n2.y > 0.0 else c2[1].z), 0)
					var d2 := (n2 * 0.42 + Vector3(0, 0, -1.0)).normalized()
					_cone(a, root2 - d2 * 0.020, root2 + d2 * 0.042, 0.021, a.kit.vary(Color(k.fur), 0.10), Color(k.fur).lightened(0.12), 0.0)
				a.kit.glow = 0.0
	# The rump, where they stand out all ways like the petals of a daisy.
	var c: Vector3 = BACK[0]
	var r: Vector3 = ROUND[0]
	for ring in (1 if furry else 2):
		var count := 9 if ring == 0 else 5
		for j in count:
			var turn := ((j + 0.5) / count * 2.0 - 1.0) * (1.9 if ring == 0 else 1.7)
			var out := 0.80 if ring == 0 else 0.38
			var n := Vector3(sin(turn), cos(turn), 0)
			var root := c + Vector3(n.x * r.x, n.y * (r.y if n.y > 0.0 else r.z), 0) * out + Vector3(0, 0, -0.058 * sqrt(1.0 - out * out))
			var d := (n * 0.72 * out + Vector3(0, 0.08, -0.80)).normalized()
			_cone(a, root - d * 0.012, root + d * float(k.long) * a.kit.rng.randf_range(0.62, 0.78), k.thick, a.kit.vary(spine, 0.05), Color(k.tip), k.dark)


static func _place(v: float) -> Array:
	var x := clampf(v, 0.0, 1.0) * (BACK.size() - 1)
	var i := mini(int(x), BACK.size() - 2)
	return [(BACK[i] as Vector3).lerp(BACK[i + 1], x - i), (ROUND[i] as Vector3).lerp(ROUND[i + 1], x - i)]


## A three-sided spike. `dark` is where its tip colour begins, or 0 for one that shades evenly.
static func _cone(a: Animal, from: Vector3, to: Vector3, thick: float, color: Color, tip: Color, dark: float) -> void:
	var d := (to - from).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var n := s.cross(d)
	var rows := 2 if dark > 0.0 else 1
	a.kit.surf(3, rows, func(u: float, v: float) -> Vector3:
		var t := v if rows == 1 or v != 0.5 else dark
		var r := thick * (1.0 - t) if rows == 1 else thick * (1.0 if v == 0.0 else (0.62 if v == 0.5 else 0.0))
		return from.lerp(to, t) + (s * cos(u * TAU + 0.52) + n * sin(u * TAU + 0.52)) * r,
			func(_u: float, v: float, _p: Vector3) -> Color: return color if v == 0.0 else (tip if v == 1.0 else color.lerp(tip, 0.22)), true)


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "run":  # A slow roll from side to side, nose swinging low.
			a.usual(what, t)
			var k := a.way / ABOUT.stride * TAU
			a.slide("all", Vector3(0.004 * sin(k), 0, 0))
			a.tilt("body", Vector3(0.02, 0.06 * sin(k), 0.10 * sin(k)))
			a.tilt("head", Vector3(0.12, -0.10 * sin(k), -0.07 * sin(k)))
		"habit":  # Beak into the ground, and noses along; now and then a push with the front feet.
			a.breathe("body", 0.015, 0.5)
			var push := maxf(0.0, sin(t * 2.6))
			var beat := t / 1.7
			var n := floorf(beat)
			var side := lerpf(a.chance(n), a.chance(n + 1.0), smoothstep(0.0, 0.3, beat - n))
			a.tilt("body", Vector3(0.13 + 0.03 * push, 0.10 * side, 0))
			a.slide("body", Vector3(0, 0.004, 0.012 * push))
			a.tilt("head", Vector3(0.26 + 0.10 * push, 0.34 * side, 0))
			for leg: String in ["leg_fl", "leg_fr"]:
				a.tilt(leg, Vector3(-0.13, 0, 0))
			var dig := Animal.during(fposmod(t, 5.2), 2.8, 4.6, 0.3)
			a.tilt("leg_fl", Vector3(0.35 * sin(t * 9.0) * dig, 0, 0))
			a.tilt("leg_fr", Vector3(-0.35 * sin(t * 9.0) * dig, 0, 0))
		"gentle":  # Tucks into a ball, thinks about it, and puts its nose out again.
			var k := Animal.during(t, 0.0, 2.3, 0.7)
			var out := Animal.during(t, 2.3, 3.7, 0.5)
			_ball(a, k)
			a.breathe("body", 0.02, 0.5)
			a.tilt("head", Vector3(-0.30 * out + 0.05 * out * sin(t * 15.0), 0, 0))
			a.watch("head", 0.0)
		"sleep":
			a.shut = true
			_ball(a, 0.85)
			a.breathe("body", 0.025, 0.2)
		_:
			a.breathe()
			a.glance("head", 0.45, 2.8, 0.10)
			a.watch("head", 0.5 if what == "wary" else 0.4 * a.ease_, 0.6)


## Head and feet drawn in under the dome.
static func _ball(a: Animal, k: float) -> void:
	a.slide("body", Vector3(0, -0.020 * k, 0))
	a.tilt("body", Vector3(0.30 * k, 0, 0))
	a.swell("body", Vector3(1.0 + 0.02 * k, 1.0 + 0.10 * k, 1.0 - 0.10 * k))
	a.slide("head", Vector3(0, -0.020, -0.060) * k)
	a.tilt("head", Vector3(1.0 * k, 0, 0))
	a.swell("head", Vector3.ONE * lerpf(1.0, 0.62, k))
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		a.swell(leg, Vector3.ONE * lerpf(1.0, 0.40, k))
		a.slide(leg, Vector3(0.030 if leg.ends_with("l") else -0.030, -0.012 if leg[4] == "b" else 0.004, 0) * k)
