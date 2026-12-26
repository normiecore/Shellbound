extends RefCounted
## What is in the mended finds once they stand at home, and what of them moves: a flower in the bottle, a candle in the jar, water and
## a frog in the helmet, a hand that turns. The finds themselves are drawn in finds.gd and finds_more.gd.

const Finds := preload("res://look/models/home/finds.gd")
const Kitchenware := preload("res://look/models/home/kitchen.gd")
const LAMPS := {"washed_jar": [Vector3(0, 0.16, 0.0), 0.50], "ship_lamp": [Vector3(0, 0.26, 0.10), 0.85]}
const STARTS_OFF := {"washed_jar": true, "ship_lamp": true}
const SLOTS := {"washed_bottle": [Vector3(0, 0.32, 0)], "washed_tin": [Vector3(0, 0.24, 0)], "diver_boots": [Vector3(-0.10, 0.32, 0), Vector3(0.10, 0.32, 0)]}  ## Where whatever is kept in one stands. See Holds.
const GLOBE := [Vector3(0, 0.19, 0), 0.085]  ## The middle of what is under the dome, and how far flakes fall from it.
const FLAKES := 16
const FROG_AT := Vector3(0, 0.205, 0.155)
const WATER := Color("4aa7b4")
const LIGHT := {"glass": Color("ffe7a8"), "wax": Color("ffc262"), "shells": Color("ffd9cf")}  ## What a light looks like through a pane of it.

static var _small := {}


static func has(id: String) -> bool:
	return id in Shelf.FINDS


## A drawing of its own, made once.
static func _once(key: String, draw: Callable) -> ArrayMesh:
	if not _small.has(key):
		var m := MeshKit.new(hash(key) % 1000)
		draw.call(m)
		_small[key] = m.mesh()
	return _small[key]


## Puts whatever is in a find on `node`, which is the find itself. What moves is a Node3D of its own with a name.
static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var own: Dictionary = thing.look if thing.get("look") is Dictionary else {}
	match thing.id:
		"washed_bottle", "diver_boots":
			for i in SLOTS[thing.id].size():
				var each: Variant = Holds.on(thing)[i]
				if each != null:
					look.put_mesh(Kitchenware.upright(each.id), node, SLOTS[thing.id][i] - Vector3(0, 0.07, 0), false).rotation.y = i * 2.1
		"washed_tin":
			var each: Variant = Holds.on(thing)[0]
			if each != null:
				var it: Mesh = FoodModels.keepsake(each.id) if each.kind == "keepsake" else PlantModels.gift(each.id)
				var box := it.get_aabb()
				var part := look.put_mesh(it, node, Vector3.ZERO, false)
				part.scale = Vector3.ONE * minf(0.8, minf(0.17 / maxf(maxf(box.size.x, box.size.z), 0.01), 0.24 / maxf(box.size.y, 0.01)))
				part.position = SLOTS.washed_tin[0] - Vector3(box.get_center().x, box.position.y, box.get_center().z) * part.scale.x
		"washed_jar":
			look.put_mesh(candle(sim.is_on(thing)), node, LAMPS.washed_jar[0] - Vector3(0, 0.10, 0), false)
		"sea_globe":
			var sky := Node3D.new()
			sky.name = "snow"
			sky.position = GLOBE[0]
			sky.set_meta("stays", true)
			node.add_child(sky)
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = _once("flake", func(m: MeshKit) -> void:
				m.glow = -2.85
				m.ball(Vector3.ZERO, 0.0065, Color("ffffff"), 5, 3))
			many.instance_count = FLAKES
			var flakes := MultiMeshInstance3D.new()
			flakes.multimesh = many
			flakes.material_override = look.paint
			flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flakes.visible = false
			sky.add_child(flakes)
		"diver_helmet":
			if own.get("water", false):
				look.put_mesh(_once("water", func(m: MeshKit) -> void: m.ball(Vector3(0, 0.215, 0.10), Vector3(0.105, 0.004, 0.105), WATER, 18, 4)), node, Vector3.ZERO, false)
				if own.get("frog", false):
					var home := Node3D.new()
					home.name = "frog"
					home.position = FROG_AT
					home.set_meta("stays", true)
					node.add_child(home)
					var frog := Animal.make(look, "tree_frog", 0)
					frog.name = "itself"
					home.add_child(frog)
					for part: GeometryInstance3D in frog.find_children("*", "GeometryInstance3D", true, false):
						part.set_meta("no_shadow", true)
						part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A stub of candle, 0.09 high, and its flame when it is lit.
static func candle(lit: bool) -> ArrayMesh:
	return _once("candle %s" % lit, func(m: MeshKit) -> void:
		m.tube([Vector3.ZERO, Vector3(0, 0.03, 0), Vector3(0, 0.065, 0)], [0.036, 0.034, 0.033], Color("f0d58a"), 12)
		m.tube([Vector3(0, 0.06, 0), Vector3(0.002, 0.08, 0)], [0.003, 0.003], Color("4a3a30"), 5)
		if lit:
			m.glow = 1.0
			m.ball(Vector3(0, 0.103, 0), Vector3(0.013, 0.028, 0.013), Color("ffe9a0"), 9, 7))


## One puff of steam.
static func puff() -> ArrayMesh:
	return _once("puff", func(m: MeshKit) -> void:
		m.glow = -2.85
		m.ball(Vector3.ZERO, 0.07, Color("ffffff"), 7, 5))


## Flakes going down under the dome, from all of them at 1 to none at 0.
static func snow(flakes: MultiMeshInstance3D, time: float, much: float) -> void:
	flakes.visible = much > 0.0
	for i in FLAKES:
		var k := fposmod(time * (0.16 + 0.012 * (i % 5)) + i * 0.618, 1.0)
		var high := 0.8 - 1.5 * k
		var out := sqrt(maxf(0.0, 1.0 - high * high)) * (0.25 + 0.65 * fposmod(i * 0.37, 1.0))
		var a := i * 2.4 + time * 0.3
		var big := smoothstep(0.0, 0.1, k) * smoothstep(1.0, 0.9, k) * float(i < ceili(much * FLAKES))
		flakes.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), Vector3(cos(a) * out, high, sin(a) * out) * float(GLOBE[1])))
