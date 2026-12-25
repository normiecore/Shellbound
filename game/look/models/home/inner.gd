extends RefCounted
## Walls inside a house (core/inner.gd), a tile long, on the far side of the tile: x -0.5 to 0.5 at z -0.5. Both faces are
## the same. The low ones are what is left of a wall that would be in the way. See FurnitureModels for the constants.

const HEIGHT := {"inner_wall": 2.12}
const UNDER := {"inner_wall": [[0, -0.5, 0.52, 0.14, 0.6]]}
const TOUCH := {"inner_wall": [Vector3(0, 0.15, -0.5)]}
const PAINT := {"inner_wall": Color("ecdcc0")}
const MATTER := {"inner_wall": "wood"}

const TALL := 2.12
const LOW := 0.30
const THICK := 0.10
const OPEN := 0.36  ## Half as wide as a doorway.
const HEAD := 1.82  ## How high one is.
const BEAM := Color("8a6a50")


static func drawn(thing: Dictionary, sim: Sim) -> String:
	return "inner_wall~door" if is_door(thing, sim) else "inner_wall"


static func is_door(thing: Dictionary, sim: Sim) -> bool:
	return thing.has("tile") and Inner.kind_at(sim, Sim.tile_of(thing), int(thing.turn)) == "door"


## The low one waits beside the other until Home.show_inner() wants it.
static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var low := look.put_mesh(ObjectModels.get_mesh("inner_wall~lowdoor" if is_door(thing, sim) else "inner_wall~low", FurnitureModels.dye_of(thing)), node, Vector3.ZERO, false)
	low.name = "low"
	low.visible = false


static func make_more() -> void:
	for id: String in ["door", "low", "lowdoor"]:
		ObjectModels.get_mesh("inner_wall~" + id)


static func _panel(m: MeshKit, x: float, y: float, wide: float, high: float) -> void:
	m.stuff = "plaster"
	m.box(Vector3(x, y, -0.5), Vector3(wide, high, THICK), PAINT.inner_wall, Vector3.ZERO, 0.0)
	m.stuff = "wood"


static func _posts(m: MeshKit, tall: float) -> void:
	for x: float in [-0.5, 0.5]:
		m.box(Vector3(x, tall * 0.5, -0.5), Vector3(0.10, tall, 0.14), BEAM, Vector3.ZERO, 0.003)


static func _inner_wall(m: MeshKit) -> void:
	m.part(1, "post")
	_posts(m, TALL)
	m.part(2, "lay")
	_panel(m, 0.0, TALL * 0.5, 0.94, TALL - 0.06)
	m.part(3, "lay")
	m.box(Vector3(0, 0.06, -0.5), Vector3(0.92, 0.12, 0.13), BEAM, Vector3.ZERO, 0.002)
	m.box(Vector3(0, TALL - 0.05, -0.5), Vector3(1.04, 0.10, 0.15), BEAM, Vector3.ZERO, 0.003)
	m.stuff = ""


## A wide opening with a cream frame, its head a little arched.
static func _inner_wall_door(m: MeshKit) -> void:
	m.part(1, "post")
	_posts(m, TALL)
	m.part(2, "lay")
	for s: float in [-1.0, 1.0]:
		_panel(m, s * (0.47 + OPEN) * 0.5, TALL * 0.5, 0.47 - OPEN, TALL - 0.06)
	_panel(m, 0.0, (HEAD + TALL) * 0.5, OPEN * 2.0, TALL - HEAD)
	m.part(3, "lay")
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * OPEN, HEAD * 0.5, -0.5), Vector3(0.07, HEAD, 0.16), HomeKit.CREAM, Vector3.ZERO, 0.002)
		m.box(Vector3(s * (OPEN - 0.06), HEAD - 0.07, -0.5), Vector3(0.16, 0.06, 0.13), HomeKit.CREAM, Vector3(0, 0, -s * 0.75), 0.0)
	m.box(Vector3(0, HEAD, -0.5), Vector3(OPEN * 2.0 + 0.10, 0.08, 0.17), HomeKit.CREAM, Vector3.ZERO, 0.002)
	m.box(Vector3(0, TALL - 0.05, -0.5), Vector3(1.04, 0.10, 0.15), BEAM, Vector3.ZERO, 0.003)
	m.stuff = ""


static func _inner_wall_low(m: MeshKit) -> void:
	_posts(m, LOW * 1.2)
	_panel(m, 0.0, LOW * 0.5, 0.94, LOW)
	m.box(Vector3(0, LOW, -0.5), Vector3(1.0, 0.05, 0.14), BEAM, Vector3.ZERO, 0.0)
	m.stuff = ""


static func _inner_wall_lowdoor(m: MeshKit) -> void:
	_posts(m, LOW * 1.2)
	for s: float in [-1.0, 1.0]:
		m.stuff = "wood"
		m.box(Vector3(s * (0.47 + OPEN) * 0.5, LOW * 0.5, -0.5), Vector3(0.47 - OPEN + 0.06, LOW, 0.12), HomeKit.CREAM, Vector3.ZERO, 0.0)
	m.stuff = ""
