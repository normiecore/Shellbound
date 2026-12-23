class_name FolkHeads
extends RefCounted
## Faces and hair for the people met ashore: more kinds of nose, brow, beard and hair than the player can choose from, so that
## no two of them could be taken for each other. Drawn round the same middle as HeadModels, whose eyes and mouth they share.

const MIDDLE := HeadModels.MIDDLE
const SILVER := Color("d5d0c8")


## `nose` is how wide, how tall and how far out it is. `lines` are the marks of a life spent smiling, and `wide` the face.
static func face(m: MeshKit, skin: Color, nose: Vector3, wide := 1.0, lines := false, freckles := false, cheek := 1.0, all_round := false) -> void:
	var round_ := 1.0 if all_round else 0.66  # The back of it is under hair.
	m.surf(18 if all_round else 13, 11, func(u: float, v: float) -> Vector3:
		var a := PI * 0.5 + (u - 0.5) * TAU * round_
		var d := Vector3(sin(v * PI) * cos(a), cos(v * PI), sin(v * PI) * sin(a))
		var full := (1.0 + 0.035 * exp(-pow((d.y + 0.25) / 0.35, 2.0)) - 0.05 * smoothstep(-0.55, -1.0, d.y))
		return MIDDLE + Vector3(d.x * 0.315 * full * wide, d.y * 0.30, d.z * 0.29 * full), skin, all_round)
	var rose := skin.lerp(Color("e0503c"), 0.42)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.312 * wide, 1.205, -0.005), Vector3(0.042, 0.062, 0.044), skin, 7, 5)
		m.ball(Vector3(s * 0.19, 1.163, 0.231), Vector3(0.052, 0.032, 0.02) * cheek, rose, 8, 4)
	m.ball(Vector3(0, 1.205 - nose.y * 0.25, 0.280 + nose.z * 0.55), nose, skin.lerp(rose, 0.30), 9, 5)
	if lines:
		var deep := skin.darkened(0.24)
		for s: float in [-1.0, 1.0]:
			for k in 2:  # Beside the eyes.
				m.tube([Vector3(s * 0.178, 1.262 - k * 0.030, 0.241), Vector3(s * 0.214, 1.272 - k * 0.046, 0.215)], [0.0055, 0.0035], deep, 4, 1)
			m.tube([Vector3(s * 0.062, 1.186, 0.281), Vector3(s * 0.083, 1.160, 0.274), Vector3(s * 0.083, 1.130, 0.262)], [0.004, 0.006, 0.004], deep, 4, 2)
	if freckles:
		for s: float in [-1.0, 1.0]:
			for p: Vector2 in [Vector2(0.075, 1.200), Vector2(0.105, 1.180), Vector2(0.138, 1.202), Vector2(0.170, 1.186), Vector2(0.048, 1.222)]:
				m.ball(Vector3(s * p.x, p.y, 0.290 - 0.9 * p.x * p.x), Vector3(0.010, 0.010, 0.005), Color("a8613f"), 4, 2)


## Two brows: how thick, how long, how high they sit, and how much they slope down to the outside.
static func brows(m: MeshKit, color: Color, thick: float, long := 0.080, up := 0.0, slope := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var at := func(k: float) -> Vector3:
			var x: float = 0.115 + (k - 0.5) * long
			var y := 1.340 + up + 0.012 * sin(k * PI) - slope * (k - 0.5)
			return Vector3(s * x, y, 0.290 * sqrt(1.0 - pow((y - 1.24) / 0.30, 2.0) - pow(x / 0.315, 2.0)) + 0.005)
		m.tube([at.call(0.0), at.call(0.5), at.call(1.0)], [thick * 0.65, thick, thick * 0.55], color, 5, 3)


## Eyes, eyes shut, a smile and an open mouth where HeadModels has them, with fewer corners: they have more to wear.
static func eyes(m: MeshKit, color: Color, size := 1.0) -> void:
	var at := HeadModels.EYE
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * at.x, at.y, at.z), Vector3(0.038, 0.054, 0.022) * size, color, 10, 6)
		m.ball(Vector3(s * at.x - 0.012, at.y + 0.022 * size, at.z + 0.020 * size), 0.0135 * size, Color(1.3, 1.3, 1.25), 5, 4)
		m.ball(Vector3(s * at.x + 0.013, at.y - 0.022 * size, at.z + 0.019 * size), 0.0075 * size, Color(1.1, 1.1, 1.1), 4, 3)


static func shut(m: MeshKit) -> void:
	var at := HeadModels.EYE
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * at.x - 0.042, at.y - 0.012, at.z + 0.004), Vector3(s * at.x, at.y + 0.018, at.z + 0.014), Vector3(s * at.x + 0.042, at.y - 0.012, at.z + 0.002)],
				[0.008, 0.012, 0.008], Color("2b2430"), 5, 4)


static func smile(m: MeshKit) -> void:
	m.tube([Vector3(-0.045, 1.155, 0.285), Vector3(0, 1.137, 0.293), Vector3(0.045, 1.155, 0.285)], [0.009, 0.012, 0.009], Color("8f3f38"), 5, 4)


static func mouth(m: MeshKit) -> void:
	m.ball(Vector3(0, 1.142, 0.279), Vector3(0.042, 0.036, 0.018), Color("7a2f30"), 9, 5)
	m.ball(Vector3(0, 1.124, 0.287), Vector3(0.026, 0.015, 0.012), Color("e27d6e"), 6, 4)


# --- Hair ---------------------------------------------------------------------------------------------------------


## A round of hair over the top and the back, open where the face is. `reach` is how far down it comes, 1 being all the way.
static func _crown(m: MeshKit, at: Vector3, radius: Vector3, color: Variant, reach := 0.70, nu := 16, nv := 8, bump := 0.0) -> void:
	var up := Vector3(0, 0.64, -0.77)
	var across := up.cross(Vector3.RIGHT)
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var b := v * PI * reach
		var d := up * cos(b) + (Vector3.RIGHT * cos(u * TAU) + across * sin(u * TAU)) * sin(b)
		return at + d * (radius + Vector3.ONE * bump * (0.35 + sin(d.x * 11.0) * sin(d.y * 11.0 + 1.0) * sin(d.z * 11.0 + 0.6) * 2.0)), color, true)


## Close to the head all over, with a parting swept to one side.
static func short(m: MeshKit, color: Color, sides := true, under_hat := false) -> void:
	_crown(m, Vector3(0, 1.300, -0.058), Vector3(0.340, 0.312, 0.292), color, 0.70, 13 if under_hat else 16, 6 if under_hat else 8)
	for i in 3:
		m.ball(Vector3(-0.15 + i * 0.135, 1.462 - 0.020 * absf(i - 0.7), 0.165 - 0.025 * absf(i - 1)), Vector3(0.115, 0.055, 0.085), color.lightened(0.03 * i), 6 if under_hat else 8, 4 if under_hat else 5)
	if sides:
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.302, 1.285, 0.050), Vector3(0.042, 0.085, 0.060), color, 6, 4)


## To the jaw, with a fringe.
static func bob(m: MeshKit, color: Color, under_hat := false) -> void:
	_crown(m, Vector3(0, 1.300, -0.070), Vector3(0.348, 0.325, 0.295), color, 0.70, 14 if under_hat else 16, 6 if under_hat else 8)
	for i in 5:
		m.ball(Vector3((i - 2) * 0.112, 1.438 - 0.022 * absf(i - 2), 0.215 - 0.030 * absf(i - 2)), Vector3(0.084, 0.066, 0.058), color, 7, 5)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.300, 1.140, 0.0), Vector3(0.088, 0.150, 0.092), color, 8, 6)


## Tight curls standing up all round.
static func curls(m: MeshKit, color: Color, high := 0.0) -> void:
	_crown(m, Vector3(0, 1.335 + high * 0.5, -0.080), Vector3(0.370, 0.320 + high, 0.295), color, 0.72, 22, 11, 0.024)
	for i in 6:
		var a := (i - 2.5) / 2.5
		m.ball(Vector3(a * 0.262, 1.470 - 0.080 * a * a, 0.200 - 0.115 * a * a), 0.075, color, 7, 5)


## What is left round the back, from ear to ear.
static func ring(m: MeshKit, color: Color, fat := 0.085) -> void:
	var path := []
	var thick := []
	for i in 9:
		var a := PI + 0.02 + (PI - 0.04) * i / 8.0
		path.append(Vector3(cos(a) * 0.305, 1.245, sin(a) * 0.265))
		thick.append(fat * (0.75 if i in [0, 8] else 1.0))
	m.tube(path, thick, func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.05 * float(roundi(v * 18.0) % 2)), 8, 12)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.318, 1.255, 0.035), Vector3(0.060, 0.092, 0.070), color, 8, 5)


## Drawn back from the face, for a bun or a tail to be put on.
static func drawn_back(m: MeshKit, color: Color) -> void:
	_crown(m, Vector3(0, 1.310, -0.062), Vector3(0.342, 0.318, 0.292), func(u: float, _v: float, _p: Vector3) -> Color:
		return color.darkened(0.07 * float(roundi(u * 18.0) % 2)), 0.72, 18, 8)


## Two round puffs, tied up high.
static func puffs(m: MeshKit, color: Color, ribbon: Color) -> void:
	_crown(m, Vector3(0, 1.310, -0.062), Vector3(0.342, 0.318, 0.292), color, 0.72, 16, 8)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.285, 1.600, -0.060), 0.150, color, 11, 8, 0.10)
		m.tube([Vector3(s * 0.185, 1.520, -0.055), Vector3(s * 0.215, 1.545, -0.056)], [0.086, 0.086], ribbon, 8, 1)


## A full beard, from ear to ear.
static func beard(m: MeshKit, color: Color) -> void:
	m.ball(Vector3(0, 1.055, 0.165), Vector3(0.225, 0.150, 0.150), color, 13, 8, 0.05)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.225, 1.130, 0.120), Vector3(0.080, 0.115, 0.085), color, 8, 5)


## A moustache: two drops that meet under the nose.
static func moustache(m: MeshKit, color: Color, wide := 0.105, fat := 0.030) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.004, 1.178, 0.292), Vector3(s * wide * 0.5, 1.170, 0.292), Vector3(s * wide, 1.158, 0.262), Vector3(s * wide * 1.22, 1.180, 0.240)],
				[fat * 0.75, fat, fat * 0.7, fat * 0.25], color, 6, 4)
