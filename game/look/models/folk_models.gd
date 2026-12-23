class_name FolkModels
extends RefCounted
## The people met ashore. Each is a PersonModel with clothes of their own, put together from the same few parts as the
## player: a coat or a dress, something on the head, a way of holding themselves, and one thing they are never without.


## People who don't have clothes of their own yet: [coat, trousers, hair, how tall, how broad].
const PLAIN := {
	"baker": ["e6d9c4", "7a6a5c", "brown", 1.0, 1.14], "mapmaker": ["7f8f6a", "5a5048", "black", 1.14, 0.92],
	"choir_low": ["3f6b52", "4c4a52", "silver", 0.88, 1.14], "choir_high": ["7a4a68", "4c4a52", "silver", 1.18, 0.90],
	"postie": ["3f6f9a", "46566a", "auburn", 1.0, 1.0], "gardener": ["6f8f55", "6b5a4c", "silver", 0.96, 1.0],
	"boat_child": ["d98a4a", "4f6a86", "sand", 0.68, 0.86], "holiday": ["e07a5a", "e9dcc0", "sand", 1.04, 1.06],
	"p": ["8a7a9a", "5a5048", "silver", 1.0, 0.98],
}


## Somebody by name. A name it doesn't know gives a plain person.
static func make(look: Look, id: String) -> PersonModel:
	var p := FolkPerson.new()
	become(p, look, id)
	return p


static func become(p: PersonModel, look: Look, id: String) -> void:
	match id:
		"bartle": _bartle(p, look)
		"nell": _nell(p, look)
		"ines": _ines(p, look)
		"baker": _baker(p, look)
		"mapmaker": _mapmaker(p, look)
		"choir_low": _choir_low(p, look)
		"choir_high": _choir_high(p, look)
		_:
			if PLAIN.has(id):
				_plain(p, look, id)
			else:
				p.build(look)


static func nell(look: Look) -> PersonModel:
	return make(look, "nell")


static func ines(look: Look) -> PersonModel:
	return make(look, "ines")


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all(look: Look) -> void:
	for id: String in ["bartle", "nell", "ines"] + PLAIN.keys():
		make(look, id).queue_free()


static var _made := {}


static func _keep(key: String, draw: Callable, seed_value := 9) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(seed_value)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


static func _arms(who: String, sleeve: Color, looks: Dictionary) -> Callable:
	return func(s: float) -> Mesh:
		return ClothesModels.on_skin(_keep("%s arm %d" % [who, s], func(m: MeshKit) -> void: ClothesModels._arm(m, sleeve, s, true)), HeadModels.skin(looks))


static func _leg(who: String, trousers: Color) -> Mesh:
	return _keep(who + " leg", func(m: MeshKit) -> void: ClothesModels._leg(m, trousers))


static func _shoe(who: String, color: Color) -> Mesh:
	return _keep(who + " shoe", func(m: MeshKit) -> void: ClothesModels._shoe(m, color))


## Puts somebody together. `own` is what PersonModel.build_own takes, without the arms, and with: skin, outline, deep,
## face, hair, back and brows (meshes for the head), things (joint name to mesh) and keeps (see FolkPerson).
static func _fit(p: PersonModel, look: Look, own: Dictionary) -> void:
	p.rig.free()
	var rig := FolkRig.new()
	p.rig = rig
	for part: Array in [["face", "head"], ["hair", "head"], ["back", "tail"], ["brows", "brows"]]:
		if own.has(part[0]):
			rig.head.append([own[part[0]], part[1]])
	if own.has("face"):
		var eye: Color = Color(HeadModels.EYES.get(own.looks.get("eyes", "dark"), HeadModels.EYES.dark))
		var size: float = own.get("eye", 1.0)
		rig.head.append_array([[_head("%s %.2f" % [eye.to_html(false), size], "eyes", FolkHeads.eyes.bind(eye, size)), "eyes"],
			[_head("all", "shut", FolkHeads.shut), "shut"], [_head("all", "smile", FolkHeads.smile), "smile"], [_head("all", "mouth", FolkHeads.mouth), "mouth"]])
	rig.things = own.get("things", {})
	p.build_own(look, own)
	if p is FolkPerson:
		p.keeps = own.get("keeps", [])
		p.alive = own.get("alive", {})
		p.outline = own.outline
		p.deep = own.get("deep", 0.86)


static func _head(who: String, part: String, draw: Callable) -> Mesh:
	return _keep(who + " " + part, func(m: MeshKit) -> void:
		m.glow = -2.62  # Keeps faces out of deep shade.
		draw.call(m))


static func _at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


static func _plain(p: PersonModel, look: Look, id: String) -> void:
	var about: Array = PLAIN[id]
	var coat := Color(str(about[0]))
	var looks := {"shade": about[2]}
	p.build_own(look, {"looks": looks, "tall": about[3], "broad": about[4], "head": 0.92 if id == "boat_child" else 1.0,
		"torso": _keep(id, func(m: MeshKit) -> void: ClothesModels._cone(m, 0.98, 0.36, 0.17, 0.33, coat)),
		"arm": _arms(id, coat, looks), "leg": _leg(id, Color(str(about[1]))), "shoe": _shoe(id, Color("7a5140"))})


## Bartle waits for a ferry in a blue coat, a flat cap and a white beard.
static func _bartle(p: PersonModel, look: Look) -> void:
	var coat := Color("4f7391")
	var looks := {"shade": "silver"}
	p.build_own(look, {"looks": looks,
		"torso": _keep("bartle", func(m: MeshKit) -> void:
			ClothesModels._cone(m, 0.98, 0.36, 0.17, 0.34, coat)),
		"hat": _keep("bartle hat", func(m: MeshKit) -> void:
			m.glow = -2.62
			m.ball(Vector3(0, 0.07, 0), Vector3(0.37, 0.13, 0.36), Color("7a6a5c"), 14, 7)
			m.ball(Vector3(0, 0.03, 0.29), Vector3(0.22, 0.035, 0.15), Color("6a5a4e"), 10, 5)
			m.glow = 0.0),
		"arm": _arms("bartle", coat, looks), "leg": _leg("bartle", Color("6b5a4c")), "shoe": _shoe("bartle", Color("5d4a40")),
		"more": [[_keep("bartle beard", func(m: MeshKit) -> void:
			m.glow = -2.62
			m.ball(Vector3(0, 1.06, 0.17), Vector3(0.22, 0.15, 0.15), Color("e8e2d6"), 10, 7, 0.06)
			m.glow = 0.0), "head"]]})


## Rolled sleeves, a red scarf over her hair, and a blue apron with a pocket full of pegs.
static func _nell(p: PersonModel, look: Look) -> void:
	var dress := Color("e9dcc0")
	var apron := Color("4b7f9c")
	var red := Color("d2513f")
	var looks := {"shade": "sand"}
	p.build_own(look, {"looks": looks,
		"torso": _keep("nell", func(m: MeshKit) -> void:
			ClothesModels._cone(m, 0.98, 0.34, 0.17, 0.35, func(u: float, v: float, _p: Vector3) -> Color:
				return apron if sin(u * TAU) > 0.15 and v > 0.25 else dress.darkened(0.10 * float(sin(v * 40.0) > 0.4)))
			m.box(Vector3(0.0, 0.60, 0.285), Vector3(0.24, 0.13, 0.05), apron.lightened(0.14), Vector3(-0.22, 0, 0))
			for i in 3:
				m.box(Vector3(-0.06 + i * 0.06, 0.69, 0.275), Vector3(0.024, 0.09, 0.024), Color("e8cf9c"), Vector3(0, 0, 0.12 * (i - 1))), 41),
		"hat": _keep("nell hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0, -0.02, -0.03), Vector3(0.375, 0.22, 0.345), func(u: float, v: float, _p: Vector3) -> Color:
				return Color("f7efdf") if sin(u * TAU * 5.0) * sin(v * PI * 6.0) > 0.72 else red, 22, 14)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.085, 0.215, 0.05), Vector3(0.095, 0.055, 0.05), red, 9, 6)
			m.ball(Vector3(0, 0.205, 0.06), Vector3(0.045, 0.045, 0.045), red.darkened(0.12), 8, 6), 42),
		"arm": _arms("nell", dress, looks), "leg": _leg("nell", Color("6d7f86")), "shoe": _shoe("nell", Color("7a5140"))})


## A long green coat, large round glasses and short dark hair. The notebook goes everywhere with her.
static func _ines(p: PersonModel, look: Look) -> void:
	var coat := Color("5f7d4e")
	var brass := Color("d9ab4a")
	var looks := {"shade": "black", "extras": ["glasses"]}
	p.build_own(look, {"looks": looks,
		"torso": _keep("ines", func(m: MeshKit) -> void:
			ClothesModels._cone(m, 0.98, 0.28, 0.17, 0.33, coat)
			for i in 3:
				m.ball(Vector3(0, 0.84 - i * 0.16, 0.215 + i * 0.030), 0.025, brass, 8, 6)
			m.ball(Vector3(0, 1.02, 0.02), Vector3(0.21, 0.075, 0.20), Color("e2b154"), 14, 7, 0.05), 44),
		"arm": _arms("ines", coat, looks), "leg": _leg("ines", Color("4c4a52")), "shoe": _shoe("ines", Color("8c4f42")),
		"more": [[_keep("ines pencil", func(m: MeshKit) -> void:  # Kept in her hair.
			m.stick(Vector3(-0.30, 1.48, -0.04), Vector3(0.28, 1.63, -0.10), 0.017, Color("e9b44c"), 6)
			m.stick(Vector3(0.28, 1.63, -0.10), Vector3(0.315, 1.639, -0.104), 0.015, Color("3d3238"), 6), 45), "head"]]})
	var book := MeshKit.new(47)
	book.box(Vector3(0, 0, 0), Vector3(0.23, 0.028, 0.17), Color("8c4f42"), Vector3.ZERO, 0.003)
	book.box(Vector3(0, 0.020, 0), Vector3(0.215, 0.020, 0.155), Color("f7efdf"), Vector3.ZERO, 0.002)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			book.box(Vector3(s * 0.052, 0.032, -0.05 + i * 0.032), Vector3(0.075, 0.003, 0.007), Color("7f8a98"), Vector3.ZERO, 0.0)
	var node := look.put(book, p, Vector3(0.0, 0.72, 0.42))
	node.name = "book"
	node.rotation.x = 0.55


# --- The baker ----------------------------------------------------------------------------------------------------


## Broad and in no hurry: a cream apron over a shirt the colour of crust, sleeves rolled up, a soft cap, a dark moustache,
## flour on both hands and one cheek, and a flat round basket on the hip with a cloth over what is in it.
static func _baker(p: PersonModel, look: Look) -> void:
	var skin := Color("c68a5e")
	var shirt := Color("b5573a")
	var cream := Color("f6ecd6")
	var flour := Color("fbf6ea")
	var dark := Color("4a3026")
	var outline := [[0.99, 0.150], [0.92, 0.215], [0.78, 0.280], [0.62, 0.318], [0.50, 0.322], [0.40, 0.305], [0.365, 0.285], [0.355, 0.24]]
	var deep := 0.93
	_fit(p, look, {"looks": {"eyes": "brown"}, "tall": 0.98, "broad": 1.16, "outline": outline, "deep": deep,
		"torso": _keep("baker", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, shirt, deep)
			FolkClothes.panel(m, outline, deep, 0.75, 0.405, Vector2(1.10, 1.32), cream, 0.024)
			FolkClothes.panel(m, outline, deep, 0.925, 0.70, Vector2(0.62, 0.80), cream, 0.022, PI * 0.5, 8, 4)
			FolkClothes.panel(m, outline, deep, 0.60, 0.50, Vector2(0.42, 0.42), cream.darkened(0.10), 0.016, PI * 0.5, 6, 4, 0.024)
			FolkClothes.strap(m, outline, deep, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.735]), 0.020, cream.darkened(0.16), 0.014, 4, 13)
			for s: float in [-1.0, 1.0]:
				FolkClothes.strap(m, outline, deep, [[PI * 0.5 + s * 0.50, 0.90], [PI * 0.5 + s * 0.72, 0.97]], 0.018, cream.darkened(0.10), 0.014)
			FolkClothes.collar(m, shirt.darkened(0.12), 0.165, 0.036)),
		"hat": _head("baker", "hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0.02, 0.135, -0.030), Vector3(0.345, 0.125, 0.315), cream, 17, 7, 0.03)
			m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.315, 0.045, -0.035 + sin(i * TAU / 12.0) * 0.285)), range(13).map(func(_i: int) -> float: return 0.040), cream.darkened(0.09), 5, 14)),
		"face": _head("baker", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.046, 0.038, 0.040), 1.05, true)
			FolkHeads.moustache(m, dark, 0.110, 0.034)
			m.ball(Vector3(0.205, 1.205, 0.222), Vector3(0.056, 0.036, 0.018), flour, 8, 4)),
		"hair": _head("baker", "hair", func(m: MeshKit) -> void: FolkHeads.short(m, dark, true, true)),
		"brows": _head("baker", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, dark, 0.017, 0.090, 0.004, 0.012)),
		"arm": func(s: float) -> Mesh: return _keep("baker arm %d" % s, func(m: MeshKit) -> void:
			FolkClothes.arm(m, s, shirt, skin, true, shirt.lightened(0.14), 1.10, skin.lerp(flour, 0.72))),
		"leg": _keep("baker leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("6a5a52"))),
		"shoe": _keep("baker shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("8a5a3c"), Color("5d4034"))),
		"things": {"basket": _keep("baker basket", _basket)},
		"keeps": [{"thing": "basket", "a": Vector3(-0.185, 0.0, -0.150), "pole_a": Vector3(-1.0, 0.0, -0.8), "at": {
			"": _at(-0.430, 0.655, 0.375, Vector3(0.08, 0.0, 0.06)), "offer": _at(-0.06, 0.70, 0.575, Vector3(0.24, 0.5, 0)),
			"sit": _at(-0.02, 0.60, 0.575), "floor": _at(-0.02, 0.62, 0.575), "eat": ["ground", _at(-0.62, 0.065, 0.12)]}}]})


## Flat and round, with two loaves looking out from under a checked cloth.
static func _basket(m: MeshKit) -> void:
	var straw := Color("c08a4c")
	var side := [[0.0, -0.066], [0.145, -0.066], [0.182, -0.030], [0.194, 0.014], [0.200, 0.046], [0.182, 0.054], [0.150, 0.030]]
	m.surf(18, 6, func(u: float, v: float) -> Vector3:
		var at: Array = side[roundi(v * 6.0)]
		return Vector3(cos(u * TAU) * at[0], at[1], sin(u * TAU) * at[0]),
		func(u: float, v: float, _p: Vector3) -> Color: return straw.darkened(0.22) if (roundi(u * 18.0) + roundi(v * 6.0)) % 2 and v < 0.7 else straw.lightened(0.06), true)
	m.ball(Vector3(0.0, 0.046, -0.014), Vector3(0.172, 0.066, 0.162), func(u: float, v: float, _p: Vector3) -> Color:
		return Color("5f93b4") if roundi(u * 16.0) % 4 == 0 or roundi(v * 6.0) == 2 else Color("fbf6ea"), 16, 5)
	m.ball(Vector3(0.075, 0.066, 0.115), Vector3(0.072, 0.052, 0.056), Color("c9823e"), 8, 5)
	m.ball(Vector3(-0.040, 0.066, 0.132), Vector3(0.066, 0.050, 0.050), Color("d9984e"), 8, 5)


# --- The mapmaker -------------------------------------------------------------------------------------------------


## Tall and thin in a long mustard coat, curls standing up, a map tube longer than an arm across the back.
static func _mapmaker(p: PersonModel, look: Look) -> void:
	var skin := Color("80523a")
	var coat := Color("d79a34")
	var leather := Color("8a3f34")
	var brass := Color("e2bc62")
	var hair := Color("2f2831")
	var outline := [[0.985, 0.140], [0.92, 0.195], [0.78, 0.232], [0.62, 0.240], [0.46, 0.275], [0.345, 0.312], [0.332, 0.28]]
	var deep := 0.86
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 1.16, "broad": 0.92, "outline": outline, "deep": deep,
		"torso": _keep("mapmaker", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep)
			FolkClothes.panel(m, outline, deep, 0.95, 0.80, Vector2(0.34, 0.10), Color("f6ecd6"), 0.012, PI * 0.5, 6, 3)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, deep, 0.965, 0.77, Vector2(0.17, 0.15), coat.lightened(0.10), 0.020, PI * 0.5 + s * 0.44, 6, 5)
				FolkClothes.panel(m, outline, deep, 0.565, 0.47, Vector2(0.30, 0.30), coat.darkened(0.13), 0.022, PI * 0.5 + s * 0.72, 6, 4)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5, 0.79], [PI * 0.5, 0.60], [PI * 0.5, 0.345]], 0.009, coat.darkened(0.28), 0.004)
			for i in 3:
				FolkClothes.button(m, outline, deep, PI * 0.5 - 0.10, 0.745 - i * 0.095, 0.021, brass)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5 + 1.15, 0.975], [PI * 0.5 + 0.55, 0.865], [PI * 0.5 - 0.35, 0.715], [PI * 0.5 - 1.25, 0.600]], 0.020, leather, 0.012, 5)
			FolkClothes.collar(m, Color("3f7f86"), 0.150, 0.044)),
		"face": _head("mapmaker", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.040, 0.030, 0.030), 0.95)),
		"hair": _head("mapmaker", "hair", func(m: MeshKit) -> void: FolkHeads.curls(m, hair, 0.03)),
		"brows": _head("mapmaker", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair, 0.013, 0.090, 0.012, 0.018)),
		"arm": func(s: float) -> Mesh: return _keep("mapmaker arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.13), 0.92)),
		"leg": _keep("mapmaker leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("3c5560"))),
		"shoe": _keep("mapmaker shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("6b4334"), Color("46302a"))),
		"more": [[_keep("mapmaker tube", func(m: MeshKit) -> void:
			var from := Vector3(0.40, 0.46, -0.335)
			var to := Vector3(-0.56, 1.06, -0.335)
			m.tube([from, to], [0.068, 0.068], leather, 10, 1)
			for k: float in [0.0, 1.0]:
				m.tube([from.lerp(to, k - 0.016), from.lerp(to, k + 0.016)], [0.078, 0.078], brass, 10, 1)
			m.tube([from.lerp(to, 1.0), from.lerp(to, 1.075)], [0.050, 0.046], Color("fbf3dc"), 8, 1)), "chest"]],
		"things": {"board": _keep("mapmaker board", _board), "pencil": _keep("mapmaker pencil", _pencil)},
		"keeps": [
			{"thing": "board", "a": Vector3(-0.155, -0.015, 0.030), "at": {
				"": _at(-0.375, 0.500, 0.045, Vector3(0.0, 0.0, -PI * 0.5)), "measure": _at(-0.09, 0.835, 0.375, Vector3(0.45, 0.1, 0.1)),
				"note": _at(-0.015, 0.880, 0.385, Vector3(0.62, 0, 0)), "ear": _at(-0.05, 0.855, 0.385, Vector3(0.55, 0, 0.05)),
				"sit": _at(-0.02, 0.80, 0.400, Vector3(0.5, 0, 0)), "floor": _at(-0.02, 0.80, 0.400, Vector3(0.5, 0, 0)), "eat": ["ground", _at(-0.55, 0.03, 0.15)]}},
			{"thing": "pencil", "at": {"": ["head", _at(0.362, 1.44, 0.10, Vector3(0.25, -0.05, 0))],
				"note": ["hand", _at(-0.035, -0.055, 0.005, Vector3(PI * 0.75, 0, 0))], "measure": ["hand", _at(-0.035, -0.055, 0.005, Vector3(PI * 0.75, 0, 0))]}}]})


## A small drawing board with a map begun on it.
static func _board(m: MeshKit) -> void:
	FolkClothes.block(m, Vector3.ZERO, Vector3(0.165, 0.013, 0.125), Color("a9723f"), Vector3.ZERO, 0.25, 12, 5)
	FolkClothes.block(m, Vector3(0.008, 0.014, 0.004), Vector3(0.138, 0.006, 0.102), Color("fbf3dc"), Vector3.ZERO, 0.22, 12, 3)
	m.tube([Vector3(-0.09, 0.022, -0.04), Vector3(-0.03, 0.022, 0.02), Vector3(0.03, 0.022, -0.02), Vector3(0.10, 0.022, 0.045)], [0.006, 0.007, 0.007, 0.006], Color("3f7f96"), 4, 5)
	m.ball(Vector3(0.055, 0.021, -0.050), Vector3(0.024, 0.008, 0.020), Color("c9543f"), 6, 3)
	m.ball(Vector3(0, 0.022, -0.112), Vector3(0.045, 0.012, 0.012), Color("e2bc62"), 6, 4)


## Points along +z.
static func _pencil(m: MeshKit) -> void:
	m.tube([Vector3(0, 0, -0.095), Vector3(0, 0, 0.080)], [0.0165, 0.0165], Color("f0b93f"), 6, 1)
	m.tube([Vector3(0, 0, 0.078), Vector3(0, 0, 0.122)], [0.0165, 0.004], Color("3d3238"), 6, 1)
	m.ball(Vector3(0, 0, -0.100), 0.020, Color("d9573f"), 6, 4)


# --- The choir ----------------------------------------------------------------------------------------------------


const SCARF := [Color("f0b440"), Color("fbf1da"), Color("d9573f"), Color("fbf1da")]


static func _stripe(along: float) -> Color:
	return SCARF[posmod(floori(along), 4)]


## One end of the long scarf: twice round the neck, and down the front on the side `s`. The stripes are as wide on both.
static func _scarf(m: MeshKit, outline: Array, deep: float, s: float, wide: float, low: float) -> void:
	for k in 2:
		m.surf(24, 5, func(u: float, v: float) -> Vector3:
			var a := v * TAU
			var fat := 0.050
			return Vector3(cos(u * TAU) * (wide + 0.012 * k + fat * cos(a)), 0.930 + 0.070 * k + 0.018 * sin(u * TAU * (1.0 if k else -1.0) + 0.6) + fat * sin(a), 0.020 + sin(u * TAU) * (wide * 0.88 + 0.012 * k + fat * cos(a))),
			func(u: float, _v: float, _p: Vector3) -> Color: return _stripe(u * 12.0 + k * 2.0 + 0.5), true)
	var long := 0.93 - low
	m.surf(4, 18, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var at := FolkClothes.on(outline, deep, PI * 0.5 - s * (0.36 + 0.10 * v), lerpf(0.93, low, v), 0.004 + 0.050 * pow(1.0 - pow(absf(x), 4.0), 0.5))
		return at + Vector3(x * 0.066, 0, 0), func(_u: float, v: float, _p: Vector3) -> Color: return _stripe(v * long / 0.062))
	for i in 4:
		var end := FolkClothes.on(outline, deep, PI * 0.5 - s * 0.46, low, 0.034) + Vector3((i - 1.5) * 0.034, 0, 0)
		m.tube([end + Vector3(0, 0.02, 0), end - Vector3(0, 0.050, -0.006)], [0.013, 0.015], SCARF[0], 5, 1)


## The low voice: short, round and rosy in a deep green coat, bald on top.
static func _choir_low(p: PersonModel, look: Look) -> void:
	var skin := Color("f7d9c0")
	var coat := Color("2f6b4c")
	var grey := Color("b9b2a8")
	var outline := [[0.985, 0.150], [0.93, 0.235], [0.80, 0.320], [0.64, 0.358], [0.50, 0.340], [0.41, 0.292], [0.378, 0.262], [0.366, 0.22]]
	var deep := 0.95
	_fit(p, look, {"looks": {"eyes": "blue"}, "tall": 0.84, "broad": 1.16, "head": 1.0, "outline": outline, "deep": deep,
		"torso": _keep("choir_low", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep, 18)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5, 0.86], [PI * 0.5, 0.66], [PI * 0.5, 0.50], [PI * 0.5, 0.372]], 0.011, coat.darkened(0.30), 0.004)
			for i in 4:
				FolkClothes.button(m, outline, deep, PI * 0.5 - 0.13, 0.80 - i * 0.105, 0.026, Color("e2bc62"))
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, deep, 0.575, 0.525, Vector2(0.22, 0.22), coat.darkened(0.16), 0.020, PI * 0.5 + s * 0.90, 6, 3)
			_scarf(m, outline, deep, -1.0, 0.195, 0.56)),
		"face": _head("choir_low", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.050, 0.044, 0.046), 1.08, true, false, 1.25, true)),
		"hair": _head("choir_low", "hair", func(m: MeshKit) -> void: FolkHeads.ring(m, grey, 0.100)),
		"brows": _head("choir_low", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, grey.darkened(0.10), 0.024, 0.095, 0.010, 0.014)),
		"arm": func(s: float) -> Mesh: return _keep("choir_low arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.16), 1.10)),
		"leg": _keep("choir_low leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("5a4a44"))),
		"shoe": _keep("choir_low shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("3d2f2e")))})


## The high voice: tall and narrow in a plum coat, white hair piled up as high as it goes, gold at the ears.
static func _choir_high(p: PersonModel, look: Look) -> void:
	var skin := Color("6a4330")
	var coat := Color("8a3f72")
	var white := Color("ece7dd")
	var outline := [[0.985, 0.140], [0.92, 0.195], [0.78, 0.222], [0.64, 0.222], [0.48, 0.262], [0.350, 0.318], [0.336, 0.29]]
	var deep := 0.86
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 1.20, "broad": 0.86, "head": 0.94, "outline": outline, "deep": deep,
		"torso": _keep("choir_high", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5, 0.86], [PI * 0.5, 0.64], [PI * 0.5, 0.350]], 0.009, coat.darkened(0.30), 0.004)
			FolkClothes.strap(m, outline, deep, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.645]), 0.017, coat.darkened(0.22), 0.004, 4, 13)
			for i in 3:
				FolkClothes.button(m, outline, deep, PI * 0.5 + 0.13, 0.80 - i * 0.075, 0.022, Color("e2bc62"))
			_scarf(m, outline, deep, 1.0, 0.180, 0.47)),
		"face": _head("choir_high", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.028, 0.044, 0.036), 0.93, true)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.318, 1.115, 0.010), 0.034, Color("f0c050"), 8, 6)),
		"hair": _head("choir_high", "hair", func(m: MeshKit) -> void:
			FolkHeads.drawn_back(m, white)
			m.ball(Vector3(0, 1.610, -0.105), Vector3(0.215, 0.120, 0.200), white, 13, 6)
			m.ball(Vector3(0, 1.735, -0.120), Vector3(0.155, 0.105, 0.145), white.darkened(0.04), 12, 6)),
		"brows": _head("choir_high", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, white, 0.011, 0.090, 0.022, 0.010)),
		"arm": func(s: float) -> Mesh: return _keep("choir_high arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.22), 0.90)),
		"leg": _keep("choir_high leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("4c4456"))),
		"shoe": _keep("choir_high shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("3a2c3c")))})
