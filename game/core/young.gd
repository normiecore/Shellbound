class_name Young
extends RefCounted
## The young of animals that live here. Somebody who has a name, whose favourite is known and who has had a few days of
## company lays in a clay nest that stands free. A warm hand on two days hatches it, and what comes out is raised like the
## little one that turned up alone (core/kin.gd), only quicker. One at a time, and nothing goes cold while nobody is there.
##
## It takes after both parents. One is the one at home. The other is of the colouring of its kind the player has met most
## often elsewhere, so whoever stops for a blue frog on a beach may one day have a blue one. The first has the other's markings and
## the temper of the one at home, the next the reverse, and so on in turn.
##
## Saved in state.kin as `egg`, {parent, kind, nature, t, days, day, done, told} or null, and `lays_utc`, when the next
## one is due once a nest is free, or null. The nest it lies in is marked `egg`, and keeps that in the satchel and wherever it is put.

const ONES := ["tree_frog", "water_dragon", "honeyeater"]  ## By their ids in content.json. The others have families elsewhere.
const KINDS := {"water_dragon": ["eastern", "gippsland"]}  ## Where not every colouring in wildlife.json is a family likeness.
const KNOWN := 4  ## Days somebody was kind to the parent.
const LAYS_IN := 900.0  ## Seconds after a nest is there for it.
const HATCHES := 2  ## Days with a warm hand.
const MOST := 6
const EACH := 2


static func egg(sim: Sim) -> Dictionary:
	var there: Variant = Kin.of(sim).get("egg")
	return there if there is Dictionary else {}


static func born(sim: Sim) -> Array:
	return Kin.of(sim).mine.filter(func(c: Dictionary) -> bool: return c.from == "born")


static func of(sim: Sim, c: Dictionary) -> Array:
	return born(sim).filter(func(b: Dictionary) -> bool: return b.parents.any(func(uid: Variant) -> bool: return int(uid) == int(c.uid)))


## Whoever would lay if there were a nest, or {}. Whoever has the fewest young goes first.
static func parent(sim: Sim) -> Dictionary:
	if born(sim).size() >= MOST or not Kin.little(sim).is_empty() or not Kin.makes_for(sim):
		return {}
	var out := {}
	for c: Dictionary in Kin.mine(sim):
		if c.from == "settled" and c.creature in ONES and c.name != "" and c.knows and int(c.shared) >= KNOWN:
			var n := of(sim, c).size()
			if n < EACH and (out.is_empty() or n < of(sim, out).size()):
				out = c
	return out


## The clay nest it lies in, or before that the one that is free for it, or {}. The one who came alone sleeps in the newest, so this
## is the oldest. Nobody climbs stairs to lay, but one that was carried up stays warm there.
static func nest(sim: Sim) -> Dictionary:
	return _in(sim, sim.state.home.items)


## Whether the garden has one, also while the player is in a room.
static func has_nest(sim: Sim) -> bool:
	return not _in(sim, Rooms.garden(sim).items).is_empty()


static func _in(sim: Sim, items: Array) -> Dictionary:
	if not egg(sim).is_empty():
		for item: Dictionary in items + sim.state.bag.stored_items:
			if _holds_egg(item):
				return item if item.has("tile") else {}
	var all: Array = items.filter(func(i: Dictionary) -> bool: return i.id == Kin.HOUSE.nest and i.get("look") is Dictionary and not House.is_up(Sim.tile_of(i)))
	return all[0] if all.size() > 1 and Kin.about(sim).all(func(c: Dictionary) -> bool: return c.from != "alone" or c.made.has("nest")) else {}


static func _holds_egg(item: Dictionary) -> bool:
	return item.id == Kin.HOUSE.nest and is_same(item.get("egg"), true) and item.get("look") is Dictionary


## This nest and no other has the egg in it, or with {} none has.
static func _mark(sim: Sim, with: Dictionary) -> void:
	for item: Dictionary in sim.state.home.items + sim.state.bag.stored_items:
		if item.id == Kin.HOUSE.nest:
			item.erase("egg")
	if not with.is_empty():
		with.egg = true


## Call with Kin.step.
static func step(sim: Sim, now: float) -> void:
	var k := Kin.of(sim)
	if not egg(sim).is_empty():
		if not nest(sim).is_empty() and not _holds_egg(nest(sim)):  # From an older build, or that nest is gone.
			_mark(sim, nest(sim))
			sim.dirty = true
		_warmed(sim, now)
		return
	var by := parent(sim)
	if by.is_empty() or nest(sim).is_empty():
		if k.get("lays_utc") != null:
			k.lays_utc = null
			sim.dirty = true
		return
	if k.get("lays_utc") == null:
		k.lays_utc = now + LAYS_IN
		sim.dirty = true
	elif now >= float(k.lays_utc):
		_lay(sim, by, now)


static func _lay(sim: Sim, by: Dictionary, now: float) -> void:
	var first := of(sim, by).size() % 2 == 0
	var other := other_kind(sim, by)
	Kin.of(sim).lays_utc = null
	_mark(sim, nest(sim))
	Kin.of(sim).egg = {"parent": int(by.uid), "kind": other if first else by.kind, "nature": Kin.nature_of(by) if first else other_nature(sim, by),
		"t": now, "days": 0, "day": Crabs.day_of(now), "done": false, "told": false}
	Kin._note(by, "egg", now)
	sim.dirty = true


## The colouring of the other parent: the one met most often, other than that of the one at home.
static func other_kind(sim: Sim, by: Dictionary) -> String:
	var met: Dictionary = Wildlife.of(sim).kinds.get(by.id, {})
	var out: String = by.kind
	var most := 0
	for each: Dictionary in Wildlife.all()[by.id].kinds:
		if each.id != by.kind and each.id in KINDS.get(by.id, [each.id]) and int(met.get(each.id, 0)) > most:
			most = int(met[each.id])
			out = each.id
	return out


static func other_nature(sim: Sim, by: Dictionary) -> String:
	var all := Face.NATURES.keys()
	var at := all.find(Kin.nature_of(by))
	return all[(at + 1 + absi(hash("%s %d" % [sim.state.save_id, int(by.uid)])) % (all.size() - 1)) % all.size()]


## A hand on it. Returns whether that was the first today.
static func warm(sim: Sim) -> bool:
	var e := egg(sim)
	if e.is_empty() or e.done:
		return false
	e.done = true
	sim.dirty = true
	return true


static func _warmed(sim: Sim, now: float) -> void:
	var e := egg(sim)
	var today := Crabs.day_of(now)
	if e.day == today:
		return
	e.day = today
	e.days = int(e.days) + int(e.done)
	e.done = false
	sim.dirty = true
	if int(e.days) >= HATCHES and not nest(sim).is_empty():
		_hatch(sim, e, now)


static func _hatch(sim: Sim, e: Dictionary, now: float) -> void:
	var by := Kin.by_uid(sim, int(e.parent))
	Kin.of(sim).egg = null
	_mark(sim, {})
	if by.is_empty():
		return
	var c := Kin._new(sim, by.id, "born", now, {"creature": by.creature, "kind": e.kind, "nature": e.nature, "parents": [int(by.uid)], "age": "little"})
	Kin._note(by, "hatched", now)
	Kin._tell(sim, c, "born")


## The phone's clock has been put back.
static func shift(sim: Sim, by: float) -> void:
	var k := Kin.of(sim)
	if k.get("lays_utc") != null:
		k.lays_utc = float(k.lays_utc) + by
	var e := egg(sim)
	if not e.is_empty():
		var now: float = sim.state.last_seen_utc + by
		e.t = minf(float(e.t), now)
		if e.day > Crabs.day_of(now):
			e.day = Crabs.day_of(now)


static func mend(k: Dictionary, said: PackedStringArray) -> void:
	var e: Variant = k.get("egg")
	if e != null and not (e is Dictionary and Mend.is_number(e.get("parent")) and e.get("kind") is String):
		said.append("kin.egg")
		k.egg = null
	elif e != null:
		Mend._fill(e, {"parent": 0, "kind": "", "nature": "", "t": 0.0, "days": 0, "day": "", "done": false, "told": false}, "kin.egg", said)
	if k.get("lays_utc") != null and not Mend.is_number(k.lays_utc):
		said.append("kin.lays_utc")
		k.lays_utc = null
