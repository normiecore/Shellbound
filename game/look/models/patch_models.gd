class_name PatchModels
extends RefCounted
## What grows back ashore (core/patches.gd), each in two parts: what always stands there, and what can be taken from it.
## Plants are those that grow at home. Nothing here is fine enough to need a simpler copy by hand.

const FINE := 0.016  ## How far a wild plant may be from the one at home, in metres. River Mouth has little to spare.

const OURS := ["driftwood", "fibre", "shells", "clay", "glass", "copper"]

static var _made := {}


static func stem(kind: String) -> Mesh:
	return _part(kind, "stem")


static func gift(kind: String) -> Mesh:
	return _part(kind, "gift")


## Where the star goes over it.
static func high(kind: String) -> float:
	var own := {"driftwood": 0.62, "fibre": 0.85, "shells": 0.42, "clay": 0.52, "glass": 0.40, "copper": 0.62}
	return own[kind] if own.has(kind) else PlantModels.height(kind, 2) + 0.1


static func make_all() -> void:
	for kind: String in OURS:
		for part: String in ["stem", "gift"]:
			_part(kind, part)


static func _part(kind: String, part: String) -> Mesh:
	var key := kind + part
	if not _made.has(key):
		if kind in OURS:
			_made[key] = {"driftwoodstem": _driftwood_stem, "driftwoodgift": _driftwood_gift, "fibrestem": _fibre_stem, "fibregift": _fibre_gift,
				"shellsstem": _shells_stem, "shellsgift": _shells_gift, "claystem": _clay_stem, "claygift": _clay_gift,
				"glassstem": _glass_stem, "glassgift": _glass_gift, "copperstem": _copper_stem, "coppergift": _copper_gift}[key].call().mesh()
		else:
			_made[key] = Nature.simpler(PlantModels.gift(kind) if part == "gift" else PlantModels.body(kind, 2), FINE)
	return _made[key]


## The bleached root of a whole tree, half sunk, that the sea leaves branches against.
static func _driftwood_stem() -> MeshKit:
	var m := MeshKit.new(71)
	var c := Color("a08e76")
	m.tube([Vector3(-0.62, 0.02, -0.22), Vector3(-0.2, 0.17, -0.26), Vector3(0.28, 0.22, -0.28), Vector3(0.55, 0.40, -0.30)], [0.10, 0.13, 0.12, 0.07], c, 8, 8)
	for r: Array in [[Vector3(0.80, 0.55, -0.14)], [Vector3(0.72, 0.30, -0.52)], [Vector3(0.62, 0.68, -0.40)]]:
		m.tube([Vector3(0.45, 0.33, -0.29), (r[0] as Vector3).lerp(Vector3(0.45, 0.33, -0.29), 0.4) + Vector3(0, 0.03, 0), r[0]], [0.06, 0.04, 0.012], c.lightened(0.08), 6, 4)
	return m


## Branches the size and colour of those lying loose.
static func _driftwood_gift() -> MeshKit:
	var m := MeshKit.new(72)
	for b: Array in [[Vector3(-0.50, 0.07, 0.10), Vector3(0.40, 0.08, 0.22), 0.075], [Vector3(-0.38, 0.07, 0.36), Vector3(0.46, 0.07, 0.02), 0.065],
			[Vector3(-0.44, 0.20, 0.24), Vector3(0.36, 0.19, 0.10), 0.07], [Vector3(-0.20, 0.30, -0.02), Vector3(0.44, 0.27, 0.26), 0.055]]:
		var middle: Vector3 = (b[0] + b[1]) * 0.5 + Vector3(0, 0.035, 0.03)
		m.tube([b[0], middle, b[1]], [b[2] * 0.75, b[2], b[2] * 0.6], m.vary(Color("cbb998"), 0.05), 7, 6)
	m.tube([Vector3(0.05, 0.24, 0.17), Vector3(0.20, 0.46, 0.06)], [0.04, 0.015], Color("bfae90"), 5, 2)
	return m


## Short green stubble in a low tussock.
static func _fibre_stem() -> MeshKit:
	var m := MeshKit.new(73)
	m.ball(Vector3(0, -0.01, 0), Vector3(0.30, 0.07, 0.27), Color("7d6a45"), 10, 4, 0.06)
	m.tuft(Vector3(0, 0.03, 0), 18, 0.20, Color("6f8a45"), Color("a9b466"), 0.035, 0.75)
	return m


## Tall and golden, like the sheaves lying loose.
static func _fibre_gift() -> MeshKit:
	var m := MeshKit.new(74)
	for p: Vector3 in [Vector3(0, 0.02, 0), Vector3(0.14, 0.02, 0.08), Vector3(-0.12, 0.02, 0.10)]:
		m.tuft(p, 13, 0.78 if p.x == 0.0 else 0.62, Color("c99a3c"), Color("ffe9a0"), 0.045, 0.5)
	return m


## A line of weed and chips where the tide turns.
static func _shells_stem() -> MeshKit:
	var m := MeshKit.new(75)
	m.stuff = "sand"
	m.ball(Vector3(0, -0.02, 0), Vector3(0.56, 0.09, 0.38), Color("e2c795"), 12, 4, 0.05)
	m.stuff = "leaf"
	m.tube([Vector3(-0.62, 0.03, 0.18), Vector3(-0.25, 0.08, 0.34), Vector3(0.20, 0.06, 0.36), Vector3(0.60, 0.03, 0.20)], [0.03, 0.05, 0.045, 0.02], Color("6d6a3c"), 5, 7)
	m.stuff = ""
	return m


## Cockles and scallops in a heap, ribbed side up.
static func _shells_gift() -> MeshKit:
	var m := MeshKit.new(76)
	m.stuff = "spiral_shell"
	var tones := ["f2b39a", "fff4e4", "dd8f7c", "f3cf9a", "e9a6a0"]
	for i in 11:
		var a := i * 2.4
		var out := 0.07 * sqrt(i * 3.4)
		_cockle(m, Vector3(cos(a) * out * 1.2, 0.25 - out * 0.52, sin(a) * out * 0.85), 0.13 + 0.03 * (i % 3), Vector3(sin(a) * 0.5, a * 1.7, -cos(a) * 0.5), Color(tones[i % 5]))
	m.stuff = ""
	return m


static func _cockle(m: MeshKit, at: Vector3, size: float, turn: Vector3, color: Color) -> void:
	var b := Basis.from_euler(turn)
	m.surf(10, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.25, 1.25, u)
		var out := size * 1.5 * v * (1.0 + 0.05 * cos(u * 10.0 * PI))
		return at + b * Vector3(sin(a) * out * 0.75, size * 0.62 * sin(minf(1.0, v * 1.15 + 0.1) * PI) * cos(a * 0.8) + 0.02, cos(a) * out - size * 0.7),
		func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("fffaf0"), 0.35 * float(int(u * 10.0) % 2) + 0.3 * (1.0 - v)), false, true)


## A low bank with a wet, dug face.
static func _clay_stem() -> MeshKit:
	var m := MeshKit.new(77)
	m.stuff = "wet_sand"
	m.ball(Vector3(0, -0.04, -0.16), Vector3(0.66, 0.36, 0.40), Color("8f4f3a"), 12, 5, 0.06)
	m.ball(Vector3(0.05, -0.02, 0.20), Vector3(0.52, 0.07, 0.30), Color("a85f45"), 10, 3, 0.05)
	m.stuff = "moss"
	m.ball(Vector3(-0.04, 0.26, -0.26), Vector3(0.50, 0.09, 0.27), Color("6f9a52"), 10, 3, 0.05)
	m.stuff = ""
	return m


## Lumps cut out of it, smooth as butter.
static func _clay_gift() -> MeshKit:
	var m := MeshKit.new(78)
	m.stuff = "smooth"
	for p: Array in [[Vector3(-0.24, 0.12, 0.24), 0.3, 0.17], [Vector3(0.12, 0.12, 0.30), -0.4, 0.18], [Vector3(-0.05, 0.31, 0.22), 0.9, 0.15], [Vector3(0.40, 0.11, 0.16), 0.2, 0.13]]:
		m.ball(p[0], Vector3(1.25, 0.78, 0.95) * float(p[2]), m.vary(Color("d9805c"), 0.05), 9, 6, 0.03)
	m.stuff = ""
	return m


## A hollow among round stones, where the sea sorts what it carries.
static func _glass_stem() -> MeshKit:
	var m := MeshKit.new(79)
	m.stuff = "stone"
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		var size := 0.13 + 0.035 * (i * 5 % 3)
		m.ball(Vector3(cos(a) * 0.50, size * 0.35, sin(a) * 0.36), Vector3(size * 1.2, size * 0.8, size), m.vary(Color("9b958c"), 0.06), 8, 5, 0.03)
	m.stuff = ""
	return m


## Worn pieces of every colour that bottles come in.
static func _glass_gift() -> MeshKit:
	var m := MeshKit.new(80)
	m.stuff = "smooth"
	m.glow = 0.25
	var tones := ["5fc2b4", "9fdcae", "e6f5ea", "4f9fc4", "f0b95a"]
	for i in 13:
		var a := i * 2.4
		var out := 0.095 * sqrt(float(i))
		m.ball(Vector3(cos(a) * out * 1.15, 0.24 - out * 0.52, sin(a) * out * 0.8), Vector3(0.115, 0.06 + 0.02 * (i % 2), 0.085), Color(tones[i % 5]), 7, 4, 0.02)
	m.glow = 0.0
	m.stuff = ""
	return m


## A rock with one sheet still wedged under it.
static func _copper_stem() -> MeshKit:
	var m := MeshKit.new(81)
	m.stuff = "rock"
	m.ball(Vector3(-0.12, 0.10, -0.22), Vector3(0.48, 0.34, 0.32), Color("8d8378"), 10, 6, 0.08)
	_sheet(m, Vector3(0.36, 0.10, -0.24), Vector2(0.44, 0.34), Vector3(0.3, 0.5, 0.25), Color("4f8f83"))
	return m


## Sheets gone green, one rolled up by the waves, bright where they rub.
static func _copper_gift() -> MeshKit:
	var m := MeshKit.new(82)
	_sheet(m, Vector3(-0.10, 0.07, 0.24), Vector2(0.66, 0.42), Vector3(0.05, 0.25, 0.04), Color("63ad9c"))
	_sheet(m, Vector3(0.10, 0.15, 0.20), Vector2(0.54, 0.38), Vector3(-0.06, -0.35, 0.06), Color("7fc4ae"))
	_sheet(m, Vector3(0.10, 0.38, 0.02), Vector2(0.44, 0.48), Vector3(1.05, 0.15, 0.05), Color("5aa090"))
	m.stuff = "brass"
	m.tube([Vector3(-0.38, 0.17, 0.12), Vector3(0.14, 0.22, 0.34)], [0.065, 0.065], Color("cf8250"), 8, 1)
	m.stuff = ""
	return m


## A thin plate with a wave in it and a worn edge.
static func _sheet(m: MeshKit, at: Vector3, size: Vector2, turn: Vector3, color: Color) -> void:
	var b := Basis.from_euler(turn)
	m.stuff = "brass"
	for top: bool in [true, false]:
		m.surf(6, 2, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) if top else (0.5 - u)
			return at + b * Vector3(x * size.x, 0.035 * sin(x * 7.0) + (0.012 if top else -0.012), (v - 0.5) * size.y),
			func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("d58a58"), 0.75 * smoothstep(0.38, 0.5, maxf(absf(u - 0.5), absf(v - 0.5)))), false, false)
	m.stuff = ""
