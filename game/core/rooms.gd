class_name Rooms
extends RefCounted
## The rooms inside the huts and cottages. A house gets its number, `house.room`, the first time somebody goes in, and
## keeps it in the satchel and wherever it is put. The room is saved in state.rooms under that number, and is written like
## state.home: {items, plants, terraces, next_uid}, with "style" for its walls. While the player is in it, it stands in
## place of state.home, so everything that works in the garden works there too, and the garden waits in sim.outdoors.
## The garden's own rules (animals, wonders, more ground) only ever see the garden.

const ROOMS := true  ## False puts back the houses that are only looked into.
const MOST := 4
const LEVELS := {"hut": "room_hut", "cottage": "room_cottage"}  ## Which kind of room each house has.
const STYLES := ["boards", "shells", "cabin"]
const TOO_BIG := ["hut", "cottage"]  ## Nobody can put a house in a house.


static func all(sim: Sim) -> Dictionary:
	return sim.state.get("rooms", {})


## Called when a home is opened. Anything that makes no sense is put right, and nothing the player made is lost.
static func ensure(sim: Sim) -> void:
	sim.outdoors = {}
	if not sim.state.get("rooms") is Dictionary:
		sim.state.rooms = {}
	for n: String in sim.state.rooms.keys():
		var room: Variant = sim.state.rooms[n]
		if not n.is_valid_int() or not room is Dictionary or not room.get("items") is Array or not room.get("plants") is Array \
				or not room.get("terraces") is Array or room.terraces.size() != 1 or room.terraces[0] not in LEVELS.values():
			sim.state.rooms.erase(n)
			continue
		for list: Array in [room.items, room.plants]:
			for i in range(list.size() - 1, -1, -1):
				var thing: Variant = list[i]
				if not thing is Dictionary or not thing.get("id") is String or not Mend.is_number(thing.get("uid")) or not Mend.is_number(thing.get("turn", 0)) or not thing.get("tile") is Array \
						or thing.tile.size() != 2 or not thing.tile.all(Mend.is_number):
					list.remove_at(i)
					if thing is Dictionary and thing.get("id") is String:  # It goes into the satchel, or its seed does.
						if is_same(list, room.items):
							for key: String in ["uid", "tile", "turn", "on"]:
								thing.erase(key)
							sim.state.bag.stored_items.append(thing)
						else:
							sim.state.bag.seeds[thing.id] = int(sim.state.bag.seeds.get(thing.id, 0)) + 1
	sweep(sim)


static func has_room(house: Dictionary) -> bool:
	return int(house.get("room", 0)) > 0


## The number of this house's room, making one if it has none yet. 0 when there are as many as there can be.
static func number_of(sim: Sim, house: Dictionary) -> int:
	if not ROOMS or not LEVELS.has(house.get("id", "")):
		return 0
	var n := int(house.get("room", 0))
	if n > 0 and all(sim).has(str(n)):
		return n
	sweep(sim)
	for i in range(1, MOST + 1):
		if not all(sim).has(str(i)):
			house.room = i
			sim.state.get_or_add("rooms", {})[str(i)] = {"items": [], "plants": [], "terraces": [LEVELS[house.id]], "next_uid": 1, "style": 0}
			_leave_something(sim, sim.state.rooms[str(i)])
			sim.dirty = true
			return i
	return 0


## Whoever built the house left a bed-roll in the corner.
static func _leave_something(sim: Sim, room: Dictionary) -> void:
	if not sim.content.objects.has("bed_roll"):
		return
	var corner := Content.rect_of(room.terraces[0]).position
	room.items.append({"id": "bed_roll", "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [corner.x, corner.y], "turn": 0,
			"placed_utc": sim.state.last_seen_utc, "placed_at": sim.state.crab.place, "memory": "here_before"})


## The room of a house that is gone for good is cleared into the satchel. What grew there leaves its seed.
static func sweep(sim: Sim) -> void:
	var used := {}
	for house: Dictionary in garden(sim).items + sim.state.bag.stored_items:
		if has_room(house):
			used[str(int(house.room))] = true
	for n: String in all(sim).keys():
		if used.has(n) or is_same(all(sim)[n], sim.state.home):
			continue
		var room: Dictionary = all(sim)[n]
		for item: Dictionary in room.items.duplicate():
			sim.put_away(item, room)
		for plant: Dictionary in room.plants:
			sim.state.bag.seeds[plant.id] = int(sim.state.bag.seeds.get(plant.id, 0)) + 1
		sim.state.rooms.erase(n)
		sim.dirty = true


# --- Which of them counts ------------------------------------------------------------------------------------------------


static func garden(sim: Sim) -> Dictionary:
	return sim.state.home if sim.outdoors.is_empty() else sim.outdoors


static func is_inside(sim: Sim) -> bool:
	return not sim.outdoors.is_empty()


static func enter(sim: Sim, n: int) -> void:
	var room: Dictionary = all(sim)[str(n)]
	sim.outdoors = sim.state.home
	room.next_uid = sim.outdoors.next_uid
	sim.state.home = room


static func leave(sim: Sim) -> void:
	if not is_inside(sim):
		return
	sim.outdoors.next_uid = maxi(int(sim.outdoors.next_uid), int(sim.state.home.next_uid))
	sim.state.home = sim.outdoors
	sim.outdoors = {}


## Lets the garden count for a moment while somebody is in a room. Returns the room, for step_in(), or {}.
static func step_out(sim: Sim) -> Dictionary:
	var room: Dictionary = sim.state.home if is_inside(sim) else {}
	leave(sim)
	return room


static func step_in(sim: Sim, room: Dictionary) -> void:
	if room.is_empty():
		return
	sim.outdoors = sim.state.home
	room.next_uid = sim.outdoors.next_uid
	sim.state.home = room


## Everything in the garden and in every room, for whatever asks what there is rather than where it stands.
static func items(sim: Sim) -> Array:
	var out: Array = garden(sim).items.duplicate()
	for room: Dictionary in all(sim).values():
		out.append_array(room.items)
	return out


static func plants(sim: Sim) -> Array:
	var out: Array = garden(sim).plants.duplicate()
	for room: Dictionary in all(sim).values():
		out.append_array(room.plants)
	return out


## The state as it is saved, copied and shown to friends: always with the garden for a home.
static func whole(sim: Sim) -> Dictionary:
	if not is_inside(sim):
		return sim.state
	sim.outdoors.next_uid = maxi(int(sim.outdoors.next_uid), int(sim.state.home.next_uid))
	var out := sim.state.duplicate()
	out.home = sim.outdoors
	return out
