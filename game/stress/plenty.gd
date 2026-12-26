class_name Plenty
extends Node3D
## What the stress test draws: new land by the piece, with a plant on every square, and separate small things. All of it is
## made of the game's own models, paint and shadows, so that what it costs is what the game would pay.

const SIDE := 4  ## Squares along one side of a piece of land.
const KINDS := ["taro", "sea_spinach", "pigface", "ginger", "lilly_pilly", "nest_fern", "moonflower", "banana"]
const THINGS := ["pot", "crate", "flat_stone", "lantern", "fence", "water_bowl", "bench", "table"]
const THINGS_EACH := 3  ## Separate things on a piece of land in a garden: about as many to a square as homes have.
const FEW := 0.02  ## How finely a separate thing is drawn when only their number is to count.
const ALL := 100.0  ## The same for plants when only detail is to count: nothing is made simpler by its distance.

var squares := 0  ## Planted just now.
var _look: Look
var _land: ArrayMesh
var _plants: Array[ArrayMesh] = []
var _things: Array[ArrayMesh] = []
var _pieces: Array[Node3D] = []
var _loose: Array[Node3D] = []


func build(look: Look) -> void:
	_look = look
	_land = _draw_land()
	for i in 4:
		var j := Join.new()
		j.shaded = true
		for k in SIDE * SIDE:
			var id: String = KINDS[(k / SIDE + i * 2) % KINDS.size()]  # In rows, as in a field.
			var at := Transform3D(Basis(Vector3.UP, k * 2.4 + i), _square(k))
			j.add(PlantModels.body(id, 2), at)
			j.add(PlantModels.gift(id), at)
		_plants.append(j.mesh())
		await get_tree().process_frame
	for id: String in THINGS:
		_things.append(ObjectModels.get_mesh(id))


static func _square(k: int) -> Vector3:
	return Vector3(k % SIDE - (SIDE - 1) * 0.5, 0.0, k / SIDE - (SIDE - 1) * 0.5)


static func _draw_land() -> ArrayMesh:
	var m := MeshKit.new(5)
	var half := SIDE * 0.5
	m.glow = -1.75  # Matt, as the lawns at home.
	m.stuff = "soil"
	m.ground = 0.0
	m.surf(12, 12, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * SIDE, 0.03 * sin(u * TAU * SIDE), (v - 0.5) * SIDE), Color("7d5a42"))
	m.ground = NAN
	m.stuff = ""
	m.box(Vector3(0, -0.6, 0), Vector3(half * 2.0, 1.1, half * 2.0), Color("8a634a"))
	return m.mesh()


## `what` is "detail" (planted land, every leaf drawn), "things" (land with separate things) or "garden" (planted land with
## some separate things, simpler far away as in the game). Returns how far it reaches, from its middle.
func show_many(what: String, many: int) -> Vector2:
	var pieces := many if what != "things" else ceili(many / float(SIDE * SIDE))
	var loose := 0 if what == "detail" else many if what == "things" else many * THINGS_EACH
	while _pieces.size() < pieces:
		_pieces.append(_new_piece(_pieces.size()))
	while _loose.size() < loose:
		_loose.append(_new_thing(_loose.size()))
	var across := maxi(1, ceili(sqrt(pieces * 0.55)))
	var deep := ceili(pieces / float(across))
	var corner := Vector3(-(across - 1) * 0.5, 0, -(deep - 1) * 0.5) * SIDE
	for i in _pieces.size():
		var piece := _pieces[i]
		piece.visible = i < pieces
		if not piece.visible:
			continue
		piece.position = corner + Vector3(i % across, 0, deep - 1 - i / across) * SIDE
		var plants: MeshInstance3D = piece.get_child(1)
		plants.visible = what != "things"
		plants.lod_bias = ALL if what == "detail" else 1.0
	for i in _loose.size():
		var thing := _loose[i]
		thing.visible = i < loose
		if not thing.visible:
			continue
		var on := i / (SIDE * SIDE) if what == "things" else i / THINGS_EACH
		var k := i % (SIDE * SIDE) if what == "things" else (i % THINGS_EACH) * 5 + 1
		thing.position = _pieces[on].position + _square(k) + (Vector3.ZERO if what == "things" else Vector3(0.5, 0, 0.5))
		for part: MeshInstance3D in [thing, Look.shade_of(thing)]:
			part.lod_bias = FEW if what == "things" or part != thing else 1.0
	squares = pieces * SIDE * SIDE if what != "things" else 0
	return Vector2(across, deep) * SIDE * 0.5


func _new_piece(i: int) -> Node3D:
	var piece := Node3D.new()
	add_child(piece)
	_look.put_mesh(_land, piece, Vector3.ZERO, false)
	var plants := _look.put_mesh(_plants[i % _plants.size()], piece)
	plants.material_override = _look.joined
	Look.lighten_shadow(plants)
	return piece


func _new_thing(i: int) -> Node3D:
	var thing := _look.put_mesh(_things[i % _things.size()], self)
	thing.rotation.y = i * 1.3
	Look.lighten_shadow(thing)
	return thing
