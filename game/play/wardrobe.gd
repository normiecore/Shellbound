class_name Dressing
extends Node
## Clothes, by hand: taking them off the line and hanging them up, sewing at the basket, and dyeing with a flower.
## The rules are in core/wardrobe.gd.

const PEG_REACH := 60.0  ## How near a peg a touch on the line must be, in points.
const BARE := 12.0  ## An empty peg only counts when it is this much nearer than anything that hangs there, in points.
const DYE_REACH := 64.0

var game: Node
var _shown := ""  ## What the person has on now, as drawn.


func _init(main: Node) -> void:
	game = main


## Puts on the person whatever the rules say they wear.
func refresh() -> void:
	var worn := {}
	for slot: String in Wardrobe.worn(game.sim):
		worn[slot] = Wardrobe.look_of(Wardrobe.worn(game.sim)[slot])
	worn = game.together.settle.with_scarf("me", worn)
	var rosy := Kitchen.is_fed(game.sim, game.clock.now())
	var looks := HeadModels.tidy(game.sim.state.get("looks"))
	var now := "%s %s %s" % [worn, rosy, looks]
	if now != _shown:
		_shown = now
		game.person.looks = looks
		game.person.dress(worn, rosy)


## The page for choosing how you look, from the sewing basket or from Settings.
func open_looks() -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	game.crabs.book = LooksPage.new(game.crabs, game.hud._safe)
	game.hud.show_page(game.crabs.book)


## Back in the garden, in whatever was chosen.
func show_off() -> void:
	_flourish()
	game.person.be_glad(2.0)


## The person gives a small bounce, as a thing does when touched.
func _flourish() -> void:
	refresh()
	var person: PersonModel = game.person
	var out: Vector3 = person.get_parent().to_local(game.view.global_position) - person.position
	var round_to := person.rotation.y + wrapf(atan2(out.x, out.z) - person.rotation.y, -PI, PI)
	if not game.walker.is_walking():  # Round to whoever is watching, to be looked at.
		person.create_tween().tween_property(person, "rotation:y", round_to, 0.45).set_trans(Tween.TRANS_SINE)
	person.scale = Vector3(1.04, 0.86, 1.04)
	person.create_tween().tween_property(person, "scale", Vector3.ONE * 0.95, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.sound.effect("cloth", 1.0, 0.9)


# --- The line ---------------------------------------------------------------------------------------------------------


## Walks to the peg nearest the touch. Something on it goes on, and an empty one takes what was put on last.
func touch_line(line: Dictionary, at: Vector2) -> void:
	var node: Node3D = game.home.things[int(line.uid)]
	var hung := Wardrobe.on_line(game.sim, int(line.uid))
	var peg := -1
	var near := INF
	for i in Wardrobe.PEGS:
		# What hangs there is nearly always what they are after. Seen from its end the whole line is one place to touch, and
		# somebody trying on a shirt must not lose their coat to the peg beside it.
		var gap: float = game.screen_gap(node.global_transform * (ObjectModels.peg(i) - Vector3(0, 0.32, 0)), at) - (BARE if hung.has(i) else 0.0)
		if gap < near:
			near = gap
			peg = i
	if not hung.is_empty() and not hung.has(peg) and (near > PEG_REACH or not game.sim.seen("dressed")):  # On a post, or before they have ever tried anything on.
		peg = hung.keys()[0]
	var tile := Sim.tile_of(line)
	var cells: Array = game.sim.cells("washing_line", tile, int(line.turn))
	# The cell under that peg, whichever way round the line stands.
	var under: Vector3 = node.position + node.basis.orthonormalized() * ObjectModels.peg(peg)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return game.home.tile_middle(a).distance_squared_to(under) < game.home.tile_middle(b).distance_squared_to(under))
	var to: Array[Vector2i] = [cells[0]]
	game.walker.go(to, true, _at_peg.bind(int(line.uid), peg))


func _at_peg(line_uid: int, peg: int) -> void:
	var sim: Sim = game.sim
	if sim.by_uid(line_uid).is_empty():
		return
	var hung := Wardrobe.on_line(sim, line_uid)
	if not hung.has(peg) and Wardrobe.worn(sim).is_empty():
		game.hud.say(game.words.home.nothing_on, 2.6)
		return
	game.person.action = "tie"
	var errand: int = game.walker.errand
	await get_tree().create_timer(0.4).timeout
	if game.person.action != "tie" or errand != game.walker.errand:
		return  # Called away.
	game.person.action = ""
	var now: float = game.clock.now()
	hung = Wardrobe.on_line(sim, line_uid)
	if hung.has(peg):
		if Wardrobe.wear(sim, int(hung[peg].uid), now):
			game.hud.say(game.words.home.sunny, 2.6)
	else:
		Wardrobe.hang(sim, line_uid, peg, now)
	game.sound.effect("peg", 1.0, 0.6)
	game.buzz(0.2)
	game.home.refresh()
	_flourish()


# --- The basket -------------------------------------------------------------------------------------------------------


func touch_basket(basket: Dictionary) -> void:
	game.walker.go([Sim.tile_of(basket)] as Array[Vector2i], true, func() -> void:
		game.home.pop(int(basket.uid), 0.08, false)
		game.satchel.open("sewing"))


## Lays out what can be sewn, then flowers to dye with, then clothes to change into, then what needs more.
func fill(cloth: Cloth) -> void:
	var sim: Sim = game.sim
	var ready := []
	var later := []
	for id: String in Wardrobe.garments():
		var about := Wardrobe.about(id)
		if not about.has("cost") or not Patterns.knows(sim, id):
			continue
		var short := Wardrobe.short_of(sim, id)
		var cost: Dictionary = about.cost
		var under := "%d flowers" % int(cost.flower) if cost.has("flower") else Satchel.list(cost)
		var thing := {"kind": "sew", "id": id, "picture": picture(id, ""), "under": under, "name": short_name(about.name)}
		if short.is_empty():
			ready.append(thing)
		else:
			thing.short = "%d more flower%s" % [int(short.flower), "" if int(short.flower) == 1 else "s"] if short.has("flower") else Satchel.list(short) + " more"
			later.append(thing)
	cloth.things.append_array(ready)
	for id: String in sim.state.bag.gifts:
		if Wardrobe.dyes().has(id) and int(sim.state.bag.gifts[id]) > 0:
			cloth.things.append({"kind": "dye", "id": id, "picture": game.hud.thumbs.get("gift:" + id), "under": "for dyeing", "name": _first_up(game.content.plants.get(id, {}).get("gift", "flower"))})
	for at: String in ["basket", "worn"]:
		for item: Dictionary in Wardrobe.items(sim):
			if item.at == at:
				var worn := Wardrobe.look_of(item)
				cloth.things.append({"kind": "garment", "id": str(int(item.uid)), "picture": picture(worn.id, worn.dye),
					"under": "wearing" if at == "worn" else "in the basket", "name": short_name(Wardrobe.about(item.id).name)})
	cloth.things.append_array(later)
	cloth.pages.append({"kind": "looks", "id": "looks", "picture": game.hud.thumbs.get("looks"), "name": "How you look"})


static func short_name(called: String) -> String:
	return {"Patchwork jacket": "Jacket", "Flower crown": "Crown", "Fisher's jumper": "Jumper"}.get(called, called)


## Its picture, painting a dyed one the first time it is asked for.
func picture(id: String, dye: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	var key := Thumbs.wear_key(id, dye)
	if not pictures.has(key) and not pictures.is_empty():
		_paint(id, dye)
	return pictures.get(key, pictures.get(Thumbs.wear_key(id, "")))


func _paint(id: String, dye: String) -> void:
	await Thumbs.add_garment(game.hud.thumbs, game.look, self, id, dye)
	if game.hud.cloth.open and (game.satchel.mode == "sewing" or game.satchel.mode.begins_with("home:")):
		game.satchel.fill()


## A touch on something on the sewing cloth.
func act(thing: Dictionary) -> void:
	var sim: Sim = game.sim
	match thing.kind:
		"garment":
			var item := Wardrobe.by_uid(sim, int(thing.id))
			if item.is_empty():
				return
			if item.at == "worn":
				Wardrobe.take_off(sim, int(item.uid))
			else:
				Wardrobe.wear(sim, int(item.uid), game.clock.now())
			_flourish()
			game.satchel.fill()
		"sew":
			sew(thing.id)
		"dye":
			game.hud.say(game.words.home.dye, 4.0)


## Two or three seconds of needle and thread, and it is on.
func sew(id: String) -> void:
	var sim: Sim = game.sim
	var item := Wardrobe.sew(sim, id, game.clock.now())
	if item.is_empty():
		return
	game.hud.cloth.open = false
	game.satchel.linger = 3.2
	Wardrobe.wear(sim, int(item.uid), game.clock.now())
	var person: PersonModel = game.person
	person.action = "tie"
	var node := Node3D.new()
	game.home.add_child(node)
	var worn := Wardrobe.look_of(item)
	var part: MeshInstance3D = game.look.put_mesh(ClothesModels.hung(worn.id, worn.dye), node)
	part.position.y = 0.35
	node.position = person.position + Basis(Vector3.UP, person.rotation.y) * Vector3(0, 0.75, 0.62)
	node.rotation.y = person.rotation.y
	node.scale = Vector3.ONE * 0.05
	var t := node.create_tween()
	for i in 5:
		t.tween_callback(func() -> void:
			game.sound.effect("stitch", 1.0, 0.6)
			game.sound.effect("note", pow(2.0, [0, 4, 7, 9, 12][i] / 12.0), 0.4))
		t.tween_property(node, "scale", Vector3.ONE * 0.62 * (i + 1) / 5.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_property(node, "position", person.position + Vector3(0, 1.0, 0), 0.2)
	t.parallel().tween_property(node, "scale", Vector3.ONE * 0.2, 0.2)
	t.tween_callback(func() -> void:
		node.queue_free()
		if person.action == "tie":
			person.action = ""
		_flourish()
		game.buzz(0.4)
		game.hands.puff(person.global_position + Vector3(0, 0.6, 0), 0.7)
		game.hud.say(Wardrobe.about(id).name + ".", 2.0))


# --- Dyeing -----------------------------------------------------------------------------------------------------------


## Whatever the flower was let go over, worn or hanging, takes its colour.
func drop_dye(plant: String, at: Vector2) -> bool:
	var sim: Sim = game.sim
	var person: PersonModel = game.person
	var best := {}
	var near := DYE_REACH
	var spots := {"head": 1.5, "neck": 0.95, "body": 0.62, "feet": 0.12}
	for slot: String in Wardrobe.worn(sim):
		var gap: float = game.screen_gap(person.global_transform * Vector3(0, spots[slot], 0), at)
		if gap < near:
			near = gap
			best = Wardrobe.worn(sim)[slot]
	for line: Dictionary in sim.state.home.items:
		if line.id == "washing_line":
			var hung := Wardrobe.on_line(sim, int(line.uid))
			for peg: int in hung:
				var gap: float = game.screen_gap(game.home.things[int(line.uid)].global_transform * (ObjectModels.peg(peg) - Vector3(0, 0.32, 0)), at)
				if gap < near:
					near = gap
					best = hung[peg]
	if best.is_empty() or not Wardrobe.dye(sim, int(best.uid), plant):
		return false
	game.sound.play("water")
	game.buzz(0.25)
	game.home.refresh()
	if best.at == "worn":
		_flourish()
		person.flash()
	return true


static func _first_up(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
