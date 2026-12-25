class_name Inner
extends RefCounted
## Walls inside a house, that make one room into several: in a hut, a cottage or a room that was drawn. Each is a piece as
## long as a tile that lies on the line between two, like edging (core/rims.gd), and it can be a wall or a doorway:
## `look.door` is true for one the player opened. Nobody can shut a part of the house off: the last piece that would is a
## doorway by itself. What is worked out here goes into House.plan() as `inner`, so everybody who walks knows of it.

const ID := "inner_wall"


static func is_wall(id: String) -> bool:
	return id == ID


## Whether the line on this side of a tile is inside a room, with floor of the same room on both sides.
static func is_inside(sim: Sim, tile: Vector2i, turn: int) -> bool:
	var beyond: Vector2i = tile + Rims.SIDES[posmod(turn, 4)]
	var level := sim.terrace_of(tile)
	if Content.ROOM_RECTS.has(level):
		return Content.rect_of(level).has_point(beyond)
	var tiles: Dictionary = House.map(sim)
	return tiles.has(tile) and tiles.has(beyond) and tiles[tile].wall != "" and tiles[beyond].wall != "" and sim.terrace_of(beyond) == level


static func fits(sim: Sim, tile: Vector2i, turn: int, ignore_uid := -1) -> bool:
	return is_inside(sim, tile, turn) and Rims.fits(sim, tile, turn, ignore_uid)


## "wall", "door" or "" for what is on this side of a tile.
static func kind_at(sim: Sim, tile: Vector2i, turn: int) -> String:
	return House.plan(sim).inner.get(Rims.line(tile, turn), "")


## Pieces with no room round them any more.
static func astray(sim: Sim) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return is_wall(i.id) and not is_inside(sim, Sim.tile_of(i), int(i.turn)))


## What hangs on either side of these pieces.
static func hung_on(sim: Sim, walls: Array) -> Array:
	var lines := {}
	for wall: Dictionary in walls:
		if is_wall(wall.get("id", "")) and wall.has("tile"):
			lines[Rims.line(Sim.tile_of(wall), int(wall.turn))] = true
	if lines.is_empty():
		return []
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return Hanging.is_on_wall(sim, i) and lines.has(Rims.line(Sim.tile_of(i), int(i.turn))))


## Opens a wall, or fills a doorway. Returns "wall" or "door" for what it is now, or "only" if it is the only way into some
## part of the house, and then nothing has changed.
static func change(sim: Sim, wall: Dictionary) -> String:
	var line := Rims.line(Sim.tile_of(wall), int(wall.turn))
	var before: Dictionary = House.plan(sim).inner
	var pieces := Rims.all(sim)
	for l: Vector3i in before:  # One that was open by itself is one somebody has seen, and stays.
		if before[l] == "door":
			_open(pieces[l], true)
	var opens: bool = before.get(line, "") == "wall"
	_open(wall, opens)
	House.forget()
	sim.dirty = true
	if opens:
		return "door"
	if House.plan(sim).inner.values().count("door") < before.values().count("door") and House.plan(sim).inner.get(line, "") == "wall":
		return "wall"
	_open(wall, true)
	House.forget()
	return "only"


static func _open(wall: Dictionary, on: bool) -> void:
	if not wall.get("look") is Dictionary:
		wall.look = {}
	wall.look.door = on


## What each piece is, by its line, for House.plan(). `rooms` are the tiles of each room, and `ways` those that somebody
## comes in by: beside a door, or where stairs come up.
static func work_out(sim: Sim, rooms: Array, ways: Dictionary) -> Dictionary:
	var pieces := {}
	for item: Dictionary in sim.state.home.items:
		if is_wall(item.id) and item.has("tile"):
			pieces[Rims.line(Sim.tile_of(item), int(item.turn))] = item
	var out := {}
	if pieces.is_empty():
		return out
	var hung := {}
	for place: Array in Hanging.all(sim):
		hung[Rims.line(place[0], place[1])] = true
	for room: Array in rooms:
		var tiles := {}
		for t: Vector2i in room:
			tiles[t] = true
		for t: Vector2i in room:
			for side in [1, 2]:
				var line := Rims.line(t, side)
				if pieces.has(line) and tiles.has(t + Rims.SIDES[side]):
					var look: Variant = pieces[line].get("look")
					out[line] = "door" if look is Dictionary and look.get("door") is bool and look.door else "wall"
		var from: Array = room.filter(func(t: Vector2i) -> bool: return ways.has(t))
		var reached := _spread({}, from if not from.is_empty() else [room[0]], tiles, out)
		while reached.size() < tiles.size():
			var best: Variant = null
			var most := -INF
			for t: Vector2i in reached:
				for side in 4:
					var line := Rims.line(t, side)
					if out.get(line, "") == "wall" and not reached.has(t + Rims.SIDES[side]):
						var worth := float(pieces[line].uid) - (1e9 if hung.has(line) else 0.0) - (1e6 if not (sim.item_at(t).is_empty() and sim.item_at(t + Rims.SIDES[side]).is_empty()) else 0.0)
						if worth > most:
							most = worth
							best = [line, t + Rims.SIDES[side]]
			if best == null:
				break
			out[best[0]] = "door"
			reached = _spread(reached, [best[1]], tiles, out)
	return out


static func _spread(reached: Dictionary, from: Array, tiles: Dictionary, kinds: Dictionary) -> Dictionary:
	var next := from.duplicate()
	for t: Vector2i in next:
		reached[t] = true
	while not next.is_empty():
		var t: Vector2i = next.pop_back()
		for side in 4:
			var to: Vector2i = t + Rims.SIDES[side]
			if tiles.has(to) and not reached.has(to) and kinds.get(Rims.line(t, side), "") != "wall":
				reached[to] = true
				next.append(to)
	return reached


## The part of a room round a tile, up to the walls and doorways inside it. All of the room if there are none.
static func part_round(sim: Sim, tile: Vector2i) -> Dictionary:
	var inner: Dictionary = House.plan(sim).inner
	var tiles := {}
	var level := sim.terrace_of(tile)
	if Content.ROOM_RECTS.has(level):
		for t: Vector2i in sim.tiles_of(level):
			tiles[t] = true
	else:
		for room: Array in House.plan(sim).rooms:
			if tile in room:
				for t: Vector2i in room:
					tiles[t] = true
	if not tiles.has(tile):
		return {}
	var shut := {}
	for line: Vector3i in inner:
		shut[line] = "wall"
	return _spread({}, [tile], tiles, shut)
