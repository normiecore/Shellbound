class_name Gate
extends RefCounted
## Who may come in. Game Center puts together everybody who asks for the same number, and that number can clash or be
## guessed. So before anything of a home or a person is sent, each phone shows the other that it knows the code, without
## saying the code itself. Somebody who comes by Apple's own invite has no code: the host is asked, and once they are let
## in they get the code too, so that the other guests know them. Its messages start with "@", and the visit never sees
## them:
##   who {v, n, host, asked}   on meeting, and again until there is trust. `n` is a number used once. `asked`: I have no
##                             code, I came by invite
##   pass {p, to, n, host}     the answer: `p` can only be worked out from the code and both numbers, and says who made it
##                             and for whom: a host or a guest
##   in {code}                 host to somebody who was asked in
##   full, no                  host to somebody who can't come in

const VERSION := 2
const LONG := 8  ## Letters in a code. The last is worked out from the others, so a slip of the thumb is noticed.
const LONGEST := 300
const MOST_PEOPLE := 8
const AGAIN := 2.0  ## Seconds before asking again. It grows each time, up to SLOWEST.
const SLOWEST := 8.0
const ANSWERS := 20.0  ## To one person, and how many more each second.
const PER_SECOND := 2.0

signal let_in(id: String, name: String)
signal knocked(id: String, name: String)  ## Host only. Somebody who was asked over is waiting to be let in.
signal refused(why: String)  ## "full", "no", "version" or "not_found".

var hosting := false
var code := ""  ## "" for somebody who came by invite, until they are let in.
var post: Callable  ## func(to: String, sure: bool, text: String).
var is_full: Callable  ## Host only.
var people := {}  ## ID to {name, mine, theirs, in, here, gap, wait, knocks, words, old}
var before := []  ## Who was in last time. Something they still have to answer may be on its way.
var _by_invite := false


# --- Codes --------------------------------------------------------------------------------------------------------


static func new_code() -> String:
	return Visits.new_code(LONG)


static func read_code(typed: String) -> String:
	return Visits.read_code(typed, LONG)


## In fours, which is how people read them out.
static func written(of_code: String) -> String:
	return of_code.left(4) + " " + of_code.substr(4)


## What Game Center is asked to match. It says nothing about the rest of the code. Small numbers are left alone, because
## a request without a code uses 0.
static func group_of(of_code: String) -> int:
	return 100000 + ("group " + of_code).sha256_text().left(8).hex_to_int() % 2000000000


# --- At the door --------------------------------------------------------------------------------------------------


func begin(host: bool, with_code: String) -> void:
	hosting = host
	code = with_code
	_by_invite = with_code == ""
	before = people.keys().filter(knows)
	people.clear()


func knows(id: String) -> bool:
	return people.has(id) and people[id].in


## Whether anybody else is connected, known or not.
func is_alone() -> bool:
	return not people.values().any(func(p: Dictionary) -> bool: return p.here)


## The line to somebody is open.
func met(id: String, name: String) -> void:
	if not _meet(id, name):
		return
	people[id].here = true
	if people[id].in:
		let_in.emit(id, name)
	else:
		_ask(id)


func _meet(id: String, name: String) -> bool:
	if people.has(id):
		people[id].name = name
		return true
	if people.size() >= MOST_PEOPLE:
		for other: String in people.keys():
			if not people[other].in and not people[other].here:
				people.erase(other)
		if people.size() >= MOST_PEOPLE:
			return false
	people[id] = {"name": name, "mine": Crypto.new().generate_random_bytes(16).hex_encode(), "theirs": "", "in": false, "here": true, "gap": AGAIN, "wait": AGAIN,
		"knocks": "", "words": ANSWERS, "old": false}
	return true


## We left, and Apple doesn't say who else was there.
func left() -> void:
	for id: String in people.keys():
		gone(id)


## Whoever was let in stays so: a line can drop without anybody having left.
func gone(id: String) -> void:
	if not people.has(id):
		return
	people[id].here = false
	if not people[id].in:
		people.erase(id)


func step(dt: float) -> void:
	for id: String in people.keys():
		if not people.has(id):  # Whoever hears of the one before may have closed the gate.
			return
		var who: Dictionary = people[id]
		who.words = minf(who.words + dt * PER_SECOND, ANSWERS)
		if who.in or not who.here:
			continue
		who.wait -= dt
		if who.wait <= 0.0:
			who.gap = minf(who.gap + 1.0, SLOWEST)
			who.wait = who.gap
			_ask(id)


## Host only. Lets in somebody who knocked.
func open(id: String) -> void:
	if hosting and people.has(id) and people[id].knocks == "waiting":
		_trust(id)


## Host only. Not this time. If they come again they may knock again.
func turn_away(id: String) -> void:
	if people.has(id) and not people[id].in:
		people[id].knocks = "no"
		_say(id, "no")


func is_waiting(id: String) -> bool:
	return people.has(id) and not people[id].in and people[id].here and people[id].knocks == "waiting"


func _ask(id: String) -> void:
	_say(id, "who", {"v": VERSION, "n": people[id].mine, "host": hosting, "asked": _by_invite})


func _say(id: String, what: String, with := {}) -> void:
	post.call(id, true, "@" + JSON.stringify(with.merged({"k": what})))


func _trust(id: String) -> void:
	if hosting and people[id].knocks != "":
		_say(id, "in", {"code": code})
	if not people[id].in:
		people[id].in = true
		let_in.emit(id, people[id].name)


## Worked out by the one who says it from their own number and the other's, in that order. It says who made it and for whom.
func _proof(first: String, by_host: bool, second: String, for_host: bool) -> String:
	return ("%s %s %s %s %s" % [code, "host" if by_host else "guest", first, "host" if for_host else "guest", second]).sha256_text()


## Whether I have given this number to anybody. Theirs is always another.
func _is_mine(n: String) -> bool:
	return people.values().any(func(p: Dictionary) -> bool: return p.mine == n)


static func is_for_me(text: String) -> bool:
	return text.begins_with("@")


## Anything from somebody who hasn't been let in.
func hear(from: String, text: String) -> void:
	if not is_for_me(text):
		_from_before(from, text)
		return
	if text.length() > LONGEST:
		return
	var json := JSON.new()
	if json.parse(text.substr(1)) != OK or not json.data is Dictionary or not json.data.get("k") is String:
		return
	var m: Dictionary = json.data
	if not people.has(from):  # Their first words can arrive before Apple says they are here.
		if m.k != "who" or not _meet(from, "A friend"):
			return
		_ask(from)
	var who: Dictionary = people[from]
	if who.words < 1.0:
		return
	who.words -= 1.0
	match m.k:
		"who": _who(from, m)
		"pass":
			# A pass worked out from another number of mine is an old one, and says nothing.
			if code == "" or who.in or not is_same(m.get("to"), who.mine) or not _is_number(m.get("n")) or _is_mine(m.n):
				return
			var by_host := is_same(m.get("host"), true)
			if hosting and by_host:  # A home has one host.
				return
			if is_same(m.get("p"), _proof(m.n, by_host, who.mine, hosting)):
				_trust(from)
			elif hosting:
				_say(from, "no", {"code": true})
		"in":
			if _by_invite and not who.in and m.get("code") is String and read_code(m.code) == m.code:
				code = m.code
				_trust(from)
				for id: String in people.keys():
					if people.has(id) and not people[id].in and people[id].here:
						_ask(id)
		"full":
			if not hosting and not _knows_somebody():
				refused.emit("full")
		"no":
			if not hosting and not _knows_somebody():
				refused.emit("not_found" if m.get("code") is bool and m.code else "no")


## Builds from before there was a gate say hello at once. They are told that the versions differ, in their own way, and
## nothing else.
func _from_before(from: String, text: String) -> void:
	if not people.has(from) or people[from].old or text.length() > 4000:
		return
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or not is_same(json.data.get("k"), "hello") or not json.data.get("v") is float or int(json.data.v) == Party.VERSION:
		return
	people[from].old = true
	if hosting:
		post.call(from, true, JSON.stringify({"k": "hello", "v": Party.VERSION, "host": true}))
	elif is_same(json.data.get("host"), true) and not _knows_somebody():
		refused.emit("version")


func _who(from: String, m: Dictionary) -> void:
	var who: Dictionary = people[from]
	if not m.get("v") is float or int(m.v) != VERSION:
		if not hosting and m.get("host") is bool and m.host and not _knows_somebody():
			refused.emit("version")
		return
	if not _is_number(m.get("n")) or _is_mine(m.n):
		return
	var is_back: bool = who.in and who.theirs != m.n
	who.theirs = m.n
	if code != "":
		_say(from, "pass", {"p": _proof(who.mine, hosting, who.theirs, is_same(m.get("host"), true)), "to": who.theirs, "n": who.mine, "host": hosting})
	if is_back:  # They have been away and know nothing of us. What we said before our pass has passed them by.
		if hosting and m.get("asked") is bool and m.asked:
			_say(from, "in", {"code": code})
		let_in.emit(from, who.name)
		return
	if not hosting or not m.get("asked") is bool or not m.asked:
		return
	if who.in:  # They never heard that they may come in, or have been and gone since.
		_say(from, "in", {"code": code})
	elif is_full.is_valid() and is_full.call():
		_say(from, "full")
	elif who.knocks == "":
		who.knocks = "waiting"
		knocked.emit(from, who.name)


func _knows_somebody() -> bool:
	return people.values().any(func(p: Dictionary) -> bool: return p.in)


static func _is_number(n: Variant) -> bool:
	return n is String and n.length() == 32 and n.is_valid_hex_number()
