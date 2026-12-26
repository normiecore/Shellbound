class_name Swapping
extends VisitPart
## Exchanging things in person. One asks, the other says yes, and then both have the same page open (ui/swap_page.gd): what
## each could give, what each has put down, and whether both are happy with it. The rules are in core/swap.gd.
## Nobody's satchel is shown to anybody until they have said yes themselves.
##
## The phones say "swap" with {do, n}, where n is the number of this meeting:
##   ask, yes, bye       would you like to; I would; I've closed the page (also: not just now)
##   bag                 a piece of the list of what is in my satchel
##   table               what I have put down, all of it, every time and again every few seconds
##   deal {id, t, gift}  we are both happy, and here is mine. To the keeper, and again until there is an answer
##   done {id, gift}     it is done, and here is mine. no {id} says that it isn't
##   how {id}            did this one ever happen? Asked of everybody met while a swap is still in doubt
##   have {id}           I have it all, so you can forget it

const AGAIN := 2.0  ## Seconds between saying the same thing again.
const ASK_AGAIN := 15.0
const ASK_FOR := 45.0
const OFFER_FOR := 30.0  ## Seconds an invitation waits beside the satchel.

var swap: Swap  ## Or null until both have said yes.
var page: SwapPage
var with := ""  ## Who I'm swapping with, or have asked.
var _n := 0
var _i_asked := false
var _waited := 0.0
var _next := 0.0
var _next_ask := 0.0
var _off := {}  ## What Swap.set_off gave, while the keeper hasn't answered.
var _refused := {}  ## Swaps the keeper has said no to, so that a late word can't bring one back.


# --- Asking -------------------------------------------------------------------------------------------------------


## From the satchel. With several friends here the player says first with whom.
func begin() -> void:
	game.hud.cloth.open = false
	var here := visit.others()
	if here.size() == 1:
		ask(here[0])
	elif here.size() > 1:
		game.hud.open_choice(_say("who"), here.map(func(id: String) -> Array: return [visit.called(id), ask.bind(id)]) + [[Friends.say("wrap_not"), game.hud.close]], game.hud.close)


func ask(id: String) -> void:
	game.hud.close()
	if not visit.is_together() or not visit.others().has(id):
		_toast("gone", id)
		return
	leave()
	with = id
	_n = randi() % 1000000000 + 1
	_i_asked = true
	_waited = 0.0
	_next_ask = ASK_AGAIN
	_open()
	_tell("ask")


func _accept(id: String, n: int) -> void:
	if not visit.others().has(id):
		return
	leave()
	with = id
	_n = n
	_i_asked = false
	_open()
	_tell("yes")
	_start()


func _open() -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	page = SwapPage.new(self, game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)


## Both have said yes.
func _start() -> void:
	swap = Swap.new(game.sim)
	_next = AGAIN
	_tell_bag()
	_tell_table()
	if _is_shown():
		page.show_kinds()


func _tell(what: String, more := {}, to := with) -> void:
	if visit.party:
		visit.party.tell("swap", {"do": what, "n": _n}.merged(more), to)


func _tell_bag() -> void:
	for piece: Dictionary in swap.bag(game.content):
		if piece.at >= swap.they_have:
			_tell("bag", piece)


func _tell_table() -> void:
	_tell("table", swap.words())


func _say(what: String, fill := {}) -> String:
	return Friends.say_in("swap", what, fill)


func _toast(what: String, id := with) -> void:
	game.hud.say(visit._start_name(_say(what, {"name": visit.giving._name_now(id)})), 5.0)


# --- Every frame --------------------------------------------------------------------------------------------------


func is_on() -> bool:
	return with != ""


func _is_shown() -> bool:
	return is_instance_valid(page) and not page.is_queued_for_deletion()


func is_changing_hands() -> bool:
	return not _off.is_empty()


func step(dt: float) -> void:
	if with == "":
		return
	if not _is_shown():
		if not is_changing_hands():
			leave()
			return
	if visit.party and visit.party.is_away(with):  # They have put their phone away, so nobody is there to say yes.
		_tell("bye")
		went(with)
		return
	if swap == null:
		_waited += dt
		_next_ask -= dt
		if _next_ask <= 0.0 and _waited < ASK_FOR - 1.0:
			_next_ask = ASK_AGAIN
			_tell("ask")
		if _waited > ASK_FOR:
			_close("no_answer")
		return
	_next -= dt
	if _next > 0.0:
		return
	_next = AGAIN
	if is_changing_hands():
		_tell("deal", _off.words)
		return
	if swap.they_have < swap.mine.size():
		_tell_bag()
	_tell_table()


## The one phone on which it happens: the host's, or that of whoever was asked.
func _am_keeper() -> bool:
	return visit.hosting() or with != visit.party.host and not _i_asked


## The player changed something on the page, or is happy.
func changed() -> void:
	_tell_table()
	_look_if_agreed()


func _look_if_agreed() -> void:
	if swap == null or is_changing_hands() or not swap.is_agreed() or _am_keeper():
		return
	_off = swap.set_off(game.sim, game.clock.now())
	if _off.is_empty():
		_tell("bye")
		_close("changed")
		return
	game.save()
	_next = AGAIN
	_tell("deal", _off.words)
	if _is_shown():
		page.refresh()


## Closes the page here, and says why.
func _close(why: String) -> void:
	var who := with
	_drop()
	_toast(why, who)


func _drop() -> void:
	with = ""
	swap = null
	_off = {}
	if is_instance_valid(page) and game.crabs.book == page:
		game.crabs.close_book()
	page = null


## The player has had enough. While things are changing hands there is a moment to wait.
func leave() -> void:
	if with == "":
		return
	if is_changing_hands():
		_take_back()
	_tell("bye")
	_drop()


## What was on its way is in the satchel again. The note of it stays, in case it did happen after all.
func _take_back() -> void:
	if not _off.is_empty():
		Friends.settle(game.sim, _off.sent, false)
		_off = {}
		game.save()


# --- What the other phone says ------------------------------------------------------------------------------------


func told(id: String, what: String, said: Dictionary) -> bool:
	if what != "swap":
		return false
	var n := Friends.whole(said.get("n"))
	match said.get("do"):
		"ask":
			_asked(id, n)
		"how":
			var gift := Swap.gift_for(game.sim, said.get("id"))
			if not gift.is_empty():
				_tell("done", {"id": said.id}.merged(gift), id)
		"have":
			Swap.forget(game.sim, said.get("id"))
		"done":
			_done(id, said)
		"deal":
			_deal(id, n, said)
		_:
			if id == with and n == _n:
				_heard(said)
			elif said.get("do") == "table" and visit.party:  # They were away when I gave it up.
				visit.party.tell("swap", {"do": "bye", "n": n}, id)
	return true


func _asked(id: String, n: int) -> void:
	if n < 1 or n == _n and id == with:
		if id == with and not _i_asked:  # My yes was lost.
			_tell("yes")
		return
	if id == with and swap == null and _i_asked:  # We have both asked. The smaller number counts, on both phones.
		if n < _n:
			_n = n
			_i_asked = false
		_tell("yes")
		_start()
		return
	if with != "":
		visit.party.tell("swap", {"do": "bye", "n": n}, id)
		return
	if game.shore == null:
		visit.answers.offer(id, _say("answer", {"name": visit.called(id)}), _accept.bind(id, n), OFFER_FOR, true, func() -> bool: return with == "" and visit.others().has(id), true)
		game.buzz(0.2)


func _heard(said: Dictionary) -> void:
	match said.do:
		"yes":
			if swap == null and _i_asked:
				_start()
		"bag":
			if swap:
				swap.hear_bag(game.content, said)
				_tell_table()
				if _is_shown():
					page.their_bag_came()
		"table":
			if swap == null or is_changing_hands():
				return
			var were_happy := swap.are_they_happy()
			var fresh := swap.hear(said)
			if _is_shown():
				page.they_did(fresh, swap.are_they_happy() and not were_happy)
			_look_if_agreed()
		"bye":
			if is_changing_hands():
				return  # The answer to the deal is on its way, or there will never be one. See ended().
			_close("not_now" if swap == null else "closed")
		"no":
			if is_changing_hands() and Friends._is(said.get("id"), _off.id):
				var id: String = _off.id
				_take_back()
				Swap.forget(game.sim, id)
				_close("changed")


## The keeper's side: both are happy, and the other's things are here.
func _deal(id: String, n: int, said: Dictionary) -> void:
	var key: Variant = said.get("id")
	if not Swap.is_id(key):
		return
	var before := Swap.gift_for(game.sim, key)
	if not before.is_empty():
		_tell("done", {"id": key}.merged(before), id)
		return
	if id == with and n == _n and swap and not _refused.has(key) and _am_keeper() and swap.close_deal(game.sim, said, game.clock.now()):
		game.save()  # Before they hear of it.
		_tell("done", {"id": key}.merged(Swap.gift_for(game.sim, key)))
		_celebrate(Presents.tidy(game.content, said.gift) if not Friends._group(said.get("gift")).is_empty() else {})
		return
	_refused[key] = true
	visit.party.tell("swap", {"do": "no", "n": n, "id": key}, id)
	if id == with and n == _n and swap and swap.is_agreed():  # Mine aren't all there any more.
		_close("changed")


## The other's side: it has happened, just now or on another day.
func _done(id: String, said: Dictionary) -> void:
	var now: bool = is_changing_hands() and id == with and Friends._is(said.get("id"), _off.id)
	var came: Variant = Swap.settle(game.sim, said, _off.sent if now else {})
	if came == null:
		if Swap.is_id(said.get("id")) and not game.sim.state.swaps.waiting.any(func(e: Dictionary) -> bool: return e.id == said.id):
			_tell("have", {"id": said.id}, id)
		return
	game.save()
	_tell("have", {"id": said.id}, id)
	if now:
		_off = {}
		_celebrate(came)
	else:
		game.hud.bump()
		game.hud.say(visit._start_name(_say("after_all", {"name": visit.called(id)})), 6.0)


func _celebrate(came: Dictionary) -> void:
	var who := with
	Fruits.sent(game.sim, swap.lines_given())
	_drop()
	game.sound.effect("page", 1.2, 0.7)
	game.crabs.tune([4, 7, 12], 0.12, 0.4)
	game.buzz(0.3)
	game.hud.bump()
	game.person.be_glad(2.0)
	var name: String = visit.giving._name_now(who)
	game.hud.say(visit._start_name(_say("done" if not came.is_empty() else "done_given", {"name": name})), 5.0)


# --- Coming and going ---------------------------------------------------------------------------------------------


## Whoever it was, one of the two may still be in doubt about a swap.
func came(id: String) -> void:
	for each: Dictionary in game.sim.state.swaps.waiting:
		if each.id != _off.get("id", ""):
			visit.party.tell("swap", {"do": "how", "n": 0, "id": each.id}, id)


func began() -> void:
	_refused.clear()
	if visit.away.on() and visit.party:
		for id: String in visit.others():
			came(id)


## They had put their phone away. What was in doubt when they did can be asked now.
func back(id: String) -> void:
	came(id)


func went(id: String) -> void:
	if id == with:
		_take_back()
		_close("gone")


func ended() -> void:
	if with != "":
		_take_back()
		_drop()
