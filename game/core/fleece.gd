class_name Fleece
extends RefCounted
## Where what is knitted with comes from. Each material in data/knitting.json has a way of its own, and every way is sure:
##   wool     tufts of it hang on the bushes and long grass that grow back ashore, and those with fur leave some when stroked
##   cotton   a plant, once it has opened: its seedlings turn up ashore, and what is picked from it is spun like the rest
##   merino   from somebody who was given something knitted, when its three days are over. Before it opens they leave wool
##   tweed    spun at the basket from three other balls (Knitted.spin_tweed)
##   down     from those who know the player well, when they're stroked
##   silk     as merino, from those with a name
## Nothing is there before somebody has a knitting basket. In state.quiet.knitting, brushed: {day, who} is who was stroked today.

const TUFT := 10  ## Rows of wool on one bush,
const STROKED := 10  ## from one animal, once a day,
const DOWN := 20  ## of down, from one who knows the player well,
const THANKS := {"wool": 20, "merino": 40, "silk": 40}  ## and in return for something knitted.
const A_HEAD := 20  ## Rows in one head of cotton.
const COTTON := "cotton"
const KNOWS := 4  ## Shared days before somebody gives down.
const FURRY := ["quokka", "flying_fox", "wombat"]
const BUSHES := ["patch_flower", "patch_grass"]


static func has_basket(sim: Sim) -> bool:
	return sim.stored_count("knitting_basket") > 0 or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == "knitting_basket")


static func is_open(sim: Sim, of: String) -> bool:
	return has_basket(sim) and of in Knitted.open_materials(Knitted.kept(sim))


# --- Ashore -----------------------------------------------------------------------------------------------------------


## Whether a tuft hangs on this one whenever there is something to take from it. Never on what the player planted.
static func has_tuft(sim: Sim, place: String, id: String) -> bool:
	return id in BUSHES and not Wild.is_own(sim, place, id) and has_basket(sim)


## Call when something was taken from it. Returns the rows of wool that came with it.
static func take_tuft(sim: Sim, place: String, id: String) -> int:
	if not has_tuft(sim, place, id):
		return 0
	Knitted.collect(sim, Knitted.part(sim), Knitted.WOOL, TUFT)
	return TUFT


## Whether seedlings of a plant turn up at all yet.
static func grows(sim: Sim, plant: String) -> bool:
	return plant != COTTON or is_open(sim, COTTON) or has_cotton(sim)


static func has_cotton(sim: Sim) -> bool:
	return sim.state.bag.seeds.has(COTTON) or sim.state.home.plants.any(func(p: Dictionary) -> bool: return p.id == COTTON)


## The first seedling of cotton comes with the next tide wherever the player is, so that it isn't a matter of luck.
static func is_due(sim: Sim) -> bool:
	return is_open(sim, COTTON) and not has_cotton(sim)


# --- From those who live there ----------------------------------------------------------------------------------------


## What somebody leaves when they're stroked: {material: rows}, once a day each. `c` is one of core/kin.gd.
static func stroke(sim: Sim, c: Dictionary, now: float) -> Dictionary:
	if not has_basket(sim):
		return {}
	var k := Knitted.part(sim)
	var today := Crabs.day_of(now)
	if k.get("brushed", {}).get("day") != today:
		k.brushed = {"day": today, "who": []}
	var who := Kin.key(c)
	if who in k.brushed.who:
		return {}
	var out := {}
	if c.id in FURRY:
		out[Knitted.WOOL] = STROKED
	if is_open(sim, "down") and int(c.shared) >= KNOWS and c.id != "tree_frog" and c.id != "water_dragon":
		out.down = DOWN
	if out.is_empty():
		return {}
	k.brushed.who.append(who)
	for of: String in out:
		Knitted.collect(sim, k, of, out[of])
	return out


## Somebody whose present is no longer new leaves something for it by the basket, once for each present.
static func step(sim: Sim, now: float) -> void:
	for item: Dictionary in Wardrobe.items(sim):
		if item.at != "friend" or not Knitted.is_knitted(item.id) or item.get("given_utc") == null or item.get("thanked", false) or Knitted.ready_utc(item, now) > 0.0:
			continue
		item.thanked = true
		var of := thanks_from(sim, str(item.who))
		Knitted.collect(sim, Knitted.part(sim), of, THANKS[of])
		sim.happened.emit("thanks", "%s|%s" % [of, item.who])


static func thanks_from(sim: Sim, who: String) -> String:
	if who.begins_with("named:") and is_open(sim, "silk"):
		return "silk"
	return "merino" if is_open(sim, "merino") else Knitted.WOOL


# --- All there is -----------------------------------------------------------------------------------------------------


## Rows in what was picked and still lies in the satchel as cotton heads.
## Rows in so many of what was picked from a plant, for the word that comes with it: {material: rows}.
static func of_heads(plant: String, n: int) -> Dictionary:
	return {COTTON: n * A_HEAD} if plant == COTTON else {}


static func in_heads(sim: Sim) -> int:
	return int(sim.state.bag.gifts.get(COTTON, 0)) * A_HEAD


## What there is of a material that isn't spun, with the heads of cotton that lie among the picked things. They stay there until
## they are spun, because a head of cotton can be given away or stood in a vase as well.
static func raw(sim: Sim, of: String) -> int:
	return Knitted.raw(Knitted.kept(sim), of) + (in_heads(sim) if of == COTTON else 0)


## As many heads as one ball takes come to the basket. Call just before it is spun.
static func pull_heads(sim: Sim, of: String) -> void:
	var k := Knitted.part(sim)
	while of == COTTON and Knitted.raw(k, COTTON) < Knitted.BALL and in_heads(sim) > 0:
		sim.give_away(COTTON)
		Knitted.collect(sim, k, COTTON, A_HEAD)


## What was spun just now is loose again: cotton as heads.
static func loosen(sim: Sim, of: String, rows: int) -> void:
	if of == COTTON:
		var heads := rows / A_HEAD
		if heads > 0:
			sim.state.bag.gifts[COTTON] = int(sim.state.bag.gifts.get(COTTON, 0)) + heads
		rows -= heads * A_HEAD
	if rows > 0:
		Knitted.collect(sim, Knitted.part(sim), of, rows)


static func have(sim: Sim) -> int:
	return Knitted.have(Knitted.kept(sim)) + in_heads(sim)


## How far along the pattern somebody is collecting for is: {what, have, need}, or {}.
static func wish(sim: Sim) -> Dictionary:
	var what: String = str(Knitted.kept(sim).get("wish", ""))
	if what == "" or not Knitted.is_knitted(what):
		return {}
	var need := Knitted.rows_of(what)
	return {"what": what, "have": mini(have(sim), need), "need": need}


# --- A damaged home ---------------------------------------------------------------------------------------------------


static func mend(k: Dictionary, said: PackedStringArray) -> void:
	if not k.has("brushed"):
		return
	var b: Variant = k.brushed
	if not b is Dictionary or not b.get("day") is String or not b.get("who") is Array:
		said.append("quiet.knitting.brushed")
		k.erase("brushed")
		return
	var good: Array = b.who.filter(func(w: Variant) -> bool: return w is String)
	if good.size() < b.who.size():
		said.append("quiet.knitting.brushed.who")
		b.who = good
