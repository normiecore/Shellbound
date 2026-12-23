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
	var p := PersonModel.new()
	become(p, look, id)
	return p


static func become(p: PersonModel, look: Look, id: String) -> void:
	match id:
		"bartle": _bartle(p, look)
		"nell": _nell(p, look)
		"ines": _ines(p, look)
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
		m.usual = "cloth"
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
