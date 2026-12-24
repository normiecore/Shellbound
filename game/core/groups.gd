class_name Groups
extends RefCounted
## Things that are moved together: a rug with what stands on it, or a whole run of fence. A move is {thing, tile, turn}.
## Plants go wherever the pot they are in goes, and need no move of their own.

const JOINING := ["fence", "wall", "path", "hedge", "deck", "border", "edging", "boardwalk"]


## Whether pieces of this are meant to stand in a row. A data file can say so itself with "joins": true or false.
static func joins(content: Content, id: String) -> bool:
	var about: Dictionary = content.objects.get(id, {})
	if about.has("joins"):
		return about.joins
	return int(about.get("gives", 1)) > 1 or Array(id.split("_")).any(func(word: String) -> bool: return word in JOINING)


## A thing and everything of its kind that it touches, side by side, the thing itself first.
static func run_of(sim: Sim, thing: Dictionary) -> Array:
	var on := {}
	for item: Dictionary in sim.state.home.items:
		if item.id == thing.id:
			for cell in cells(sim, item):
				on[cell] = item
	var out := [thing]
	var i := 0
	while i < out.size():
		for cell in cells(sim, out[i]):
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Dictionary = on.get(cell + way, {})
				if not next.is_empty() and sim.terrace_of(cell) == sim.terrace_of(cell + way) and not _has(out, next):
					out.append(next)
		i += 1
	return out


## By uid, because comparing two things looks at everything in them.
static func _has(list: Array, thing: Dictionary) -> bool:
	return list.any(func(t: Dictionary) -> bool: return int(t.uid) == int(thing.uid))


## What stands with all of its feet on these rugs or paths.
static func standing_on(sim: Sim, grounds: Array) -> Array:
	var under := {}
	for thing: Dictionary in grounds:
		if sim.content.is_ground(thing.id):
			for cell in cells(sim, thing):
				under[cell] = true
	if under.is_empty():
		return []
	return sim.state.home.items.filter(func(item: Dictionary) -> bool:
		return sim.content.layer_of(item.id) == Content.SOLID and not _has(grounds, item) and cells(sim, item).all(func(c: Vector2i) -> bool: return under.has(c)))


static func cells(sim: Sim, thing: Dictionary) -> Array[Vector2i]:
	return sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0)))


## Where `thing` ends up when `lead` goes from where it is to `tile` and `turn` and takes it along.
static func along(sim: Sim, lead: Dictionary, thing: Dictionary, tile: Vector2i, turn: int) -> Dictionary:
	if int(lead.uid) == int(thing.uid):
		return {"thing": thing, "tile": tile, "turn": turn}
	var by := posmod(turn - int(lead.turn), 4)
	var gap := _middle(sim, thing.id, Sim.tile_of(thing), int(thing.turn)) - _middle(sim, lead.id, Sim.tile_of(lead), int(lead.turn))
	for i in by:
		gap = Vector2(-gap.y, gap.x)
	var to := (int(thing.turn) + by) % 4
	var corner := _middle(sim, lead.id, tile, turn) + gap - Vector2(sim.content.size_of(thing.id, to) - Vector2i.ONE) * 0.5
	return {"thing": thing, "tile": Vector2i(corner.round()), "turn": to}


static func _middle(sim: Sim, id: String, tile: Vector2i, turn: int) -> Vector2:
	return Vector2(tile) + Vector2(sim.content.size_of(id, turn) - Vector2i.ONE) * 0.5


## What is in the way of these things: {tile: true} for each layer, leaving out the things themselves. Work it out once
## and ask fits() as often as needed.
static func in_the_way(sim: Sim, things: Array) -> Dictionary:
	var out := {"solid": {}, "ground": {}, "plant": {}}
	var own := {}
	for thing: Dictionary in things:
		own[int(thing.uid)] = true
	var stay := {}  # Cells of whatever is going. A plant there goes along in its pot, or stands on the rug already.
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) in [Content.LAND, Content.RIM, Content.SURFACE, Content.HOUSE]:
			continue
		var layer: String = "ground" if sim.content.is_ground(item.id) else "solid"
		for cell in cells(sim, item):
			if own.has(int(item.uid)):
				stay[cell] = true
			else:
				out[layer][cell] = true
	for plant: Dictionary in sim.state.home.plants:
		if not stay.has(Sim.tile_of(plant)):
			out.plant[Sim.tile_of(plant)] = true
	return out


static func fits(sim: Sim, way: Dictionary, moves: Array) -> bool:
	for m: Dictionary in moves:
		var layer: Dictionary = way.ground if sim.content.is_ground(m.thing.id) else way.solid
		var level := sim.terrace_of(m.tile)
		for cell in sim.cells(m.thing.id, m.tile, m.turn):
			if level == "" or sim.terrace_of(cell) != level or not sim.takes(m.thing.id, cell) or layer.has(cell) or way.plant.has(cell):
				return false
		if not Rims.under(sim, sim.cells(m.thing.id, m.tile, m.turn)).is_empty():
			return false
	return true


## Puts them all where they are going at once. Ask fits() first.
static func move(sim: Sim, moves: Array) -> void:
	var plants := []
	for m: Dictionary in moves:
		if sim.content.is_planter(m.thing.id):
			var was := sim.own_cells(m.thing.id, Sim.tile_of(m.thing), int(m.thing.turn))
			var to := sim.own_cells(m.thing.id, m.tile, m.turn)
			for i in was.size():
				var plant := sim.plant_at(was[i])
				if not plant.is_empty():
					plants.append([plant, to[i]])
	Land.forget()
	for m: Dictionary in moves:
		m.thing.tile = [m.tile.x, m.tile.y]
		m.thing.turn = m.turn
	for p: Array in plants:
		p[0].tile = [p[1].x, p[1].y]
	sim.dirty = true
