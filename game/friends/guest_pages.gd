class_name GuestPages
extends VisitPart
## The guest book in the garden. Everybody who comes has a page by themselves, and can put a picture and a line on it. The
## one who lives there reads it whenever they like, and can press a picture beside it, which waits for the friend. The
## rules and what is kept are in core/guest_book.gd, and the book as it is read in ui/guest_page.gd.
## Said between phones: leaf {n, s, l} from a guest, what they wrote. leaves {ns} from a guest who has just come: the numbers
## of the pages they left there before. kept {n, s, l} from the host, to them alone: that is what their page says now, and
## until it comes the guest's phone tells again. pressed {n, s} from the host, to them alone: what stands beside one of those.

const AGAIN := 3.0  ## Seconds until a page nobody has answered for is told again.
const NEAR := Vector2i(3, 5)  ## By the way in.

var _pages := {}  ## Host: whose page is whose, by ID.
var _asked := {}  ## Host: the numbers each guest has asked about.
var _mine := 0  ## Guest: the number of the page I have written on this visit.
var _untold := {}  ## Guest: what I have written there that the host hasn't answered for, as it was sent.
var _kept := {}  ## Guest: what the host's book is known to say.
var _again := 0.0


func began() -> void:
	var page := _mine if not visit.meeting.pal.is_empty() else 0  # It is still the visit in which I wrote it, now that they are home.
	_forget()
	_mine = page
	if visit.away.on() and visit.party:
		var numbers := GuestBook.numbers_for(game.sim, _host())
		if not numbers.is_empty():
			visit.ask_host("leaves", {"ns": numbers})


func ended() -> void:
	var page := _mine if not visit.meeting.pal.is_empty() else 0
	if page != 0 and not _untold.is_empty():  # They have gone before they had it. Then it goes to their door.
		Visits.leave_page(game.sim, visit.meeting.pal, page, _untold.s, _untold.l, game.clock.now())
	elif not _untold.is_empty():  # It never got there, so it isn't among the pages the player left.
		game.nipper.later(words("lost", {"host": Friends.name_of(GuestBook.left_as(game.sim, _mine).get("who", ""))}))
		GuestBook.not_left(game.sim, _mine, _kept)
		game.save()
	_forget()
	_mine = page


## The phone is put away, and the game may be closed before the host has answered. So it goes to their door as well, where
## the same page isn't written twice.
func slept() -> void:
	if not _untold.is_empty() and not visit.meeting.pal.is_empty():
		_leave_at_door()
		game.save()


func _leave_at_door() -> void:
	Visits.leave_page(game.sim, visit.meeting.pal, int(_untold.n), _untold.s, _untold.l, game.clock.now())


func step(dt: float) -> void:
	_again -= dt
	if not _untold.is_empty() and _again <= 0.0 and not visit.party.has_slipped(visit.party.host):
		_again = AGAIN
		visit.ask_host("leaf", _untold)


## At a friend's who is out, or home from there. That is a visit of its own, with a page of its own.
func over_there() -> void:
	_forget()


func _forget() -> void:
	_untold = {}
	_kept = {}
	_pages.clear()
	_asked.clear()
	_mine = 0


## Whose home I am at, as names are kept.
func _host() -> String:
	return str(visit.away.pal.get("name", "")) if not visit.away.pal.is_empty() else str(visit._card(visit.party.host).name)


func _say(what: String, fill := {}, seconds := 5.0) -> void:
	game.hud.say(words(what, fill), seconds)


func words(what: String, fill := {}) -> String:
	return visit._start_name(Friends.say_in("guest_book", what, fill))


# --- The host's side ----------------------------------------------------------------------------------------------


## The first time the home is opened to friends there is a book.
func set_out() -> void:
	var room := Rooms.step_out(game.sim)  # It belongs in the garden, also when friends are let in from indoors.
	var item := GuestBook.set_out(game.sim, NEAR, game.clock.now(), {game.walker.tile: true})
	Rooms.step_in(game.sim, room)
	if item.is_empty():
		return
	if item.has("uid") and not game.rooms.on():
		game.home.refresh()
		game.home.pop(int(item.uid), 0.2)
	game.nipper.later(words("out" if item.has("uid") else "out_stored"))


## Somebody who comes back the same evening finds the page they had. So does whoever was here before I came home.
func came(id: String) -> void:
	if visit.hosting() and page_of(id).is_empty():
		var card := visit._card(id)
		var had := GuestBook.lately(game.sim, card.name, game.clock.now(), true) if visit.meeting.is_on() else {}
		_pages[id] = int(had.uid) if not had.is_empty() else _begin(card)


func _begin(card: Dictionary) -> int:
	return int(GuestBook.begin(game.sim, card.name, card.crab.get("kind", ""), game.clock.now()).uid)


func page_of(id: String) -> Dictionary:
	return GuestBook.by_uid(game.sim, _pages.get(id, -1))


## Something a guest has done here, for their page. See GuestBook.DID.
func did(id: String, what: String) -> void:
	var page := page_of(id)
	if not page.is_empty():
		GuestBook.did(game.sim, page, what)


func told(id: String, what: String, with: Dictionary) -> bool:
	if what not in ["leaf", "leaves", "kept", "pressed"]:
		return false
	if visit.hosting():
		if not visit.party.may(id, "leaf", 8.0, 0.5):
			return true
		if what == "leaf":
			_written(id, with)
		elif what == "leaves":
			_asked[id] = Friends._list(with.get("ns")).slice(0, GuestBook.MOST_ASKED).map(GuestBook.number)
			for answer: Dictionary in GuestBook.answers_to(game.sim, _asked[id]):
				visit.party.tell("pressed", answer, id)
	elif what == "kept" and visit.away.on() and visit.party and id == visit.party.host:
		if not _untold.is_empty() and GuestBook.number(with.get("n")) == _mine and with.get("s") == _untold.s and with.get("l") == _untold.l:
			_kept = _untold
			_untold = {}
	elif what == "pressed" and visit.away.on() and visit.party and id == visit.party.host:
		var page := GuestBook.hear(game.sim, with)
		if not page.is_empty():
			game.sound.effect("page", 1.1, 0.6)
			_say("answered", {"host": visit.called(id), "stamp": GuestBook.stamp_name(page.answer)}, 6.0)
	return true


func _written(id: String, with: Dictionary) -> void:
	if page_of(id).is_empty():
		came(id)  # So much has happened since that theirs has gone out of the book.
	var page := page_of(id)
	if visit.meeting.is_on() and page.stamp != "" and int(page.n) != GuestBook.number(with.get("n")):  # That one is from a visit earlier today.
		_pages[id] = _begin(visit._card(id))
		page = page_of(id)
	var is_new := GuestBook.write(game.sim, page, with)
	if page.stamp != "" and int(page.n) == GuestBook.number(with.get("n")):
		visit.party.tell("kept", {"n": int(page.n), "s": page.stamp, "l": page.line}, id)
	if not is_new:
		return
	game.home.refresh()
	game.save()
	if game.shore == null and visit.place_of(id) == visit.my_place():
		for item: Dictionary in game.sim.state.home.items:
			if item.id == GuestBook.BOOK:
				game.home.pop(int(item.uid), 0.12)
				game.hands.thud(item.id, 0.5)
	_say("came", {"name": visit.called(id)})


## The player has pressed a picture beside a page. If whoever wrote it is here, they see it now.
func answer(page: Dictionary, stamp: String) -> void:
	GuestBook.answer(game.sim, page, stamp)
	game.save()
	if not visit.hosting():
		return
	for id: String in visit.others():
		if int(page.uid) == _pages.get(id, -1) or int(page.n) in _asked.get(id, []):
			visit.party.tell("pressed", {"n": int(page.n), "s": page.answer}, id)


# --- A touch on the book ------------------------------------------------------------------------------------------


func use(thing: Dictionary) -> bool:
	if thing.id != GuestBook.BOOK:
		return false
	game.sound.play("tap")
	var away: bool = visit.away.on()
	game.walker.go(game.here_sim().cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))), true, func() -> void:
		if away != visit.away.on() or game.hud.is_open() or game.hud.cloth.open:
			return
		if away:
			ask()
		else:
			open_page())
	return true


func open_page() -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	var page := GuestPage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	page.stand_among(game.satchel.shelf(), "guests")
	if game.shore == null:
		game.home.refresh()  # It has been read, so it lies shut.


## Whether there is a book here for a guest to write in.
func can_write() -> bool:
	if not visit.away.on() or game.shore != null:
		return false
	var all: Array = visit.away.sim.state.home.items + visit.away.sim.outdoors.get("items", [])
	for room: Dictionary in visit.away.rooms.values():  # It may have been carried into a house.
		all += room.home.items
	return all.any(func(i: Dictionary) -> bool: return i.id == GuestBook.BOOK)


func ask() -> void:
	if not can_write():
		return
	var hud: Hud = game.hud
	var row := pictures(_ask_line, GuestBook.left_as(game.sim, _mine).get("stamp", ""))
	hud.open_parts([hud._line(words("ask" if _mine == 0 else "ask_again", {"host": visit.host_name()})), row, hud._answer("Close", hud.close, 18)], hud.close)


## All twelve, to choose one from.
func pictures(chosen: Callable, now := "") -> GridContainer:
	var all := GuestBook.stamps().map(func(s: Array) -> Control:
		var b: Button = game.hud._answer("", func() -> void:
			game.sound.effect("tap", 1.0, 0.5)
			chosen.call(s[0]))
		b.custom_minimum_size = Vector2(52, 56)
		b.set_meta("says", s[1])
		Tray.dress(b)
		if s[0] == now:
			b.add_theme_stylebox_override("normal", Tray._well(true, false))
			b.add_theme_stylebox_override("hover", Tray._well(true, false))
		var picture := Stamps.one(s[0], 46.0)
		b.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return b)
	var grid: GridContainer = game.hud._side_by_side(all, 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return grid


func _ask_line(stamp: String) -> void:
	var hud: Hud = game.hud
	var all := (GuestBook.lines() + [["", words("no_words")]]).map(func(l: Array) -> Control:
		var b := hud._answer(l[1], write.bind(stamp, l[0]), 19)
		b.custom_minimum_size.y = 46
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return b)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 14)
	var question: Label = hud._line(words("ask_line"), 19)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(Stamps.one(stamp, 58.0, -0.12))
	top.add_child(question)
	hud.open_parts([top, hud.many(all, 1, 196.0), hud._answer("Back", ask, 18)], hud.close)


func write(stamp: String, line: String) -> void:
	game.hud.close()
	if not can_write():
		return
	if _mine == 0:
		_mine = GuestBook.new_number()
	var now: float = game.clock.now()
	GuestBook.leave(game.sim, _mine, _host(), stamp, line, now)
	if not visit.away.pal.is_empty():
		Visits.leave_page(game.sim, visit.away.pal, _mine, stamp, line, now)
	else:
		_untold = {"n": _mine, "s": stamp, "l": line}
		_again = AGAIN
		if visit.meeting.pal.get("acts", []).any(func(a: Dictionary) -> bool: return a.do == "page" and int(a.k) == _mine):
			_leave_at_door()  # What I wrote before lies there, and would be read after this.
		visit.ask_host("leaf", _untold)
	game.save()
	game.hands.thud(GuestBook.BOOK, 0.7)
	game.sound.effect("page", 1.15, 0.7)
	game.buzz(0.3)
	for item: Dictionary in visit.away.sim.state.home.items:
		if item.id == GuestBook.BOOK and visit.away.home.things.has(int(item.uid)):
			game.crabs.sparkle(visit.away.home.things[int(item.uid)].global_position + Vector3(0, 0.9, 0))
	_say("done", {"host": visit.host_name()})
