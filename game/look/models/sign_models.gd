class_name SignModels
extends RefCounted
## The small things that stand on the round buttons round the edge of the screen, one for each kind of idea (core/idea_kinds.gd).
## Made like everything else in the game and painted by look/thumbs.gd. They are seen at about 34 points across, so each is one
## plump shape with a clear outline, and any two can be told apart in grey.

const KINDS := ["go", "find", "meet", "make", "grow", "cook", "animal", "crab", "try", "wait"]
const CREAM := Color("fdf0d6")
const BRASS := Color("e0a94e")
const CORAL := Color("d9694a")
const WOOD := Color("a9744a")
const DARK := Color("7a4a30")
const LEAF := Color("7fb04e")


## [mesh, how wide the picture of it is, how high it stands], as look/thumbs.gd wants them.
static func job(kind: String) -> Array:
	var m := MeshKit.new(3)
	match kind:
		"go": _signpost(m)
		"find": _glass(m)
		"meet": _somebody(m)
		"grow": _seedling(m)
		"cook": _pot(m)
		"animal": _paw(m)
		"crab": _crab(m)
		"try": _bulb(m)
		"wait": _sand(m)
		"mind": _notes(m)
		"build": _trowel(m)
	return [[m.mesh()], 0.86, 0.80]


## A post with a board that points along the shore.
static func _signpost(m: MeshKit) -> void:
	m.tube([Vector3(0, -0.05, 0), Vector3(0, 0.74, 0)], [0.065, 0.055], WOOD, 10, 2)
	m.ball(Vector3(0, -0.04, 0), Vector3(0.24, 0.09, 0.18), Color("e9cf96"), 14, 6)
	for board: Array in [[0.52, 1.0, CREAM], [0.25, -1.0, Color("f0a078")]]:
		var y: float = board[0]
		var s: float = board[1]
		m.box(Vector3(s * 0.03, y, 0.09), Vector3(0.46, 0.20, 0.07), board[2])
		m.box(Vector3(s * 0.26, y, 0.09), Vector3(0.142, 0.142, 0.068), board[2], Vector3(0, 0, PI * 0.25))


## A looking glass.
static func _glass(m: MeshKit) -> void:
	var c := Vector3(-0.07, 0.45, 0)
	m.ball(c, Vector3(0.21, 0.21, 0.035), Color("cfe9ea"), 20, 8)
	m.stick(c + Vector3(-0.10, 0.02, 0.045), c + Vector3(0.0, 0.12, 0.045), 0.022, Color.WHITE, 6)
	var ring := []
	var thick := []
	for i in 19:
		var a := i * TAU / 16.0
		ring.append(c + Vector3(cos(a), sin(a), 0) * 0.235)
		thick.append(0.052 if i in range(1, 18) else 0.046)
	m.tube(ring, thick, BRASS, 9, 36)
	m.tube([c + Vector3(0.18, -0.20, 0), c + Vector3(0.36, -0.42, 0)], [0.060, 0.075], CORAL, 10, 2)


## Somebody in a sun hat.
static func _somebody(m: MeshKit) -> void:
	m.tube([Vector3(0, -0.06, 0), Vector3(0, 0.10, 0), Vector3(0, 0.26, 0)], [0.27, 0.24, 0.12], CORAL, 16, 6)
	m.ball(Vector3(0, 0.38, 0), Vector3(0.175, 0.165, 0.165), Color("e0a77f"), 16, 10)
	m.ball(Vector3(0, 0.48, 0), Vector3(0.31, 0.040, 0.31), Color("f3cf72"), 20, 6)
	m.ball(Vector3(0, 0.53, 0), Vector3(0.185, 0.145, 0.185), Color("f3cf72"), 18, 8)
	m.tube([Vector3(0, 0.505, 0), Vector3(0, 0.545, 0)], [0.192, 0.186], Color("3f8790"), 18, 1)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.075 + s * 0.055, 0.375, 0.150), 0.022, Color("2b2430"), 7, 5)


## Two leaves in a clay pot.
static func _seedling(m: MeshKit) -> void:
	m.tube([Vector3(0, -0.06, 0), Vector3(0, 0.20, 0)], [0.15, 0.215], Color("c9704a"), 18, 3)
	m.tube([Vector3(0, 0.18, 0), Vector3(0, 0.27, 0)], [0.245, 0.250], Color("dd8a60"), 18, 1)
	m.ball(Vector3(0, 0.27, 0), Vector3(0.205, 0.035, 0.205), Color("5b3d2c"), 14, 5)
	m.tube([Vector3(0, 0.26, 0), Vector3(0.01, 0.40, 0), Vector3(0, 0.52, 0)], [0.034, 0.030, 0.026], Color("5f9d4c"), 8, 5)
	m.ball(Vector3(-0.19, 0.55, 0), Vector3(0.20, 0.090, 0.06), LEAF, 14, 8)
	m.ball(Vector3(0.17, 0.66, 0), Vector3(0.20, 0.100, 0.06), Color("a5cd63"), 14, 8)


## A copper pot with something hot in it.
static func _pot(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.17, 0), Vector3(0.32, 0.24, 0.30), Color("cf7f4e"), 20, 12)
	m.tube([Vector3(0, 0.29, 0), Vector3(0, 0.36, 0)], [0.325, 0.325], Color("ecab72"), 20, 1)
	m.ball(Vector3(0, 0.36, 0), Vector3(0.275, 0.035, 0.275), Color("f3cf72"), 18, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.30, 0.30, 0), Vector3(s * 0.42, 0.28, 0), Vector3(s * 0.40, 0.17, 0), Vector3(s * 0.29, 0.15, 0)], [0.034, 0.036, 0.036, 0.034], DARK, 8, 9)
	for x: float in [-0.10, 0.10]:
		m.tube([Vector3(x, 0.47, 0), Vector3(x + 0.06, 0.57, 0), Vector3(x - 0.04, 0.67, 0), Vector3(x + 0.03, 0.79, 0)], [0.030, 0.042, 0.038, 0.016], CREAM, 8, 12)


## A paw, pressed in clay.
static func _paw(m: MeshKit) -> void:
	var clay := Color("ffd9a0")
	m.ball(Vector3(0, 0.19, 0), Vector3(0.260, 0.210, 0.09), clay, 18, 10)
	for toe: Array in [[-0.32, 0.41, 0.095, 0.120], [-0.12, 0.60, 0.100, 0.130], [0.12, 0.60, 0.100, 0.130], [0.32, 0.41, 0.095, 0.120]]:
		m.ball(Vector3(toe[0], toe[1], 0), Vector3(toe[2], toe[3], 0.07), clay, 14, 8)


## A small hermit crab in a banded shell.
static func _crab(m: MeshKit) -> void:
	var red := Color("e2693f")
	m.ball(Vector3(-0.09, 0.36, -0.10), Vector3(0.27, 0.28, 0.24), func(_u: float, v: float, _p: Vector3) -> Color:
		return CREAM if fposmod(v * 4.0, 1.0) < 0.55 else CORAL.darkened(0.15), 20, 24)
	m.ball(Vector3(0.05, 0.13, 0.12), Vector3(0.25, 0.14, 0.17), red, 16, 8)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.05 + s * 0.27, 0.05, 0.25), Vector3(0.115, 0.095, 0.10), red.lightened(0.12), 12, 7)
		m.tube([Vector3(0.05 + s * 0.09, 0.20, 0.20), Vector3(0.05 + s * 0.11, 0.38, 0.24)], [0.030, 0.026], red, 8, 2)
		m.ball(Vector3(0.05 + s * 0.11, 0.41, 0.25), 0.070, CREAM, 12, 8)
		m.ball(Vector3(0.075 + s * 0.11, 0.415, 0.305), 0.036, Color("2b2430"), 8, 6)


## A light that has just gone on.
static func _bulb(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.47, 0), Vector3(0.245, 0.250, 0.235), Color("ffdc7a"), 20, 12)
	m.tube([Vector3(0, 0.32, 0), Vector3(0, 0.20, 0)], [0.185, 0.120], Color("ffdc7a"), 16, 3)
	m.ball(Vector3(-0.07, 0.56, 0.19), Vector3(0.050, 0.070, 0.030), Color.WHITE, 10, 6)
	for i in 3:
		m.tube([Vector3(0, 0.185 - i * 0.075, 0), Vector3(0, 0.125 - i * 0.075, 0)], [0.132 - i * 0.012, 0.132 - i * 0.012], Color("b98a5c") if i % 2 else Color("e8c48e"), 14, 1)


## Sand running through a glass.
static func _sand(m: MeshKit) -> void:
	for y: float in [-0.03, 0.75]:
		m.tube([Vector3(0, y - 0.04, 0), Vector3(0, y + 0.04, 0)], [0.27, 0.27], WOOD, 18, 1)
	var glass := Color("d5ebe9")
	var grains := Color("f0c069")
	m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.16, 0), Vector3(0, 0.36, 0)], [0.215, 0.205, 0.045], grains, 16, 9)
	m.tube([Vector3(0, 0.36, 0), Vector3(0, 0.50, 0)], [0.045, 0.150], grains, 16, 5)
	m.tube([Vector3(0, 0.50, 0), Vector3(0, 0.60, 0), Vector3(0, 0.71, 0)], [0.151, 0.205, 0.215], glass, 16, 6)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.245, 0.0, 0), Vector3(s * 0.245, 0.72, 0), 0.028, DARK, 7)


## A trowel, for the ground and the walls (play/build_tray.gd).
static func _trowel(m: MeshKit) -> void:
	var along := Vector3(0.64, 0.77, 0)
	var across := Vector3(0.77, -0.64, 0)
	var c := Vector3(-0.02, 0.36, 0)
	m.surf(16, 18, func(u: float, v: float) -> Vector3:
		var wide := 0.215 * (minf(v / 0.78, 1.0) - 0.75 * maxf(0.0, (v - 0.78) / 0.22))
		return c + along * lerpf(-0.44, 0.04, v) + across * cos(u * TAU) * wide + Vector3(0, 0, sin(u * TAU) * 0.045),
		Color("dfe9e6"), true)
	m.tube([c + along * 0.02, c + along * 0.16], [0.035, 0.035], Color("b9c4c0"), 8, 1)
	m.tube([c + along * 0.14, c + along * 0.28, c + along * 0.46], [0.055, 0.078, 0.066], Color("e9a24c"), 12, 6)
	m.ball(c + along * 0.47, 0.066, CORAL, 10, 6)


## A page with a few things on it, one of them ticked off.
static func _notes(m: MeshKit) -> void:
	m.box(Vector3(0, 0.33, -0.03), Vector3(0.60, 0.80, 0.05), WOOD)
	m.box(Vector3(0, 0.31, 0.02), Vector3(0.51, 0.70, 0.05), CREAM)
	m.box(Vector3(0, 0.71, 0.05), Vector3(0.24, 0.11, 0.07), BRASS)
	for i in 3:
		var y := 0.54 - i * 0.20
		m.box(Vector3(0.09, y, 0.055), Vector3(0.25, 0.055, 0.03), Color("6b8f94"), Vector3.ZERO, 0.0)
		if i == 2:
			m.ball(Vector3(-0.15, y, 0.055), Vector3(0.050, 0.050, 0.02), Color("6b8f94"), 10, 5)
		else:
			m.tube([Vector3(-0.205, y + 0.005, 0.065), Vector3(-0.160, y - 0.045, 0.065)], [0.026, 0.026], CORAL, 7, 1)
			m.tube([Vector3(-0.160, y - 0.045, 0.065), Vector3(-0.080, y + 0.075, 0.065)], [0.026, 0.026], CORAL, 7, 1)
