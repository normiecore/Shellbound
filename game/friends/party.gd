class_name Party
extends RefCounted
## Who is at whose home, and what they tell each other. The host's phone holds the home and decides what happens to it;
## guests say what they would like and show what the host answers. It knows nothing of Apple: `post` sends, `hear` receives.
## Messages are small dictionaries. `k` says which kind, and `c` counts the sure ones each person has been sent, so that a
## missing one is noticed and everything told afresh:
##   hello {v, host, look, s, key, me, new} everyone, on meeting. `s` is new each time someone sets out. `key` is the host's
##                               only: it opens the copy of their home that friends can visit while they are away. `me` is
##                               who they are to others, which this file passes on without looking at it. `new` says "I know
##                               nothing of you yet"
##   me {me}                     everyone, when that changes
##   home {n, of, id, data}      host to one guest: the whole home, packed and cut into pieces. Each sending has its own id
##   again {}                    something you sent never came, so tell me everything afresh
##   full                        host to a guest who is one too many
##   here {tile, t}              everyone, once a second, may be lost
##   back {t}                    the answer when there is a `t`, which times the trip
##   walk {tile}, do {what}, say {line}
##   gift {id, tile, n}          guest to host, and again until the host answers
##   thing {thing, from, n}      host to everyone: this now stands in the home. To the giver, it is also the receipt
##   present {n, gift, with}     one to one, and again until the answer comes, so that no gift is lost or doubled
##   got {n, ok}                 the answer. When `ok` is false the giver keeps it
##   x {x, w}                    anything else the game tells: `x` says what, `w` holds the rest. See together.gd
##   bye {}

const VERSION := 2
const MOST := 4
const PIECE := 12000  ## Letters in each piece of a home. Apple takes about 87,000 at most, and small pieces travel better.
const QUIET := 4.0  ## Seconds without a word before someone looks far away.
const GONE := 25.0  ## And before they count as having left.
const LATE := 12.0  ## Seconds after which a sure message that hasn't come never will.
const STRAY := 10.0  ## Seconds in which words from somebody who has gone may still be on their way.

signal home_came(state: Dictionary)
signal person_came(id: String)
signal person_went(id: String, why: String)
signal person_moved(id: String, tile: Vector2i, jump: bool)
signal person_did(id: String, what: String)
signal person_said(id: String, line: int)
signal thing_came(thing: Dictionary, from: String)
signal gift_kept(n: int)
signal person_changed(id: String)
signal told(id: String, what: String, with: Dictionary)
signal present_answered(n: int, ok: bool)
signal over(why: String)

var hosting := false
var host := ""  ## The host's ID, or "" on the host's own phone or before anyone has said.
var key := ""  ## Opens the copy of the host's home kept online.
var people := {}  ## ID to {name, look, tile, heard, quiet, trip, greeted}
var post: Callable  ## func(to: String, sure: bool, text: String). An empty `to` means everyone.
var place: Callable  ## Host only. func(id, tile) -> the thing as it now stands in the home, or {}.
var take: Callable  ## func(from: String, gift: Dictionary, with: Dictionary) -> bool: whether there is somewhere to put it.
var me := {}  ## Who I am to the others.
var home := {}  ## The home as it is now. The host's own, or the guest's copy.
var my_look := 0
var my_trip := randi() % 1000000  ## Tells a friend who has come back apart from one who never left.
var my_tile := Vector2i.ZERO
var sent := 0  ## Letters sent, for the test page.
var got := 0
var _pieces := {}
var _gifts := {}  ## Guest: gifts the host has not answered yet.
var _taken := {}  ## Host: gifts already placed, so one sent twice stands there once.
var _presents := {}  ## Given and not yet answered: n to {to, message}.
var _answers := {}  ## Presents already answered, so that one sent twice is taken once.
var _told := {}  ## How many sure messages each has been sent.
var _went := {}  ## Who has gone, and when.
var _homes := 0  ## Homes sent, so that pieces of two are never mixed.
var _gift_n := 0
var _heres := 0
var _next_here := 0.0
var _next_gifts := 0.0
var _clock := 0.0
var _finished := false


func _tell(to: String, message: Dictionary, sure := true) -> void:
	for id: String in people.keys() if to == "" else [to]:
		if sure:
			_told[id] = int(_told.get(id, 0)) + 1
		message.c = int(_told.get(id, 0))
		var text := JSON.stringify(message)
		sent += text.length()
		post.call(id, sure, text)


# --- Coming and going -------------------------------------------------------------------------------------------


func open_home(state: Dictionary) -> void:
	hosting = true
	home = state


## The line to someone is open.
func met(id: String, name: String) -> void:
	if _finished:
		return
	if people.has(id):
		people[id].name = name
		if people[id].early:
			people[id].early = false
		else:  # A line that opens a second time has been broken, and may have let things fall.
			_tell_afresh(id)
		return
	_get_to_know(id, name, false)


func _get_to_know(id: String, name: String, early: bool) -> void:
	people[id] = {"name": name, "look": 0, "tile": Vector2i(99, 99), "heard": _clock, "quiet": false, "trip": -1.0, "greeted": false, "s": 0, "me": {}, "early": early,
		"sure": 0, "awaited": 0, "since": 0.0, "owed": false, "asked": -LATE}
	_say_hello(id, true)


func _say_hello(id: String, new: bool) -> void:
	_tell(id, {"k": "hello", "v": VERSION, "host": hosting, "look": my_look, "me": me, "s": my_trip, "key": key if hosting else "", "new": new})


## Everything there is to know, for somebody whose line has let something fall.
func _tell_afresh(id: String) -> void:
	_say_hello(id, false)
	if not people[id].greeted:
		return
	if hosting:
		_send_home(id)
	_tell(id, {"k": "walk", "tile": [my_tile.x, my_tile.y]})
	told.emit(id, "hi", {})


func lost(id: String, why := "dropped") -> void:
	if not people.has(id):
		return
	var greeted: bool = people[id].greeted
	people.erase(id)
	_pieces.erase(id)
	_went[id] = _clock
	for n: int in _presents.keys():
		if _presents.has(n) and _presents[n].to == id:
			_presents.erase(n)
			present_answered.emit(n, false)
	if greeted:
		person_went.emit(id, why)
	if id == host and not hosting:
		_end(why)


func leave() -> void:
	if not _finished:
		_tell("", {"k": "bye"})
		_finished = true
		_drop_presents()


## Nobody will answer now, so whatever was on its way stays with the giver.
func _drop_presents() -> void:
	var left := _presents.keys()
	_presents.clear()
	for n: int in left:
		present_answered.emit(n, false)


func _end(why: String) -> void:
	if _finished:
		return
	_finished = true
	_drop_presents()
	for id: String in people.keys():
		var greeted: bool = people[id].greeted
		people.erase(id)
		if greeted:
			person_went.emit(id, why)
	over.emit(why)


func is_over() -> bool:
	return _finished


func is_quiet(id: String) -> bool:
	return people.has(id) and people[id].quiet


# --- What the player does ---------------------------------------------------------------------------------------


func walk(tile: Vector2i) -> void:
	my_tile = tile
	_tell("", {"k": "walk", "tile": [tile.x, tile.y]})


func act(what: String) -> void:
	_tell("", {"k": "do", "what": what})


func say(line: int) -> void:
	_tell("", {"k": "say", "line": line})


## Leaves something in the home. A guest asks, and asks again until the host has it. Returns its number.
func give(id: String, tile: Vector2i) -> int:
	_gift_n += 1
	if hosting:
		_put(id, tile, "", _gift_n)
	else:
		_gifts[_gift_n] = {"k": "gift", "id": id, "tile": [tile.x, tile.y], "n": _gift_n}
		_tell(host, _gifts[_gift_n])
	return _gift_n


## Tells the others I look different now.
func change_me(to: Dictionary) -> void:
	if to == me:
		return
	me = to
	_tell("", {"k": "me", "me": me})


## Anything the game wants to pass on. An empty `to` means everyone.
func tell(what: String, with := {}, to := "", sure := true) -> void:
	if not _finished and not people.is_empty():
		_tell(to, {"k": "x", "x": what, "w": with}, sure)


## Hands somebody a present. `present_answered` says later, with the same number, whether they have it.
func present(to: String, gift: Dictionary, with := {}) -> int:
	_gift_n += 1
	_presents[_gift_n] = {"to": to, "message": {"k": "present", "n": _gift_n, "gift": gift, "with": with}}
	_tell(to, _presents[_gift_n].message)
	return _gift_n


func gifts_waiting() -> int:
	return _gifts.size()


func _receipt(from: String, n: int) -> String:
	return "%s %d %d" % [from, people[from].s, n]


func _put(id: String, tile: Vector2i, from: String, n: int) -> void:
	var thing: Dictionary = place.call(id, tile)
	if from != "":
		_taken[_receipt(from, n)] = thing
	if not thing.is_empty():
		thing_came.emit(thing, from)
	for other: String in people:
		if other == from or not thing.is_empty():
			_tell(other, {"k": "thing", "thing": thing, "from": from, "n": n if other == from else 0})
	if from == "":
		gift_kept.emit(n)


# --- What comes in -----------------------------------------------------------------------------------------------


func hear(from: String, text: String) -> void:
	got += text.length()
	if _finished:
		return
	var m: Variant = JSON.parse_string(text)
	if not m is Dictionary:
		return
	if not people.has(from):  # Their first words can arrive before Apple says they are here.
		if m.get("k") != "hello":
			# Somebody given up for gone is still there: getting to know them again brings them back.
			if m.get("k") == "here" and _clock - _went.get(from, -STRAY) >= STRAY:
				_get_to_know(from, "A friend", true)
			return
		_get_to_know(from, "A friend", true)
	var who: Dictionary = people[from]
	who.heard = _clock
	who.quiet = false
	if m.has("c") and m.get("k") not in ["here", "back"]:
		_count(from, int(m.c), m.get("k") == "hello")
	match m.get("k"):
		"me":
			if m.get("me") is Dictionary:
				who.me = m.me
				if who.greeted:
					person_changed.emit(from)
		"x":
			if who.greeted and m.get("w") is Dictionary:
				told.emit(from, str(m.get("x", "")), m.w)
		"present":
			if who.greeted and m.get("gift") is Dictionary:
				var known := _receipt(from, int(m.get("n", 0)))
				if not _answers.has(known):
					_answers[known] = take.is_valid() and take.call(from, m.gift, m.get("with", {})) == true
				_tell(from, {"k": "got", "n": int(m.get("n", 0)), "ok": _answers[known]})
		"got":
			var n := int(m.get("n", 0))
			if _presents.has(n) and _presents[n].to == from:
				_presents.erase(n)
				present_answered.emit(n, m.get("ok") == true)
		"hello":
			_greet(from, m)
		"home":
			if from == host and not hosting:
				_piece(from, m)
		"full":
			if from == host:
				_end("full")
		"here":
			if m.has("t"):
				_tell(from, {"k": "back", "t": m.t}, false)
			var c := int(m.get("c", who.sure))
			_look_for_missing(from, c)
			if c == who.sure and who.greeted and _tile(m) != who.tile:  # Otherwise it is older than what they have said, or newer.
				who.tile = _tile(m)
				person_moved.emit(from, who.tile, false)
		"back":
			who.trip = Time.get_ticks_msec() - float(m.get("t", 0))
		"walk":
			who.tile = _tile(m)
			if who.greeted:
				person_moved.emit(from, who.tile, false)
		"do":
			person_did.emit(from, str(m.get("what", "")))
		"say":
			person_said.emit(from, int(m.get("line", 0)))
		"gift":
			if hosting:
				var n := int(m.get("n", 0))
				var known := _receipt(from, n)
				if _taken.has(known):
					_tell(from, {"k": "thing", "thing": _taken[known], "from": from, "n": n})
				else:
					_put(str(m.get("id", "")), _tile(m), from, n)
		"thing":
			if from == host and not hosting:
				_thing(m)
		"again":
			_tell_afresh(from)
		"bye":
			lost(from, "left")


## Sure messages come in order, so a number left out is a message lost. Nothing counts before the hello.
func _count(from: String, c: int, hello: bool) -> void:
	var who: Dictionary = people[from]
	if hello:
		who.owed = false
	elif who.sure == 0:
		return
	elif c > who.sure + 1:
		who.owed = true
		_ask_again(from)
	who.sure = c


## `c` is how many sure messages they have sent. The last of them may be late, or lost with nothing after it to show it.
func _look_for_missing(from: String, c: int) -> void:
	var who: Dictionary = people[from]
	if c <= who.sure:
		who.awaited = 0
	elif who.awaited == 0 or who.sure >= who.awaited:
		who.awaited = c
		who.since = _clock
	elif _clock - who.since > LATE:
		who.owed = true
	if who.owed:
		_ask_again(from)


func _ask_again(from: String) -> void:
	if _clock - people[from].asked >= LATE:
		people[from].asked = _clock
		_tell(from, {"k": "again"})


static func _tile(m: Dictionary) -> Vector2i:
	var t: Variant = m.get("tile")
	return Vector2i(int(t[0]), int(t[1])) if t is Array and t.size() == 2 else Vector2i.ZERO


func _greet(from: String, m: Dictionary) -> void:
	var who: Dictionary = people[from]
	if int(m.get("v", 0)) != VERSION:
		if m.get("host", false) and not hosting:
			_end("version")
		return
	var trip := int(m.get("s", 0))
	if who.greeted and who.s != trip:  # They left and came back before anyone noticed.
		var name: String = who.name
		lost(from, "dropped")
		if _finished:
			return
		_get_to_know(from, name, false)
		who = people[from]
		who.sure = int(m.get("c", 1))
	elif who.greeted and m.get("new") == true:  # We never lost them, but they lost us.
		_tell_afresh(from)
	who.s = trip
	var their_home: bool = m.get("host", false)
	if hosting and their_home:
		return  # Two hosts: each stays at home.
	who.look = int(m.get("look", 0))
	var known: Dictionary = who.me
	who.me = m.me if m.get("me") is Dictionary else {}
	if their_home:
		host = from
		key = str(m.get("key", ""))
	if hosting and not who.greeted:
		if people.values().filter(func(p: Dictionary) -> bool: return p.greeted).size() >= MOST - 1:
			_tell(from, {"k": "full"})
			return
		_send_home(from)
	_tell(from, {"k": "walk", "tile": [my_tile.x, my_tile.y]})
	if not who.greeted:
		who.greeted = true
		person_came.emit(from)
	elif who.me != known:
		person_changed.emit(from)


func _send_home(to: String) -> void:
	var data := pack(for_friends(home))
	var of := ceili(data.length() / float(PIECE))
	_homes += 1
	for n in of:
		_tell(to, {"k": "home", "n": n, "of": of, "id": _homes, "data": data.substr(n * PIECE, PIECE)})


func _piece(from: String, m: Dictionary) -> void:
	var have: Dictionary = _pieces.get_or_add(from, {})
	if have.get("id") != m.get("id"):
		have = {"id": m.get("id")}
		_pieces[from] = have
	have[int(m.get("n", 0))] = str(m.get("data", ""))
	var of := int(m.get("of", 1))
	if have.size() <= of:  # One more, for the id.
		return
	var data := ""
	for n in of:
		data += have.get(n, "")
	_pieces.erase(from)
	var state := unpack(data)
	if state.is_empty():
		_end("unreadable")
		return
	home = state
	home_came.emit(state)


func _thing(m: Dictionary) -> void:
	var n := int(m.get("n", 0))
	if _gifts.erase(n):
		gift_kept.emit(n)
	var thing: Dictionary = SaveFile.tidy(m.get("thing", {}))
	if thing.is_empty() or home.is_empty():
		return
	for item: Dictionary in home.home.items:
		if int(item.uid) == int(thing.uid):
			return
	home.home.items.append(thing)
	thing_came.emit(thing, str(m.get("from", "")))


# --- Every frame -------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	if _finished:
		return
	if _clock >= _next_here and not people.is_empty():
		_next_here = _clock + 1.0
		_heres += 1
		for id: String in people:
			var here := {"k": "here", "tile": [my_tile.x, my_tile.y]}
			if _heres % 5 == 0 or people[id].trip < 0.0:
				here.t = Time.get_ticks_msec()
			_tell(id, here, false)
	if _clock >= _next_gifts:
		_next_gifts = _clock + 3.0
		for gift: Dictionary in _gifts.values():
			_tell(host, gift)
		for p: Dictionary in _presents.values():
			_tell(p.to, p.message)
	for id: String in people.keys():
		if not people.has(id):
			continue
		var silent: float = _clock - people[id].heard
		people[id].quiet = silent > QUIET
		if silent > GONE:
			lost(id)


## A phone that was asleep must not blame the others for the silence.
func woke() -> void:
	for who: Dictionary in people.values():
		who.heard = _clock


# --- A home as text ----------------------------------------------------------------------------------------------


## What friends may see. Words the player has typed stay on their own phone.
static func for_friends(state: Dictionary) -> Dictionary:
	return Friends.for_friends(state)


static func pack(state: Dictionary) -> String:
	var bytes := SaveFile.encode(state).to_utf8_buffer()
	return "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]


static func unpack(data: String) -> Dictionary:
	var size := data.get_slice(":", 0).to_int()
	if size <= 0 or size > 4000000:
		return {}
	var bytes := Marshalls.base64_to_raw(data.get_slice(":", 1)).decompress(size, FileAccess.COMPRESSION_GZIP)
	return SaveFile.decode(bytes.get_string_from_utf8())
