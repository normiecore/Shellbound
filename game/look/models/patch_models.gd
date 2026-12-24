class_name PatchModels
extends RefCounted
## What grows back ashore (core/patches.gd), each in two parts: what always stands there, and what can be taken from it.
## Plants are those that grow at home. Nothing here is fine enough to need a simpler copy by hand.

const FINE := 0.016  ## How far a wild plant may be from the one at home, in metres. River Mouth has little to spare.

static var _made := {}


static func stem(kind: String) -> Mesh:
	return _part(kind, "stem")


static func gift(kind: String) -> Mesh:
	return _part(kind, "gift")


## Where the star goes over it.
static func high(kind: String) -> float:
	var own := {"driftwood": 0.62, "fibre": 0.85}
	return own[kind] if own.has(kind) else PlantModels.height(kind, 2) + 0.1


static func make_all() -> void:
	for kind: String in ["driftwood", "fibre"]:
		for part: String in ["stem", "gift"]:
			_part(kind, part)


static func _part(kind: String, part: String) -> Mesh:
	var key := kind + part
	if not _made.has(key):
		if kind in ["driftwood", "fibre"]:
			_made[key] = {"driftwoodstem": _driftwood_stem, "driftwoodgift": _driftwood_gift, "fibrestem": _fibre_stem, "fibregift": _fibre_gift}[key].call().mesh()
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
