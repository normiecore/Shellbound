class_name GuestBook
extends RefCounted
## The guest book: a page for each time a friend was here, and a copy of every page the player left at a friend's.
## A page is written with a picture and a line, both chosen from the lists in data/friends.json, never typed. Whoever lives
## there can press a picture beside it, which the friend sees when they next come by. Pages are nobody else's business, so
## they never go to other visitors (Friends.for_friends leaves them out).
##
## Saved in state.guests as {pages, left, next_uid}, once there is something to save:
##   pages   {uid, t, who, crab, did, stamp, line, n, answer, read}. `who` is a name as core/friends.gd keeps it, `did` what
##           they did here, and `n` a number their phone made up for the page, so that an answer finds its way back to it.
##   left    {n, t, who, stamp, line, answer}: `who` is whose home it was at.

const BOOK := "guest_book"
const MOST_PAGES := 100  ## The oldest go first, those nobody wrote on before the others.
const LATEST := 8  ## The last pages may belong to somebody who is here now, so they stay.
const MOST_LEFT := 40
const MOST_ASKED := 12  ## Pages of the player's that a friend's phone is asked about.
const SAME_VISIT := 6.0 * 3600.0
const DID := ["water", "parcel", "pot", "build", "sew"]
const LARGEST := 2147483646


static func stamps() -> Array:
	return Friends._data.guest_book.stamps


static func lines() -> Array:
	return Friends._data.guest_book.lines


static func stamp(id: Variant) -> String:
	return id if id is String and Friends._find(stamps(), id) != "" else ""


static func stamp_name(id: String) -> String:
	return Friends._find(stamps(), id)


static func line(id: Variant) -> String:
	return id if id is String and Friends._find(lines(), id) != "" else ""


static func line_text(id: String) -> String:
	return Friends._find(lines(), id)


static func of(sim: Sim) -> Dictionary:
	var g: Dictionary = sim.state.get_or_add("guests", {})
	g.merge({"pages": [], "left": [], "next_uid": 1})
	return g


static func _kept(sim: Sim, list: String) -> Array:
	return sim.state.get("guests", {}).get(list, [])


static func pages(sim: Sim) -> Array:
	return _kept(sim, "pages")


static func left(sim: Sim) -> Array:
	return _kept(sim, "left")


static func has_any(sim: Sim) -> bool:
	return not pages(sim).is_empty() or not left(sim).is_empty()


## Whether somebody has written something that hasn't been read. The book lies open until then.
static func is_new(sim: Sim) -> bool:
	return pages(sim).any(func(p: Dictionary) -> bool: return not p.read)


static func read_all(sim: Sim) -> void:
	for p: Dictionary in pages(sim):
		if not p.read:
			p.read = true
			sim.dirty = true


# --- The book itself ----------------------------------------------------------------------------------------------


static func is_here(sim: Sim) -> bool:
	return sim.stored_count(BOOK) > 0 or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == BOOK)


## The first time friends can come there is one, on the free ground nearest to `near`, or in the satchel if there is none.
## Returns it, or {} if there was one already.
static func set_out(sim: Sim, near: Vector2i, now: float, avoid := {}) -> Dictionary:
	if is_here(sim):
		return {}
	var item := {"id": BOOK, "from_place": sim.state.crab.place, "skin": null}
	var tile: Variant = Friends.room_for(sim, BOOK, near, avoid)
	if tile == null:
		sim.state.bag.stored_items.append(item)
	else:
		item.merge({"uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0, "placed_utc": now, "placed_at": sim.state.crab.place, "memory": null})
		sim.state.home.items.append(item)
	sim.dirty = true
	return item


# --- Pages of those who came --------------------------------------------------------------------------------------


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for p: Dictionary in pages(sim):
		if int(p.uid) == uid:
			return p
	return {}


## The page that somebody's phone knows by this number, or {}.
static func numbered(sim: Sim, n: int) -> Dictionary:
	for p: Dictionary in pages(sim):
		if n > 0 and int(p.n) == n:
			return p
	return {}


## The last page of somebody who was here in the last few hours and has not written on it. One visit while the player is out
## may be told in several notes.
static func lately(sim: Sim, who: String, now: float, written := false) -> Dictionary:
	var latest := pages(sim).slice(-LATEST)
	latest.reverse()
	for p: Dictionary in latest:
		if p.who == who and (written or p.stamp == "") and absf(now - float(p.t)) < SAME_VISIT:
			return p
	return {}


## Somebody has come. Their page says so by itself, whether or not they write on it.
static func begin(sim: Sim, who: String, crab: String, now: float) -> Dictionary:
	var g := of(sim)
	var page := {"uid": int(g.next_uid), "t": now, "who": Friends.known_name(who), "crab": crab if sim.crabs.kinds.has(crab) else "", "did": [], "stamp": "", "line": "",
		"n": 0, "answer": "", "read": true}
	g.next_uid = page.uid + 1
	g.pages.append(page)
	while g.pages.size() > MOST_PAGES:
		var plain: int = g.pages.slice(0, -LATEST).find_custom(func(p: Dictionary) -> bool: return p.stamp == "")
		g.pages.remove_at(maxi(plain, 0))
	sim.dirty = true
	return page


static func did(sim: Sim, page: Dictionary, what: String) -> void:
	if what in DID and what not in page.did:
		page.did.append(what)
		sim.dirty = true


## What a friend wrote, as their phone sent it. False if it makes no sense here, or is what stands there already.
static func write(sim: Sim, page: Dictionary, with: Dictionary) -> bool:
	var s := stamp(with.get("s"))
	var n := number(with.get("n"))
	if s == "" or n == 0 or page.stamp == s and page.line == line(with.get("l")) and int(page.n) == n:
		return false
	page.merge({"stamp": s, "line": line(with.get("l")), "n": n, "answer": "", "read": false}, true)
	sim.dirty = true
	return true


static func number(n: Variant) -> int:
	var out := Friends.whole(n)
	return out if out > 0 and out <= LARGEST else 0


static func answer(sim: Sim, page: Dictionary, with: String) -> void:
	if page.stamp != "":  # There is nothing to answer on a page without one.
		page.answer = stamp(with)
		sim.dirty = true


static func take_out(sim: Sim, page: Dictionary) -> void:
	of(sim).pages.erase(page)
	sim.dirty = true


## The answers to these pages, for whoever knows their numbers: [{n, s}].
static func answers_to(sim: Sim, numbers: Variant) -> Array:
	var asked := Friends._list(numbers).slice(0, MOST_ASKED).map(number)
	return pages(sim).filter(func(p: Dictionary) -> bool: return p.answer != "" and int(p.n) > 0 and int(p.n) in asked).map(func(p: Dictionary) -> Dictionary: return {"n": int(p.n), "s": p.answer})


# --- Pages the player left ----------------------------------------------------------------------------------------


static func new_number() -> int:
	return randi_range(1, LARGEST)


## Keeps what was written at a friend's. Writing again during the same visit changes the page that is there.
static func leave(sim: Sim, n: int, who: String, s: String, l: String, now: float) -> void:
	var g := of(sim)
	g.left = g.left.filter(func(p: Dictionary) -> bool: return int(p.n) != n)
	g.left.append({"n": n, "t": now, "who": Friends.known_name(who), "stamp": stamp(s), "line": line(l), "answer": ""})
	g.left = g.left.slice(-MOST_LEFT)
	sim.dirty = true


## A page never reached them. What their book said before is what was left there, if it said anything.
static func not_left(sim: Sim, n: int, before: Dictionary) -> void:
	var page := left_as(sim, n)
	if before.is_empty():
		of(sim).left.erase(page)
	else:
		page.merge({"stamp": before.s, "line": before.l}, true)
	sim.dirty = true


static func left_as(sim: Sim, n: int) -> Dictionary:
	for p: Dictionary in left(sim):
		if int(p.n) == n:
			return p
	return {}


## The numbers of the last pages left with somebody of this name, which is all their phone is asked about.
static func numbers_for(sim: Sim, who: String) -> Array:
	return left(sim).filter(func(p: Dictionary) -> bool: return p.who == who).slice(-MOST_ASKED).map(func(p: Dictionary) -> int: return int(p.n))


## An answer to one of them. Returns the page if it is news, or {}.
static func hear(sim: Sim, with: Variant) -> Dictionary:
	if not with is Dictionary:
		return {}
	var s := stamp(with.get("s"))
	var page := left_as(sim, number(with.get("n")))
	if s == "" or page.is_empty() or page.answer == s:
		return {}
	page.answer = s
	sim.dirty = true
	return page


# --- A damaged home -----------------------------------------------------------------------------------------------


const PAGE := {"uid": 0, "t": 0.0, "who": "", "crab": "", "did": [], "stamp": "", "line": "", "n": 0, "answer": "", "read": true}
const LEFT := {"n": 0, "t": 0.0, "who": "", "stamp": "", "line": "", "answer": ""}


## A picture or a line this build doesn't know came from a newer one, and stays as it is.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.has("guests"):
		return
	var g: Dictionary = state.guests
	Mend._fill(g, {"pages": [], "left": [], "next_uid": 1}, "guests", said)
	for pair: Array in [["pages", PAGE], ["left", LEFT]]:
		var where: String = "guests." + pair[0]
		Mend._only(g[pair[0]], where, said, func(p: Variant) -> bool: return p is Dictionary and Mend.is_number(p.get("t")) and p.get("who") is String)
		for p: Dictionary in g[pair[0]]:
			Mend._fill(p, pair[1], where, said)
	var seen := {}
	for p: Dictionary in g.pages:
		Mend._only(p.did, "guests.pages.did", said, func(d: Variant) -> bool: return d is String)
		if int(p.uid) < 1 or seen.has(int(p.uid)):
			said.append("guests.pages.uid")
			p.uid = g.pages.reduce(func(most: int, o: Dictionary) -> int: return maxi(most, int(o.uid)), int(g.next_uid) - 1) + 1
		seen[int(p.uid)] = true
		g.next_uid = maxi(int(g.next_uid), int(p.uid) + 1)
