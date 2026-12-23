class_name Sights
extends Node3D
## Something to look out for half way along each walk: a lookout, a ring of stones, a windmill, three kilns, and huts
## roofed with old boats. Each stands on a low rock between the coast and the crab, where the usual view from home shows
## it going by. Nobody lands there. Not drawn while somebody is ashore.

const OUT := 150.5  ## How far from the middle of the island. The coast ends by 144, and the crab's feet come in to 159.
const HIGH := 1.9
const TURNED := 0.75  ## They face where the crab has got to by the time they are in view.

## Which place it comes after, how many degrees further round, how large, and the colours of its rock and of its top.
const AT := {
	"lookout": ["long_sand", 36.0, 0.86, Color("8a8073"), Color("8aa35a")],
	"stones": ["river_mouth", 36.0, 0.92, Color("77756c"), Color("4f8a4a")],
	"windmill": ["grass_shoulder", 36.0, 0.95, Color("a8764a"), Color("a9a04e")],
	"kilns": ["sounding_caves", 36.0, 0.80, Color("a4643f"), Color("8f8a4c")],
	"boat_huts": ["washing_cove", 36.0, 0.78, Color("8a8073"), Color("6f9a55")],
}

var _sails: Node3D


func build(look: Look) -> void:
	for id: String in AT:
		var where: Array = AT[id]
		var a := Island.angle_of(where[0]) + deg_to_rad(where[1])
		var seed_ := float(hash(id) % 80)
		var rock := MeshKit.new(int(seed_))
		Landmarks._crag(rock, Vector3.ZERO, Vector2(6.9, 5.2), HIGH, where[3], where[4], 3, 0.9, seed_)
		var m := MeshKit.new(int(seed_))
		Callable(self, "_" + id).call(m)
		var stand := Transform3D(Basis(Vector3.UP, TURNED).scaled(Vector3.ONE * float(where[2])), Vector3(0, HIGH + 0.4, 0))
		var all := Join.new()
		all.add_parts(Better.parts_of(rock.mesh()))
		all.add_parts(Better.parts_of(m.mesh()), stand)
		var node := look.put_mesh(all.mesh(), self)
		node.name = id
		node.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * OUT)
		look.set_far(node)
		if id == "windmill":
			var sails := MeshKit.new(3)
			_sails_of(sails)
			_sails = look.put(sails, node, stand * Vector3(0, 7.4, 2.15))
			_sails.basis = stand.basis
			look.set_far(_sails)


func _process(dt: float) -> void:
	if is_visible_in_tree():
		_sails.rotate_object_local(Vector3.BACK, -dt * 0.35)
		_sails.basis = _sails.basis.orthonormalized().scaled_local(Vector3.ONE * float(AT.windmill[2]))


## A hut on legs, a ladder, and a mast with a string of flags.
static func _lookout(m: MeshKit) -> void:
	var wood := Color("8d6a4a")
	m.stuff = "wood"
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.3, 1.3]:
			m.stick(Vector3(x * 1.35, -0.4, z * 1.35), Vector3(x, 4.2, z), 0.16, wood, 6)
		m.stick(Vector3(x * 1.3, 0.5, -1.7), Vector3(x * 1.05, 3.8, 1.35), 0.08, wood, 5)
	m.box(Vector3(0, 4.25, 0.2), Vector3(4.4, 0.22, 4.2), Color("a98560"))
	for x: float in [-2.1, -0.7, 0.7, 2.1]:
		m.stick(Vector3(x, 4.3, 2.2), Vector3(x, 5.2, 2.2), 0.06, wood, 5)
	m.stick(Vector3(-2.15, 5.2, 2.2), Vector3(2.15, 5.2, 2.2), 0.07, wood, 5)
	for i in 9:
		m.stick(Vector3(2.35, 0.2 + i * 0.46, 1.2 - i * 0.05), Vector3(2.35, 0.2 + i * 0.46, 1.8 - i * 0.05), 0.045, wood, 4)
	for z: float in [1.2, 1.8]:
		m.stick(Vector3(2.35, -0.2, z), Vector3(2.35, 4.4, z - 0.45), 0.06, wood, 5)
	m.stuff = ""
	m.xf = Transform3D(Basis(), Vector3(0, 4.75, -0.35))
	Scenery.cottage(m, Vector3.ZERO, 0.0, Color("e7d3b0"), Color("3f7480"), 2.7, 1.9)
	m.xf = Transform3D()
	m.stuff = "wood"
	m.stick(Vector3(-4.6, -0.3, 0), Vector3(-4.5, 11.0, 0), 0.16, wood, 6)
	m.stick(Vector3(-6.2, 9.0, 0), Vector3(-2.9, 9.0, 0), 0.09, wood, 5)
	m.stuff = "cloth"
	var colors := [Color("c8452f"), Color("f7efdc"), Color("e0a63a"), Color("2f6f8f"), Color("c8452f"), Color("f7efdc")]
	for i in 6:
		var from := Vector3(-4.5, 10.8, 0).lerp(Vector3(-1.6, 7.3, 0.6), (i + 0.4) / 6.0)
		_flag(m, from, colors[i], 0.62)
	m.stuff = ""


static func _flag(m: MeshKit, at: Vector3, color: Color, size: float) -> void:
	m.surf(3, 2, func(u: float, v: float) -> Vector3: return at + Vector3(u * size * 0.8, -v * size, 0.12 * sin(u * 3.0)), color, false, false,
		func(u: float, v: float) -> float: return 0.10 * u + 0.08 * v)


## Seven stones in a ring, each leaning its own way, one fallen, and a lamp somebody keeps in the middle.
static func _stones(m: MeshKit) -> void:
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		var foot := Vector3(cos(a) * 4.4, -0.3, sin(a) * 3.6)
		var high: float = [4.6, 3.6, 5.2, 4.0, 3.2, 4.8, 3.8, 1.0][i]
		var down := i == 7
		var up := Vector3(0.10 * sin(i * 3.1), 1.0, 0.12 * cos(i * 2.3)) if not down else Vector3(-0.45, 0.16, 1.0)
		var end := foot + up * (high if not down else 4.0)
		m.stuff = "stone"
		m.surf(8, 6, func(u: float, v: float) -> Vector3:
			var round_ := u * TAU
			var thick: float = [1.0, 1.10, 0.96, 1.02, 0.88, 0.74, 0.0][roundi(v * 6.0)]
			var side := Vector3(cos(a), 0, sin(a)) if not down else Vector3.UP
			var across := side.cross(up).normalized()
			return foot.lerp(end, minf(v * 1.14, 1.0)) + (across * cos(round_) * 0.85 + side * sin(round_) * 0.48) * thick * (1.0 + 0.10 * sin(v * 9.0 + i) + 0.12 * sin(round_ * 3.0 + i * 1.7)),
			func(_u: float, _v: float, p: Vector3) -> Color:
				return Color("8b8d88").lerp(Color("5f8f4b"), 0.45 * smoothstep(0.9, 0.1, p.y) + 0.35 * smoothstep(high - 1.1, high, p.y)), true)
	m.stuff = "stone"
	m.ball(Vector3(0, 0.1, 0), Vector3(1.0, 0.5, 0.9), Color("a3a49c"), 9, 5, 0.08)
	m.stuff = ""
	m.tube([Vector3(0, 0.5, 0), Vector3(0, 0.62, 0)], [0.34, 0.34], Color("3c4a55"), 8, 1)
	m.glow = 1.0
	m.ball(Vector3(0, 0.92, 0), Vector3(0.30, 0.36, 0.30), Color("d8c59a"), 9, 6)
	m.glow = 0.0
	m.tube([Vector3(0, 1.2, 0), Vector3(0, 1.45, 0)], [0.36, 0.05], Color("3c4a55"), 8, 1)


## A round tower of whitewashed plaster with a tiled cap. Its cloth sails turn.
static func _windmill(m: MeshKit) -> void:
	m.stuff = "stone"
	m.tube([Vector3(0, -0.5, 0), Vector3(0, 0.7, 0)], [2.75, 2.6], Color("a08a6c"), 16, 2)
	m.stuff = "plaster"
	m.tube([Vector3(0, 0.6, 0), Vector3(0, 3.6, 0), Vector3(0, 6.6, 0)], [2.45, 2.05, 1.75], Color("f2e6cd"), 16, 6)
	m.stuff = "tiles"
	m.tube([Vector3(0, 6.5, 0), Vector3(0, 7.2, 0), Vector3(0, 9.3, 0)], [2.05, 1.9, 0.08], Color("b8553f"), 16, 5)
	m.stuff = "boards"
	m.box(Vector3(0, 1.25, 2.38), Vector3(1.05, 2.0, 0.16), Color("35707a"))
	m.stuff = "wood"
	m.tube([Vector3(0, 7.4, 0.6), Vector3(0, 7.4, 2.3)], [0.22, 0.18], Color("6f5139"), 7, 1)
	m.stuff = ""
	for p: Array in [[0.55, 4.6], [-0.6, 3.2], [2.2, 4.2], [-2.3, 4.8]]:
		var r := lerpf(2.45, 1.75, (p[1] - 0.6) / 6.0) + 0.02
		var out := Vector3(sin(p[0]), 0, cos(p[0]))
		m.glow = 1.0
		m.box(out * r + Vector3(0, p[1], 0), Vector3(0.62, 0.8, 0.12), Color("56707c"), Vector3(0, p[0], 0), 0.0)
		m.glow = 0.0
		m.box(out * (r + 0.05) + Vector3(0, p[1] - 0.48, 0), Vector3(0.8, 0.12, 0.26), Color("9a7355"), Vector3(0, p[0], 0))
	for s: float in [-1.0, 1.0]:  # Sacks by the door.
		m.stuff = "cloth"
		m.ball(Vector3(s * 1.3 + 0.2, 0.35, 2.9), Vector3(0.42, 0.55, 0.36), Color("d8c090"), 8, 5, 0.06)
	m.stuff = ""


static func _sails_of(m: MeshKit) -> void:
	for i in 6:
		m.xf = Transform3D(Basis(Vector3.BACK, i * TAU / 6.0), Vector3.ZERO)
		m.stuff = "wood"
		m.stick(Vector3.ZERO, Vector3(0, 4.5, 0), 0.07, Color("6f5139"), 5)
		m.stuff = "cloth"
		m.surf(3, 4, func(u: float, v: float) -> Vector3:
			return Vector3(u * lerpf(0.35, 1.7, v), 0.7 + v * 3.6, 0.10 + 0.28 * sin(u * PI)), Color("fbf3e0") if i % 2 else Color("d9694a"), false, false)
	m.xf = Transform3D()
	m.stuff = ""
	m.ball(Vector3(0, 0, 0.12), Vector3(0.34, 0.34, 0.22), Color("b8853a"), 9, 5)


## Three bottle kilns, where the island's pots are fired. Their mouths are lit at night.
static func _kilns(m: MeshKit) -> void:
	for k: Array in [[Vector3(0, 0, 0), 1.0, 0.0], [Vector3(-5.0, 0, -0.8), 0.78, 0.5], [Vector3(4.6, 0, -1.4), 0.66, -0.5]]:
		m.xf = Transform3D(Basis(Vector3.UP, k[2]).scaled(Vector3.ONE * k[1]), k[0])
		m.stuff = "brick"
		m.tube([Vector3(0, -0.5, 0), Vector3(0, 1.4, 0), Vector3(0, 3.6, 0), Vector3(0, 5.6, 0), Vector3(0, 8.4, 0)], [2.35, 2.5, 2.0, 1.05, 0.72], Color("b5623f"), 16, 12)
		m.tube([Vector3(0, 8.3, 0), Vector3(0, 8.8, 0)], [0.9, 0.86], Color("8f4a32"), 14, 1)
		for y: float in [1.2, 3.4]:
			m.tube([Vector3(0, y, 0), Vector3(0, y + 0.22, 0)], [2.58 if y < 2.0 else 2.14, 2.58 if y < 2.0 else 2.08], Color("3c4a55"), 16, 1)
		m.stuff = "stone"
		m.tube([Vector3(-0.95, -0.2, 2.2), Vector3(-0.9, 1.3, 2.3), Vector3(0, 2.0, 2.25), Vector3(0.9, 1.3, 2.3), Vector3(0.95, -0.2, 2.2)], [0.26, 0.26, 0.28, 0.26, 0.26], Color("c9b59a"), 6, 10)
		m.stuff = ""
		m.glow = 1.0
		m.ball(Vector3(0, 0.7, 2.44), Vector3(0.80, 1.10, 0.14), Color("6b3a2a"), 9, 6)
		m.glow = 0.0
	m.xf = Transform3D()
	for i in 9:  # Pots set out to cool.
		var at := Vector3(-3.6 + i * 0.85, 0, 3.6 + 0.5 * sin(i * 2.4))
		var c: Color = [Color("2f8f8a"), Color("e9dcc0"), Color("c8553a"), Color("d9a441"), Color("3b5fa0")][i % 5]
		var s := 0.8 + 0.35 * fposmod(i * 0.618, 1.0)
		m.tube([at, at + Vector3(0, 0.35, 0) * s, at + Vector3(0, 0.75, 0) * s, at + Vector3(0, 0.95, 0) * s], [0.22 * s, 0.42 * s, 0.24 * s, 0.32 * s], c, 9, 6)


## Three old boats turned over on low walls to live in, and one still the right way up.
static func _boat_huts(m: MeshKit) -> void:
	for h: Array in [[Vector3(0, 0, 0), 0.10, "c8493a", "f3e3c8"], [Vector3(-5.2, 0, -1.2), 0.45, "2f6f8f", "e6d3c0"], [Vector3(5.0, 0, -0.9), -0.35, "4f8a6a", "f0c98f"]]:
		m.xf = Transform3D(Basis(Vector3.UP, h[1]), h[0])
		m.stuff = "plaster"
		m.box(Vector3(0, 0.7, 0), Vector3(3.0, 2.0, 4.0), Color(h[3]))
		m.stuff = ""
		var hull := Color(h[2])
		m.surf(14, 10, func(u: float, v: float) -> Vector3:
			var end := absf(v - 0.5) * 2.0
			var w := 2.05 * pow(maxf(0.0, 1.0 - pow(end, 3.0)), 0.6)
			var a := (u - 0.5) * PI
			return Vector3(sin(a) * w, 1.55 + cos(a) * (2.0 * pow(maxf(0.0, 1.0 - pow(end, 5.0)), 0.5)) - 0.25 * end, (v - 0.5) * 6.4),
			func(u: float, _v: float, _p: Vector3) -> Color:
				return Color("f3ead8") if absf(u - 0.5) > 0.40 else (hull if absf(u - 0.5) > 0.05 else hull.darkened(0.3)), false, true)
		m.stuff = "boards"
		m.box(Vector3(0, 0.75, 2.02), Vector3(0.95, 1.6, 0.12), hull.darkened(0.25))
		m.stuff = ""
		m.glow = 1.0
		m.box(Vector3(1.0, 1.05, 2.03), Vector3(0.55, 0.6, 0.08), Color("56707c"), Vector3.ZERO, 0.0)
		m.box(Vector3(-1.0, 1.05, 2.03), Vector3(0.55, 0.6, 0.08), Color("56707c"), Vector3.ZERO, 0.0)
		m.glow = 0.0
		m.stuff = "iron"
		m.tube([Vector3(0.7, 2.9, -1.0), Vector3(0.7, 4.3, -1.0)], [0.16, 0.16], Color("3c4a55"), 7, 1)
		m.stuff = ""
	m.xf = Transform3D(Basis(Vector3.UP, 1.2).scaled(Vector3.ONE * 1.1), Vector3(1.8, 0.1, 4.6))
	Scenery.boat(m, Vector3.ZERO, 0.0, Color("e0a63a"))
	m.xf = Transform3D()
