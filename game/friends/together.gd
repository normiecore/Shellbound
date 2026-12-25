class_name Together
extends Node
## Friends at home: opening the home, going to somebody else's, and what people do there together. The host's phone holds
## the home and decides. A guest's phone asks and shows. Switched off for players until `shellbound/friends` is on.
##   core/friends.gd   what may be said, given and built, and what is kept
##   party.gd          who is here, and getting words across
##   door.gd           Apple
##   company.gd        the other people, as they are seen
##   away.gd           the friend's home, while the player is a guest
##   neighbours.gd     friends who are away, and letters.gd, which carries what they leave
##   mirror.gd         keeping the guests' copies the same as the home
##   visit_part.gd     one thing to do together, each in its own file: see `parts`
##
## What the phones tell each other through Party.tell: hi (I have your home up, tell me the rest), stance, gesture, say,
## hand and hands, down (off to the beach, or back), water, pet, help (asked of the host), now (what has changed), clock,
## pals and pal (the small crabs, and where one is going), joy, site and built (building together), pot (who put what in),
## too_new (no such thing in this game, just before the answer to a present).

const SOON := 0.5  ## Seconds between looks at what has changed.
const POT_WAITS := 8.0  ## Seconds after the last thing before a shared pot is cooked.
const OFFER_FOR := 25.0  ## Seconds a hand is held out.
const LONG_LOOK := 40.0  ## Seconds of looking for a friend before we say what may be wrong.
const STEP := 3.0  ## Seconds one pair of hands takes over one step.
const VISITOR := 900001  ## Friends' crabs are numbered from here, clear of the home's own.
const BUTTON := 54.0

var game: Node
var door := Door.new()
var party: Party
var company: Company
var away: Away
var neighbours: Neighbours  ## Friends who are away.
var answers: Answers
var showing: Showing
var portrait: Portrait
var settle: Settle
var sewing: Sewing
var touches: Touches
var guests: GuestPages
var parts: Array[VisitPart] = []  ## The seven above. A touch goes to the first that wants it.
var site := {}  ## What is being built, or {}. See Friends.new_site.
var _site_node: BuildingSite
var _button := Control.new()
var _mirror: Mirror
var _there: Party  ## The visit whose home the player stands in.
var _coming := {}  ## A friend's home that has arrived and is waiting for the player to be free.
var _turning := false
var _time := 0.0
var _next_look := 0.0
var _next_clock := 0.0
var _next_second := 0.0
var _stood := ""  ## The last stance told, as text.
var _was_down := false
var _giving := {}  ## Presents on their way: n to {gift, mine, to, why, sent}.
var _seat := {}  ## What the player sits on, and where it stood: {uid, tile, turn, errand, beside}.
var _helped := false  ## The player has lent a hand with what is being built.
var _offers := {}  ## Who holds out a hand, and until when.
var _visitors := {}  ## Host: whose crab is whose. ID to crab.
var _next_visitor := VISITOR
var _next_meeting := 14.0
var _pals_told := ""
var _about_told := 0
var _pals_at := {}  ## Where each was last said to be going, and what it sits on there.
var _owed := {}  ## Host: what was for somebody who had gone before it reached them. They have it when they are back in this visit.
var _pot_wait := 0.0
var _pot_shared := false
var _waiting_text := ""  ## Said once the player is back at home.
var _listens := false  ## Invites can arrive.
var _parting: Party  ## The last visit, which can still hear that a present did arrive.
var _parting_names := {}
var _slept_at := 0.0
var _looking_for := 0.0
var _at_door := false  ## A guest whose friend has been asked, and hasn't said yet.
var _knocks := []  ## IDs of those who wait to be let in. The host sees what Game Center calls them, and only then.
var _asked_about := ""
var _question: Control
var _wait_line: Control
var _home_page: Control  ## The first line on the page of my open home.
var _page_waits := false  ## My home has just opened, and its page comes once nothing else is open.
var _words_wait := ""  ## What Apple's answer means, said once nothing else is open.
var _last_code := ""  ## Of the home whose line went, so that nobody has to type it twice. Never saved.
var _too_new := {}  ## Whose next answer is no, because their game doesn't know the thing.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	company = Company.new(game)
	add_child(company)
	company.build()
	away = Away.new(game)
	add_child(away)
	neighbours = Neighbours.new(game)
	add_child(neighbours)
	neighbours.build()
	answers = Answers.new(self)
	showing = Showing.new(self)
	portrait = Portrait.new(self)
	settle = Settle.new(self)
	sewing = Sewing.new(self)
	touches = Touches.new(self)
	guests = GuestPages.new(self)
	parts = [answers, showing, portrait, settle, sewing, touches, guests]
	for part in parts:
		add_child(part)
		part.build()
	_button.size = Vector2.ONE * BUTTON
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.modulate.a = 0.0
	_button.draw.connect(_draw_button)
	game.hud.add_over(_button)
	door.ready_to_host.connect(_open_home)
	door.came.connect(_came)
	door.went.connect(func(id: String, for_good: bool) -> void:
		if party and for_good:
			party.lost(id, "left" if id == party.host else "dropped")
		elif party:
			party.slip(id))
	door.heard.connect(func(from: String, text: String) -> void:
		if party and door.gate.knows(from):
			party.hear(from, text)
		if _parting:
			_parting.hear(from, text))
	door.asked_over.connect(_asked_over)
	door.trouble.connect(_trouble)
	door.knocked.connect(func(id: String, _name: String) -> void: _knocks.append(id))
	door.gate.is_full = func() -> bool: return others().size() >= Party.MOST - 1
	if Friends.on():
		door.attach(game.backup.apple)


# --- Who is here --------------------------------------------------------------------------------------------------


func hosting() -> bool:
	return party != null and party.hosting


## Everybody whose phone has said hello.
func others() -> Array:
	return party.people.keys().filter(func(id: String) -> bool: return party.people[id].greeted) if party else []


func _card(id: String) -> Dictionary:
	var card := Friends.tidy_card(party.people[id].me if party and party.people.has(id) else {}, game.sim)
	card.name = Friends.known_name(card.name)
	return card


## What somebody is called here. A second person with the same name is "the other Fern".
func called(id: String) -> String:
	if party == null or not party.people.has(id):
		return "your friend"
	var name := Friends.name_of(_card(id).name)
	var before := [Friends.name_of(party.me.get("name", ""))]
	for other: String in others():
		if other == id:
			break
		before.append(Friends.name_of(_card(other).name))
	return Friends.say("the_other", {"name": name}) if name in before and name != Friends.name_of("") else name


## Whose home the player is at.
func host_name() -> String:
	return neighbours.called(away.pal) if not away.pal.is_empty() else called(party.host)


func _start_name(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func say(what: String, fill := {}, seconds := 4.0) -> void:
	game.hud.say(_start_name(Friends.say(what, fill)), seconds)


func _me() -> Dictionary:
	var worn := {}
	for slot: String in Wardrobe.worn(game.sim):
		worn[slot] = Wardrobe.look_of(Wardrobe.worn(game.sim)[slot])
	var crab := {}
	var out: Array = game.sim.crabs.out()
	var c: Dictionary = game.sim.crabs.companion()
	if c.is_empty() and not out.is_empty():
		c = out[0]
	if not c.is_empty():
		crab = {"kind": c.kind, "age": c.age, "shell": c.shell, "glaze": int(c.glaze), "keeps": c.get("keeps", []), "worn": Wardrobe.on(game.sim, CrabPlay.key(c))}
	return {"name": Friends.shown(game.sim), "worn": worn, "looks": HeadModels.tidy(game.sim.state.get("looks")), "rosy": Kitchen.is_fed(game.sim, game.clock.now()), "crab": crab}


# --- Opening the home, and going out ------------------------------------------------------------------------------


func _new_party() -> void:
	_words_wait = ""  # They were about the last one.
	party = Party.new()
	party.post = door.send
	party.take = func(from: String, gift: Dictionary, with: Dictionary) -> bool:
		var taken := _take(from, gift, with)
		if taken:
			game.save()  # Before the giver hears of it, or it would be nowhere if this phone went out now.
		return taken
	party.me = _me()
	party.home_came.connect(_home_came)
	party.person_came.connect(_person_came)
	party.person_went.connect(_person_went)
	party.person_slipped.connect(func(id: String) -> void:
		if id == party.host and away.on():
			say("slipped", {"host": called(id)}, 6.0))
	party.person_found.connect(func(id: String) -> void:
		if id == party.host and away.on():
			say("back_up", {"name": called(id)}, 3.0))
	party.person_moved.connect(func(id: String, tile: Vector2i, _jump: bool) -> void: company.walk(id, tile))
	party.person_changed.connect(_person_changed)
	party.told.connect(_told)
	party.present_answered.connect(_answered)
	party.arrived_after_all.connect(_arrived_after_all.bind(game.sim.state))
	party.met_again.connect(_met_again)
	party.over.connect(_over)
	_stood = ""
	_was_down = false
	_offers.clear()


## It comes a second time when something was lost on the way.
func _home_came(state: Dictionary) -> void:
	var tidy := Friends.tidy_visit(state, game.content)
	if away.on() and _there == party:  # And not still on the way out of another.
		if not tidy.is_empty():
			away.renew(tidy)
			_stood = ""  # The host may have lost sight of us too, so say again where and how we are.
			party.my_tile = Vector2i(-99, 0)
			party.tell("hi")
		return
	_coming = tidy
	if _coming.is_empty():
		party._end("unreadable")


func _open_home() -> void:
	game.rooms.out_now()
	stop()
	guests.set_out()  # Before the home goes out to anybody.
	door._cut()  # Now, or the end of the last visit would cut the line of this one.
	_new_party()
	party.open_home(game.sim.state)
	_mirror = Mirror.new()
	_mirror.changes(game.sim.state)
	party.home_goes.connect(_tell_changes)
	company.settle(game.home)
	for part in parts:
		part.began()
	_page_waits = true
	_show_what_waits()


## Apple may take its time to answer, and the player has begun something else meanwhile. That is never closed for this.
func _show_what_waits() -> void:
	if not hosting() or not others().is_empty():
		_page_waits = false
	if not _page_waits and _words_wait == "" or game.hud.is_open() or game.hud.cloth.open or game.hands.busy() or game.postcards.is_open():
		return
	if _words_wait != "":
		game.hud.say(_words_wait, 6.0)
		_words_wait = ""
	if _page_waits:
		_page_waits = false
		open_page()


## Whether one of these pages is open, by its first line.
func _is_up(line: Control) -> bool:
	return is_instance_valid(line) and game.hud._sheet != null and game.hud._sheet.is_ancestor_of(line)


func _asked_over() -> void:
	if hosting():
		goodnight()
	stop()
	_new_party()
	game.hud.say(Friends.say("invited"), 5.0)


func _came(id: String, name: String) -> void:
	if party:  # Without one, we have stopped looking and Apple hasn't heard yet.
		party.met(id, name)


func visit(code: String) -> void:
	stop()
	_new_party()
	door.visit(code)
	_looking_for = 0.0
	_wait_page()


func _trouble(what: String) -> void:
	if what == "unheard":
		if _is_up(_home_page):
			open_page()
		else:
			_words_wait = Friends.say("unheard")
		return
	if what != "no_apple" and hosting():
		return  # Nobody has come yet. The home stays open.
	if what != "no_apple" and (party == null or not others().is_empty()):
		return
	if party:
		stop()
	_words_wait = Friends.say({"no_apple": "no_apple", "full": "over_full", "version": "over_version", "no": "over_no"}.get(what, "not_found" if door.code != "" else "invite_lost"))
	if [_wait_line, _home_page, _question].any(_is_up):
		game.hud.close()
	_show_what_waits()


func _person_came(id: String) -> void:
	if hosting():
		if others().size() == 1:
			game.sim.state.friends.hosted = int(game.sim.state.friends.hosted) + 1
			game.sim.dirty = true
		_show_visitor(id)
		say("came", {"name": called(id)})
		game.crabs.tune([4, 7, 12], 0.12, 0.4)
	if hosting() or away.on():
		_show_person(id)
		_tell_all_to(id)
		for part in parts:
			part.came(id)
	for owed: Array in _owed.get(id, []):
		_give(id, owed[0], owed[1], false)
	_owed.erase(id)


## Stands them where they are, or near the way in until they have said.
func _show_person(id: String) -> void:
	company.add(id, _card(id), party.people[id].tile)


func _person_changed(id: String) -> void:
	company.dress(id, _card(id))
	if hosting():
		_show_visitor(id)


func _person_went(id: String, why: String) -> void:
	_offers.erase(id)
	_visitors.erase(id)
	var name := "" if party == null else str(_last_names.get(id, "your friend"))
	company.remove(id)
	for part in parts:
		part.went(id)
	if party and not party.is_over() and (hosting() or away.on()):
		say("went" if why == "left" else "dropped", {"name": name})


var _last_names := {}  ## What each was called, for when they have gone.
var _names_of := {}  ## And the ids of their names.


## The visit has ended from the other side.
func _over(why: String) -> void:
	var host := str(_last_names.get(party.host, "your friend"))
	_last_code = door.gate.code if why == "dropped" else ""
	var text := Friends.say("over_" + why if why in ["left", "dropped", "full", "version", "unreadable"] else "over_dropped", {"host": host})
	stop(_start_name(text))


## The host ends the visit.
func goodnight() -> void:
	if party:
		_serve_now()
		_giving.clear()  # An answer to these may still come. See _arrived_after_all.
		party.leave()
	stop()


func go_home() -> void:
	if not away.pal.is_empty():
		neighbours.go_home()
		return
	if party:
		_giving.clear()
		party.leave()
	stop(Friends.say("went_home"))


## Ends whatever is going on. A guest is walked home. Nothing the player has is lost by this.
func stop(text := "") -> void:
	if party == null and not away.pal.is_empty() and not _turning:  # At a friend's who is out.
		neighbours.go_home()
		return
	if party == null:
		return
	if not party.is_over():
		party.leave()
	door.leave(Door.SETTLE if party.is_unsettled() else Door.SAY_BYE)
	_parting = party
	party = null
	_words_wait = ""
	for part in parts:
		part.ended()
	_mirror = null
	_coming = {}
	_giving.clear()
	_owed.clear()
	_too_new.clear()
	_visitors.clear()
	_offers.clear()
	_parting_names = _last_names.duplicate()
	_last_names.clear()
	_pals_told = ""
	_pot_shared = false
	_pot_wait = 0.0
	if not site.is_empty() and not away.on():
		text = Friends.say("build_left")
	_set_site({})
	if is_instance_valid(game.crabs.at_home):
		game.crabs.at_home.went = Callable()
	_waiting_text = text
	if away.on() or _turning:
		if not _turning:
			_walk_home()
	else:
		company.clear()
		if text != "":
			game.hud.close()
			game.hud.say(text, 6.0)


func slept() -> void:
	_slept_at = game.clock.now()


func woke() -> void:
	neighbours.woke()
	door.woke()
	if party:
		party.woke(game.clock.now() - _slept_at if _slept_at > 0.0 else 0.0)
	_slept_at = 0.0


## Out of the player's own home and into a friend's, once whatever they were doing is put down.
func _go_over() -> void:
	var state := _coming  # What changes there meanwhile goes into it. See _told.
	var to := party
	var here: int = game.homes
	put_down()
	await game._turn_page(func() -> void:
		if party != to:
			return
		away.open(state if _coming.is_empty() else _coming)
		_coming = {}
		_there = to
		company.settle(away.home)
		for id: String in others():
			_show_person(id))
	_turning = false
	if party != to:  # They said goodnight while the page was turning, or somebody else has asked us over.
		if here == game.homes:
			_walk_home()
		return
	game.set_mode(game.Mode.VISITING)
	game.sim.state.friends.visits = int(game.sim.state.friends.visits) + 1
	game.sim.dirty = true
	_stood = ""
	party.my_tile = Vector2i(-99, 0)
	party.tell("hi")
	for part in parts:
		part.began()
	say("home_of", {"host": called(party.host)}, 5.0)


## Somebody who had lost us from sight has found us. No hands are held any more. Party tells them the rest.
func _met_again(id: String) -> void:
	if (hosting() or away.on()) and company.partner("me") == id:
		_let_go()


## Whatever the player was doing at home is put away before going out.
func put_down() -> void:
	_turning = true
	game.hands.cancel()
	game.crabs.cancel()
	game.travel.leave()
	game.ashore.leave_now()
	game.postcards.close()
	game.hud.close()
	game.hud.hush()
	game.hud.set_goal("")
	game.save()
	game.set_mode(game.Mode.MOVING)


func _walk_home() -> void:
	_turning = true
	var here: int = game.homes
	game.hud.close()
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if here != game.homes:  # Another home was opened on this phone, and it has begun by itself.
			return
		company.clear()
		away.close()
		game._come_back(game.clock.now())
		game.set_mode(game.Mode.MOVING))
	_turning = false
	if here != game.homes:
		return
	game.set_mode(game.Mode.HOME)
	if _waiting_text != "":
		game.hud.say(_waiting_text, 6.0)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	door.step(dt, party != null and not party.hosting and not party.is_over() and (party.host == "" or party.has_slipped(party.host)))
	_show_button(dt)
	neighbours.step(dt)
	if not _listens and Friends.on() and game.mode == game.Mode.HOME and Friends.shown(game.sim) != "":
		_listens = true
		door.listen()
	_show_what_waits()
	if party == null:
		Friends.bring_all_back(game.sim)
		return
	party.step(dt)
	if party == null:
		return
	if not _coming.is_empty() and not _turning and not away.on() and game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and not game.travel.busy:
		_go_over()
	for id: String in others():
		_last_names[id] = called(id)
		_names_of[id] = _card(id).name
	company.step(dt)
	_answer_door()
	_keep_looking(dt)
	if not (hosting() or away.on()) or _turning:
		return
	_tell_of_me()
	_follow()
	_next_second -= dt
	if _next_second <= 0.0:
		_next_second = 1.0
		party.change_me(_me())
		_keep_seat()
		_make_room()
	if hosting():
		_host(dt)
	for part in parts:
		if party:
			part.step(dt)


## Where I walk, how I sit and what I do with my hands.
func _tell_of_me() -> void:
	var down: bool = hosting() and (game.shore != null or game.mode == game.Mode.MOVING and game._page_to == 0.0)  # Not when getting up at another hour.
	if down != _was_down:
		_was_down = down
		party.tell("down", {"on": down})
		company.let_go("me")
	if down:
		return
	var walker: Walker = game.walker
	var tile := company.tile_of("me")
	if tile != party.my_tile:
		party.walk(tile)
		_stood = ""
	if walker.is_walking() or not walker._hop.is_empty():
		return
	var person: PersonModel = game.person
	var eats: String = game.cooking._eating if game.cooking._bites > 0.0 else ""
	var now := "%s %s %s" % [person.action, eats, tile] if person.action + eats != "" else ""  # Whoever has walked is seen standing.
	if now != _stood:
		_stood = now
		party.tell("stance", _stance())


func _stance() -> Dictionary:
	var person: PersonModel = game.person
	var p := person.position
	return {"a": person.action, "at": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)], "r": snappedf(person.rotation.y, 0.01),
		"eat": game.cooking._eating if game.cooking._bites > 0.0 else ""}


## Two people who end up on one tile: the guest steps aside. Everybody steps off a building site, and out from under
## what has been set down where they stand.
func _make_room() -> void:
	if _was_down or game.mode not in [game.Mode.HOME, game.Mode.VISITING] or game.walker.is_walking() or not game.walker._hop.is_empty() or game.person.action != "" and not _sits_under_something():
		return
	if not game.can_stand_at_home(game.walker.tile) or not hosting() and not company.hands.has("me") and company.tiles().has(game.walker.tile):
		var to := company.free_near(game.walker.tile)
		if to != game.walker.tile:
			game.walker.go([to] as Array[Vector2i], false)


## A guest on the ground, where the host has just set something down.
func _sits_under_something() -> bool:
	var walker: Walker = game.walker
	if hosting() or game.person.action != "floor" or game.open_at_home(walker.tile) or game.here_sim().item_at(walker.tile).get("id") == "flat_stone":
		return false
	var off: Vector3 = game.person.position - game.here_home().tile_middle(walker.tile)
	return Vector2(off.x, off.z).length() < 0.5  # And not on a seat they got up on from there.


## When two people want the same thing at the same moment, the host has it, or else whoever this puts first. Every phone
## comes to the same answer.
func _goes_before_me(id: String) -> bool:
	return not hosting() and (id == party.host or int(party.people[id].s) < party.my_trip)


# --- What the others say ------------------------------------------------------------------------------------------


func _told(id: String, what: String, with: Dictionary) -> void:
	if not (hosting() or away.on()):
		if what == "now" and id == party.host and not _coming.is_empty():  # The home is here, but not up yet.
			Mirror.apply(_coming, Friends.tidy_news(with, game.content))
		return
	if id != party.host and not party.may(id, "asks", 60.0, 10.0):
		return
	for part in parts:
		if part.told(id, what, with):
			return
	match what:
		"hi":
			_tell_all_to(id)
		"stance":
			company.stand(id, with)
		"gesture":
			company.gesture(id, str(with.get("id", "")))
			if Friends.is_gesture(str(with.get("id", ""))):
				for part in parts:
					part.moved(id, with.id, str(with.get("with", "")))
		"say":
			var words := Friends.phrase(str(with.get("id", "")))
			company.speak(id, words)
			if words != "" and game.hud.toast_text() == "" and _is_out_of_sight(id):
				game.hud.say(words, 3.0, _start_name(called(id)))
			if words != "":
				for part in parts:
					part.spoke(id, with.id)
		"hand":
			_hand(id, with)
		"hands":
			_hands(id, str(with.get("l", "")))
		"down":
			var down := Friends.yes(with.get("on"))
			if company.people.has(id) and company.people[id].down != down:
				company.people[id].down = down
				var led: bool = company.hands.get("me", "") == id
				company.let_go(id)
				if led:  # Said, because the hand may have been taken just as they went.
					_tell_hands()
				say("down" if down else "back_up", {"name": called(id)}, 3.0)
		"too_new":
			_too_new[id] = true
		"water", "pet", "help":
			if hosting():
				_asked(id, what, with)
		_:
			if id == party.host and away.on():
				_from_host(what, with)


## What somebody who has just come can't know yet, or may have missed.
func _tell_all_to(id: String) -> void:
	party.tell("stance", _stance(), id)
	party.tell("down", {"on": _was_down}, id)
	_tell_hands([id])
	if hosting():
		_tell_clock()
		party.tell("about", LocalsAway.scene(game), id)
		party.tell("pals", {"list": _pals()}, id)
		party.tell("site", _site_for_others(), id)  # Also when there is none, for somebody who missed the end of it.


func _is_out_of_sight(id: String) -> bool:
	var where := company.body(id).global_position + Vector3(0, 1.0, 0)
	return game.view.is_position_behind(where) or not game.hud._root.get_viewport_rect().has_point(game.view.unproject_position(where))


func ask_host(what: String, with := {}) -> void:
	if what == "water" and not away.pal.is_empty():
		neighbours.water(away.sim.by_uid(int(with.uid)))
	elif party:
		party.tell(what, with, party.host)


# --- The host's side ----------------------------------------------------------------------------------------------


func _host(dt: float) -> void:
	_next_look -= dt
	if _next_look <= 0.0:
		_next_look = SOON
		_tell_changes()
		_tell_pals()
		_tell_about()
	_next_clock -= dt
	if _next_clock <= 0.0:
		_next_clock = 10.0
		_tell_clock()
	if _pot_wait > 0.0:
		_pot_wait -= dt
		if _pot_wait <= 0.0:
			_cook_together()
	_next_meeting -= dt
	if _next_meeting <= 0.0:
		_next_meeting = randf_range(12.0, 22.0)
		_let_crabs_meet()


func _tell_changes() -> void:
	for some: Dictionary in _mirror.changes(game.sim.state):
		party.tell("now", some)


## Where those who live here are just now, so that everybody sees them in the same place.
func _tell_about() -> void:
	var now := LocalsAway.scene(game)
	if now.hash() != _about_told:
		_about_told = now.hash()
		party.tell("about", now)


func _tell_clock() -> void:
	party.tell("clock", {"now": game.clock.now(), "hour": game.hud.dial.hour})


## A guest would like something done. The rules here say whether it is.
func _asked(id: String, what: String, with: Dictionary) -> void:
	var sim: Sim = game.sim
	var uid := Friends.whole(with.get("uid"), -1)
	match what:
		"water":
			var plant := sim.by_uid(uid)
			if plant.has("stage") and game.content.plants.has(plant.id) and sim.can_care(plant) and sim.care(plant, game.clock.now()):
				game.home.refresh()
				game.home.pop(uid, 0.22)
				guests.did(id, "water")
				if game.shore == null:
					say("watered", {"name": called(id), "plant": game.content.name_of(plant.id).to_lower()}, 3.0)
		"pet":
			var p: SmallCrabs.Pal = game.crabs.at_home.find_pal(uid) if game.crabs.at_home else null
			if p:
				p.joy = maxf(p.joy, 0.8)
				p.squash = 1.0
				p.wait = maxf(p.wait, 2.5)
				party.tell("joy", {"uids": [uid]})
		"help":
			if Friends.yes(with.get("coming")):
				if party.may(id, "coming", 5.0, 0.5):
					_count_in(id)
			elif party.may(id, "help", 3.0, 1.2 / STEP):  # No faster than hands are, give or take a slow line.
				_help(id)


# --- Small crabs --------------------------------------------------------------------------------------------------


func visiting_crabs() -> Array:
	return _visitors.values()


## Everybody brings one. It goes where it likes, as the home's own do.
func _show_visitor(id: String) -> void:
	var c: Dictionary = _card(id).crab
	if c.is_empty():
		_visitors.erase(id)
		return
	var had: Dictionary = _visitors.get(id, {})
	if had.is_empty():
		c.uid = _next_visitor
		_next_visitor += 1
	else:
		c.uid = had.uid
	c.by = called(id)
	c.out = true
	_visitors[id] = c


func pet_visitor(p: SmallCrabs.Pal) -> void:
	p.squash = 1.0
	p.joy = maxf(p.joy, 0.8)
	p.wait = maxf(p.wait, 3.0)
	game.crabs.at_home.face(p, game.person.position)
	game.buzz(0.2)
	game.sound.effect("chirp", 0.85 + 0.5 * fposmod(hash(p.c.kind) * 0.618, 1.0), 0.8)
	say("crab_with", {"crab": game.sim.crabs.kinds[p.c.kind].name, "name": p.c.by})
	if party:
		party.tell("joy", {"uids": [int(p.c.uid)]})


## The player has petted one of their own, which stops where it is. The guests see that.
func petted(p: SmallCrabs.Pal) -> void:
	if not hosting():
		return
	if not p.path.is_empty():
		_pal_went(p, p.tile, {})
	party.tell("joy", {"uids": [int(p.c.uid)]})


func _pals() -> Array:
	var out := []
	if is_instance_valid(game.crabs.at_home):
		for p: SmallCrabs.Pal in game.crabs.at_home.pals:
			var at: Vector2i = p.path[-1] if not p.path.is_empty() else p.tile
			out.append({"uid": int(p.c.uid), "kind": p.c.kind, "age": p.c.age, "shell": p.c.shell, "glaze": int(p.c.glaze), "keeps": p.c.get("keeps", []), "tile": [at.x, at.y],
				"by": p.c.get("by", ""), "worn": p.c.get("worn", {}), "on": int(p.perch.get("uid", -1))})
	return out


func _tell_pals() -> void:
	var group: SmallCrabs = game.crabs.at_home
	if not is_instance_valid(group):
		return
	group.went = _pal_went
	var who := str(group.pals.map(func(p: SmallCrabs.Pal) -> Array: return [p.c.uid, p.looks]))
	if who != _pals_told:
		_pals_told = who
		var list := _pals()
		party.tell("pals", {"list": list})
		_pals_at.clear()
		for c: Dictionary in list:
			_pals_at[c.uid] = [Vector2i(c.tile[0], c.tile[1]), c.on]
	for p: SmallCrabs.Pal in group.pals:  # Something was in the way, and it is not where it set out for.
		var on := int(p.perch.get("uid", -1))
		if p.path.is_empty() and p.hop.is_empty() and _pals_at.get(int(p.c.uid)) != [p.tile, on]:
			var next := {"pose": p.pose, "for": maxf(p.wait, 0.0)} if p.pose != "" else {}  # And goes on with what it is doing there.
			if on >= 0:
				next.on = on
			if p.pose != "":
				next.face = p.node.position + Vector3(sin(p.yaw), 0, cos(p.yaw))
			_pal_went(p, p.tile, next)


func _pal_went(p: SmallCrabs.Pal, to: Vector2i, next: Dictionary) -> void:
	if party == null:
		return
	_pals_at[int(p.c.uid)] = [to, int(next.get("on", -1))]
	var n := {}
	for key: String in ["pose", "for", "prop", "on"]:
		if next.has(key):
			n[key] = next[key]
	if next.get("face") is Vector3:
		n.face = [snappedf(next.face.x, 0.01), snappedf(next.face.y, 0.01), snappedf(next.face.z, 0.01)]
	party.tell("pal", {"u": int(p.c.uid), "to": [to.x, to.y], "n": n})


## Now and then somebody's crab and another one go up to each other and play.
func _let_crabs_meet() -> void:
	var group: SmallCrabs = game.crabs.at_home
	if not is_instance_valid(group) or game.shore:
		return
	var idle := group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.path.is_empty() and p.hop.is_empty() and p.perch.is_empty() and not p.held and not p.stay)
	var guests := idle.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.has("by"))
	if guests.is_empty() or idle.size() < 2:
		_next_meeting = 3.0  # They are walking about. Soon, then.
		return
	var a: SmallCrabs.Pal = guests.pick_random()
	idle.erase(a)
	var b: SmallCrabs.Pal = idle.pick_random()
	a.wait = 14.0
	a.pose = ""
	if not group.go(b, group.free_near(a.tile, b, 1), {"face": a.node.position, "pose": "", "for": 7.0}):
		_next_meeting = 3.0
		return
	for i in 40:
		await get_tree().create_timer(0.25).timeout
		if party == null or not is_instance_valid(group) or a not in group.pals or b not in group.pals:
			return
		if b.path.is_empty() and b.hop.is_empty():
			break
	if a.node.position.distance_to(b.node.position) > 2.2:
		return
	group.face(a, b.node.position)
	group.face(b, a.node.position)
	a.joy = 1.6
	b.joy = 1.6
	a.wait = 5.0
	party.tell("joy", {"uids": [int(a.c.uid), int(b.c.uid)], "meet": true})
	_chirps()


func _chirps() -> void:
	for i in 4:
		game.sound.effect("chirp", [1.0, 1.25, 1.1, 1.4][i], 0.35)
		await get_tree().create_timer(0.24).timeout


# --- The guest's side ---------------------------------------------------------------------------------------------


func _from_host(what: String, with: Dictionary) -> void:
	match what:
		"now":
			away.change(with)
		"clock":
			if Friends.is_number(with.get("now")) and Friends.is_number(with.get("hour")):
				away.set_clock(Friends.moment(with.now), Friends.number(with.hour))
		"about":
			away.locals.hear(with)
		"pals":
			var list := []
			for c: Variant in with.list.slice(0, 12) if with.get("list") is Array else []:
				var tidy := Friends.tidy_crab(c, away.sim)
				if tidy.is_empty():
					continue
				var tile := Friends.tile(c.get("tile"))
				tidy.uid = Friends.whole(c.get("uid"))
				tidy.tile = [tile.x, tile.y] if game.open_at_home(tile) else [3, 4]
				tidy.on = Friends.whole(c.get("on"), -1)
				tidy.placed = away.pals != null and away.pals.find_pal(tidy.uid) != null
				if str(c.get("by", "")) != "":
					tidy.by = str(c.by).left(24) if Friends.is_said_name(str(c.by)) else "a friend"
				list.append(tidy)
			away.pals_told = list
			away.show_pals()
		"pal":
			var p: SmallCrabs.Pal = away.pals.find_pal(Friends.whole(with.get("u")))
			if p and with.get("n") is Dictionary:
				var next := {"pose": str(with.n.get("pose", "")), "for": clampf(Friends.number(with.n.get("for"), 4.0), 0.0, 60.0), "prop": str(with.n.get("prop", ""))}
				if next.prop not in ["", "beads", "star", "mound", "stone", "drop"] + SmallCrabs.TRY_ON:
					next.prop = ""
				if with.n.get("face") is Array and with.n.face.size() == 3 and with.n.face.all(Friends.is_number):
					next.face = Vector3(with.n.face[0], with.n.face[1], with.n.face[2]).clampf(-99.0, 99.0)
				if with.n.has("on"):
					next.on = Friends.whole(with.n.on, -1)
				var to := Friends.tile(with.get("to"))
				p.c.tile = [to.x, to.y]
				p.c.on = int(next.get("on", -1))
				p.c.next = next
				if game.open_at_home(to):
					away.pals.go(p, to, next)
		"joy":
			for uid: Variant in with.uids.slice(0, 12) if with.get("uids") is Array else []:
				var p: SmallCrabs.Pal = away.pals.find_pal(Friends.whole(uid))
				if p:
					p.joy = 1.6 if with.has("meet") else maxf(p.joy, 0.8)
			if with.has("meet"):
				_chirps()
		"site":
			_set_site(Friends.tidy_site(with))
		"built":
			_celebrate(str(with.get("id", "")), Friends.tidy_names(with.get("by")))
		"pot":
			var gift := {"kind": "gift", "id": str(with.get("id", ""))}
			if Friends.can_be_given(game.content, gift):
				say("pot_in", {"name": str(with.name).left(24) if Friends.is_said_name(str(with.get("name", ""))) else "Somebody", "thing": "some " + Friends.thing_name(game.content, gift)}, 3.0)


# --- Giving -------------------------------------------------------------------------------------------------------


## `mine` is out of the player's own satchel. Returns whether there was one to give.
func _give(to: String, gift: Dictionary, with: Dictionary, mine: bool) -> bool:
	var sent := Friends.send_off(game.sim, gift) if mine else {}
	if mine and sent.is_empty():
		return false
	gift.merge(Friends.story_of(sent.get("item", {})))  # Something made together keeps its names.
	var n := party._gift_n + 1  # Known beforehand, because the answer can come before present() returns.
	_giving[n] = {"gift": gift, "mine": mine, "to": to, "why": with.get("why", ""), "sent": sent}
	party.present(to, gift, with)
	return true


## A guest pulls something up out of the satchel. It is wrapped and left where they stand.
func leave_gift(thing: Dictionary, index: int) -> void:
	var gift := {"kind": thing.kind, "id": thing.id}
	if not away.pal.is_empty() and Friends.can_be_given(game.content, gift) and Friends.held(game.sim, gift) > 0:
		neighbours.leave_gift(gift, index)
		return
	if party == null or not Friends.can_be_given(game.content, gift) or Friends.held(game.sim, gift) < 1:
		game.hud.cloth.refuse(index)
		return
	game.hud.cloth.open = false
	game.sound.effect("page", 1.2, 0.7)
	game.person.action = ""
	_give(party.host, gift, {"tile": [game.walker.tile.x, game.walker.tile.y], "why": "parcel"}, true)


## Something held out to somebody and let go over them. Returns whether it was taken for them.
func hand_to(job: Dictionary, points: Array) -> bool:
	if not hosting() or job.how not in ["gift", "dish"]:
		return false
	for point: Vector2 in points:
		var id := company.at(point, 46.0)
		if id != "":
			return _give(id, {"kind": job.how, "id": job.id}, {"why": "gift"}, true)
	return false


## The other phone has it, or never will.
func _answered(n: int, ok: bool) -> void:
	if not _giving.has(n):
		return
	var given: Dictionary = _giving[n]
	var is_too_new := _too_new.erase(given.to)
	_giving.erase(n)
	if not given.mine:
		if not ok and not is_too_new and party and not party.is_over():
			_owe(given.to, given.gift, given.why)
		return
	Friends.settle(game.sim, given.sent, ok)
	if ok:
		game.save()
	var thing := Friends.thing_name(game.content, given.gift)
	if not ok and is_too_new:
		say("too_new", {"host": _name_now(given.to)}, 5.0)
		return
	match given.why:
		"parcel":
			if ok:
				say("left_gift", {"host": _name_now(given.to)})
			else:
				say("no_room" if party and not party.is_over() else "gift_back", {"host": _name_now(given.to)}, 5.0)
		"gift":
			if ok:
				say("gave", {"name": _name_now(given.to), "thing": thing})
			else:
				say("gift_back", {"host": _name_now(given.to)}, 5.0)
		"pot":
			if ok:
				game.hud.say("In goes the %s." % thing, 2.5)
			else:
				say("pot_full" if party and not party.is_over() else "gift_back", {"host": _name_now(given.to), "thing": thing}, 5.0)


## A copy, a cushion or a bowl waits for them here. Nobody cheers over a blanket any more by then, so the cushion is just given.
func _owe(to: String, gift: Dictionary, why: String) -> void:
	_owed.get_or_add(to, []).append([gift, {"why": "" if why == "sewn" else why}])


## They do have it, though we had given up on them. `home` is the one it was given from.
func _arrived_after_all(to: String, gift: Dictionary, with: Dictionary, home: Dictionary) -> void:
	if _owed.has(to):
		_owed[to] = _owed[to].filter(func(owed: Array) -> bool: return not is_same(owed[0], gift))
	if with.get("why") not in ["parcel", "gift", "pot"] or not is_same(home, game.sim.state) or not Friends.let_go(game.sim, gift):
		return
	game.save()
	var text := _start_name(Friends.say("gave", {"name": _name_now(to), "thing": Friends.thing_name(game.content, gift)}))
	if _turning:
		_waiting_text = (_waiting_text + " " + text).strip_edges()
	elif _waiting_text != "" and game.hud.toast_text() == _waiting_text:
		game.hud.say(_waiting_text + " " + text, 6.0)
	else:
		game.hud.say(text, 4.0)


func _name_now(id: String) -> String:
	return called(id) if party and party.people.has(id) else str(_last_names.get(id, _parting_names.get(id, "your friend")))


## Something somebody hands over. Returns whether there was somewhere to put it. Called once for each present.
func _take(from: String, gift: Dictionary, with: Dictionary) -> bool:
	var why := str(with.get("why", ""))
	if why == "bowl" and Friends._is(gift.get("kind"), "dish") and Friends.is_too_new(game.content, gift):
		gift = {"kind": "dish", "id": "pot_luck"}  # Nobody who put something in the pot goes without.
	if not Friends.can_be_given(game.content, gift):
		if Friends.is_too_new(game.content, gift):
			party.tell("too_new", {}, from)  # Said before the answer, so they know why.
		return false
	var thing := Friends.thing_name(game.content, gift)
	if not hosting():
		if from != party.host or not Friends.is_given_by_hosts(gift):
			return false
		Friends.receive(game.sim, gift)
		game.hud.bump()
		match why:
			"copy": game.hud.say(Friends.say("build_copy"), 5.0)
			"sewn": pass  # The blanket says it.
			"bowl": say("pot_done", {"dish": Kitchen.about(gift.id).name}, 5.0)
			_: say("given", {"name": called(from), "thing": thing})
		return true
	if why == "pot":
		return _into_pot(from, gift)
	var at := company.tile_of(from) if company.people.has(from) else Vector2i(4, 4)
	var parcel := Friends.leave_parcel(game.sim, gift, at, _card(from).name, game.clock.now(), _in_use())
	if parcel.is_empty():
		return false
	guests.did(from, "parcel")
	game.hands.look_again()
	game.home.refresh()
	game.home.pop(int(parcel.uid), 0.25)
	if game.shore == null:
		game.hands.thud(Friends.PARCEL, 0.8)
	say("parcel_from", {"name": called(from)}, 4.5)
	return true


## Tiles where somebody stands or something is being built.
func _in_use() -> Dictionary:
	var out := company.tiles().merged({company.tile_of("me"): "me"})
	for tile in _site_cells() if not site.is_empty() else []:
		out[tile] = "site"
	return out


## The host opens one, today or any other day.
func open_parcel(item: Dictionary) -> void:
	game.walker.go([Sim.tile_of(item)] as Array[Vector2i], true, func() -> void: unwrap(item))


func unwrap(item: Dictionary) -> void:
	var node: Node3D = game.home.things.get(int(item.uid))
	var at: Vector3 = node.global_position + Vector3(0, 0.4, 0) if node else game.person.global_position
	var gift := Friends.open_parcel(game.sim, item)
	if gift.is_empty():
		if item in game.sim.state.home.items:
			say("parcel_later")
		return
	game.home.refresh()
	game.crabs.sparkle(at)
	game.crabs.tune([0, 4, 7, 12], 0.09, 0.4)
	game.sound.effect("gift", 1.0, 0.8)
	game.buzz(0.4)
	var mesh := _mesh_of(gift)
	if mesh:
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(mesh, flying)
		flying.global_position = at
		flying.scale = Vector3.ONE * (0.6 if gift.kind == "stored" else 1.0)
		game.into_satchel(flying, flying.queue_free)
	say("parcel_open", {"thing": _start_name(Friends.thing_name(game.content, gift)), "name": Friends.name_of(str(item.get("from", "")))}, 5.0)


func _mesh_of(gift: Dictionary) -> Mesh:
	match gift.kind:
		"gift": return PlantModels.gift(gift.id)
		"seed": return PlantModels.body(gift.id, 0)
		"dish": return FoodModels.bowl(gift.id)
		"stored": return ObjectModels.get_mesh(gift.id)
	return null


# --- One pot for everybody ----------------------------------------------------------------------------------------


## Whether friends have put things in the pot that is waiting. Then the host's own go in with them.
func sharing_pot() -> bool:
	return _pot_shared and not game.cooking.pot.is_empty()


func _into_pot(from: String, gift: Dictionary) -> bool:
	var fires: Array = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "fire_ring" and game.sim.is_on(i))
	var cooking: Cooking = game.cooking
	if fires.is_empty() or gift.kind != "gift" or not Kitchen.is_edible(game.content, gift.id) or game.shore or cooking.busy() or cooking.pot.size() >= Kitchen.MOST:
		return false
	if cooking.pot.is_empty() or not _pot_shared and not game.hud.cloth.open:
		cooking.pot.clear()
		cooking._fire = int(fires[0].uid)
	if not game.home.things.has(cooking._fire):  # The one it began on has been put away.
		cooking._fire = int(fires[0].uid)
	_pot_shared = true
	guests.did(from, "pot")
	Friends.receive(game.sim, gift)
	cooking.pot.append(gift.id)
	cooking._toss(gift.id, cooking.pot.size(), company.people[from].person if company.people.has(from) else null)
	if game.hud.cloth.open and game.satchel.mode == "cooking":
		game.satchel._pull = -1  # A finger already down on the cloth would come up on something else.
		game.hud.cloth.held = -1
		game.satchel.fill()
	var thing := "some " + game.content.plants[gift.id].gift as String
	say("pot_in", {"name": called(from), "thing": thing}, 3.0)
	for id: String in others():
		if id != from:
			party.tell("pot", {"name": called(from), "id": gift.id}, id)
	_pot_wait = POT_WAITS if cooking.pot.size() < Kitchen.MOST else 1.2
	return true


func _cook_together() -> void:
	if not sharing_pot() or game.cooking.busy():
		return
	if game.hud.cloth.open:  # The host is still choosing, or has a hand in the satchel.
		_pot_wait = 2.0
		return
	game.cooking.start(false)
	_pot_shared = game.cooking.busy()


## Friends have put something in and it is time to go. Nobody goes home without their bowl.
func _serve_now() -> void:
	if sharing_pot() and not game.cooking.busy():
		game.cooking.start(false)
	if _pot_shared and game.cooking.busy():
		served(game.cooking._dish)


## A pot is ready. Whoever is here gets a bowl.
func served(dish: String) -> void:
	_pot_shared = false
	_pot_wait = 0.0
	if hosting():
		for id: String in others():
			_give(id, {"kind": "dish", "id": dish}, {"why": "bowl"}, false)


## A guest at the fire.
func open_pot(fire: Dictionary) -> void:
	if not away.pal.is_empty():
		say("pot_out", {"host": host_name()})
		return
	game.walker.go([Sim.tile_of(fire)] as Array[Vector2i], true, func() -> void:
		if party == null or not away.on():
			return
		var now := away.sim.by_uid(int(fire.uid))
		if now.is_empty() or not away.sim.is_on(now):
			say("fire_out")
		elif not company.people.has(party.host) or company.people[party.host].down:
			say("pot_out", {"host": called(party.host)})
		elif Kitchen.larder(game.sim).is_empty():
			say("pot_empty")
		else:
			game.satchel.open("pot"))


func fill(cloth: Cloth) -> void:
	for id: String in Kitchen.larder(game.sim):
		var left := Friends.held(game.sim, {"kind": "gift", "id": id})
		if left > 0:
			var gift: String = "ginger" if id == "ginger" else game.content.plants[id].gift
			cloth.things.append({"kind": "food", "id": id, "picture": game.hud.thumbs.get("gift:" + id), "under": "%d picked" % left, "name": _start_name(gift)})


func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	var gift := {"kind": "gift", "id": thing.id}
	if party:
		_give(party.host, gift, {"why": "pot"}, true)


# --- Building together --------------------------------------------------------------------------------------------


func is_building_on(tile: Vector2i) -> bool:
	return not site.is_empty() and tile in _site_cells()


func is_building_on_any(tiles: Array) -> bool:
	return not site.is_empty() and tiles.any(is_building_on)


func _site_cells() -> Array[Vector2i]:
	return game.here_sim().cells(site.id, Vector2i(int(site.tile[0]), int(site.tile[1])), int(site.turn))


## The host has picked something. It is set out on the nearest clear ground.
func start_building(id: String) -> void:
	game.hud.close()
	if not hosting():
		return
	var tile: Variant = Friends.room_for(game.sim, id, game.walker.tile, company.tiles().merged({company.tile_of("me"): "me"}))
	if tile == null:  # Only where somebody stands. They step aside.
		tile = Friends.room_for(game.sim, id, game.walker.tile)
	if tile == null:
		var size: Vector2i = game.content.size_of(id, 0)
		say("build_no_room", {"wide": size.x, "deep": size.y}, 5.0)
		return
	_set_site(Friends.new_site(id, tile))
	party.tell("site", _site_for_others())
	game.hud.say(Friends.build(id).say + " " + Friends.say("build_go"), 6.0)


func _site_for_others() -> Dictionary:
	return {"id": site.id, "tile": site.tile, "turn": site.turn, "done": site.done, "need": site.need, "many": site.by.size()} if not site.is_empty() else {}


func _set_site(to: Dictionary) -> void:
	var known: Dictionary = Friends.build(str(to.get("id", "")))
	if known.is_empty() or not to.get("tile") is Array or to.tile.size() != 2:
		site = {}
		if is_instance_valid(_site_node):
			_site_node.queue_free()
		_site_node = null
		return
	var fresh: bool = site.is_empty() or site.id != to.id or Friends.tile(site.tile) != Friends.tile(to.tile) or not is_instance_valid(_site_node)
	site = to
	site.need = int(known.steps)
	site.done = clampi(int(to.get("done", 0)), 0, site.need)
	site.turn = 0
	if fresh:
		_helped = false
		if is_instance_valid(_site_node):
			_site_node.queue_free()
		_site_node = BuildingSite.new()
		game.here_home().add_child(_site_node)
		_site_node.build(game.look, site)
		_site_node.position = game.here_home().thing_middle(site.id, Vector2i(int(site.tile[0]), int(site.tile[1])), 0, false)
		if not hosting():
			game.hud.say(known.say + " " + Friends.say("build_go"), 5.0)
	else:
		_site_node.site = site
		_show_progress()


func _show_progress() -> void:
	_site_node.show_done(int(site.done))
	game.hands.thud(site.id if site.id != "sandcastle" else "earth", 0.6)
	game.crabs.tune([Chores.TUNE[mini(int(site.done), Chores.TUNE.size() - 1)]], 0.1, 0.3)


func _site_has(at: Vector2) -> bool:
	if site.is_empty() or not is_instance_valid(_site_node):
		return false
	var tile: Variant = game.here_home().tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
	return tile != null and tile in _site_cells() or game.screen_gap(_site_node.global_position + Vector3(0, 0.4, 0), at) < 40.0


## Goes over and keeps at it until it is done or the player walks off. Whoever sets out to help is one of the builders, so
## that somebody with far to walk isn't left out of it.
func _lend_a_hand() -> void:
	if hosting():
		_count_in("me")
	else:
		ask_host("help", {"coming": true})
	game.walker.go(_site_cells(), true, func() -> void: _work(game.walker.errand))


func _work(errand: int) -> void:
	var on := _site_node
	while party and not site.is_empty() and errand == game.walker.errand and on == _site_node:
		var person: PersonModel = game.person
		person.action = Chores.action_for(_site_node.how())
		for i in 3:
			person.strike = 1.0
			await get_tree().create_timer(STEP / 3.0).timeout
			if party == null or site.is_empty() or errand != game.walker.errand or on != _site_node:
				break
		if party == null or site.is_empty() or errand != game.walker.errand or on != _site_node:
			break
		if hosting():
			_help("me")
		else:
			if _helped and int(site.done) == int(site.need) - 1 and int(site.get("many", 2)) < 2:
				say("build_more")
				break
			_helped = true
			ask_host("help")
		if hosting() and not site.is_empty() and int(site.done) == int(site.need) - 1 and site.by.size() < 2:
			say("build_more")
			break
	if errand == game.walker.errand and game.person.action in ["hammer", "pat", "tie", "dig"]:
		game.person.action = ""


## Host only: somebody is on their way to help.
func _count_in(id: String) -> void:
	if not site.is_empty() and id not in site.by:
		site.by.append(id)
		party.tell("site", _site_for_others())


## Host only: somebody has done a step's worth.
func _help(id: String) -> void:
	if site.is_empty():
		return
	var many: int = site.by.size()
	var counted := Friends.help(site, id)
	if not counted and site.by.size() == many:
		return
	if counted:
		_show_progress()
	if not Friends.is_done(site):
		party.tell("site", _site_for_others())
		return
	var names := []
	for who: String in site.by:
		var name: String = Friends.shown(game.sim) if who == "me" else _names_of.get(who, "")
		if name not in names:
			names.append(name)
	var now: float = game.clock.now()
	var built := site
	_set_site({})
	party.tell("site", {})
	var item := Friends.finish(game.sim, built, names, now)
	var copy := {"kind": "stored", "id": Friends.build(built.id).copy, "by": names, "built_utc": now}
	for who: String in built.by:
		guests.did(who, "build")
		if who == "me":
			Friends.receive(game.sim, copy)
		elif party.people.has(who):
			_give(who, copy, {"why": "copy"}, false)
		else:
			_owe(who, copy, "copy")
	for some: Dictionary in _mirror.changes(game.sim.state):  # So that it stands there as the site goes.
		party.tell("now", some)
	game.hands.look_again()
	game.home.refresh()
	if item.has("uid"):
		game.home.pop(int(item.uid), 0.2)
	party.tell("built", {"id": built.id, "by": names})
	_celebrate(built.id, names)


func _celebrate(id: String, names: Array) -> void:
	if Friends.build(id).is_empty():
		return
	game.crabs.tune([0, 4, 7, 12, 16, 19], 0.11, 0.5)
	game.buzz(0.6)
	game.person.play("cheer")
	for g: Company.Guest in company.people.values():
		g.person.play("cheer")
	for item: Dictionary in game.here_sim().state.home.items:
		if item.id == id and item.has("by") and game.here_home() and game.here_home().things.has(int(item.uid)):
			game.crabs.sparkle(game.here_home().things[int(item.uid)].global_position + Vector3(0, 0.6, 0))
	game.hud.say(Friends.say("build_done", {"thing": game.content.name_of(id), "names": Friends.listed(names.map(Friends.name_of))}) + (" " + Friends.say("build_copy") if hosting() else ""), 6.0)


## Who made this, and when.
func tell_builders(thing: Dictionary) -> void:
	var words: String = game.words.objects.get(thing.id, "")
	var by := Friends._list(thing.get("by"))  # A neighbour's present says whose it was, in one word.
	if not by.is_empty():
		var day := Time.get_date_dict_from_unix_time(int(float(thing.get("built_utc", 0.0)) + GameClock.zone()))
		var date := "%d %s" % [day.day, ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][day.month]]
		words = Friends.say("built_by", {"names": Friends.listed(by.map(Friends.name_of)), "date": date}) + " " + words
	game.hud.say(words, 5.0)


# --- Hands --------------------------------------------------------------------------------------------------------


## A touch on somebody. From far off it walks up to them. Close by it holds out a hand, takes theirs or lets go.
func _touch(id: String) -> void:
	if company.hands.get("me", "") == id or company.hands.get(id, "") == "me":
		_let_go(id)
		return
	if _time < float(_offers.get(id, 0.0)):
		_offers.erase(id)
		_walk_up(id, func() -> void:
			party.tell("hand", {"do": "take"}, id)
			company.hands["me"] = id
			_tell_hands()
			say("holding", {"name": called(id)}))
		return
	var near: bool = company.body(id).global_position.distance_to(game.person.global_position) < 2.4
	if not near:
		_walk_up(id, Callable())
		return
	_walk_up(id, func() -> void:
		party.tell("hand", {"do": "offer"}, id)
		say("offered", {"name": called(id)}))


func _walk_up(id: String, then: Callable) -> void:
	if game.person.action in Company.SITS or company.people[id].seated:
		if then.is_valid() and game.person.global_position.distance_to(company.body(id).global_position) < 2.4:
			then.call()
			return
	game.walker.go([company.tile_of(id)] as Array[Vector2i], true, func() -> void:
		if then.is_valid() and party and company.people.has(id) and not company.people[id].down:
			then.call())


func _hand(id: String, with: Dictionary) -> void:
	match with.get("do"):
		"offer":
			_offers[id] = _time + OFFER_FOR
			company.gesture(id, "point")
			game.buzz(0.2)
			say("offer", {"name": called(id)}, 5.0)
		"take":
			say("holding", {"name": called(id)})
		"drop":
			if company.hands.get("me", "") == id:
				_let_go(id)


func _tell_hands(to := others()) -> void:
	var leader: String = company.hands.get("me", "")
	for id: String in to:
		party.tell("hands", {"l": "you" if id == leader else leader}, id)


func _hands(id: String, leader: String) -> void:
	company.hands.erase(id)
	if leader == "you":
		company.hands[id] = "me"
	elif company.people.has(leader) and leader != id:
		company.hands[id] = leader


## Of one person, or of whoever leads, or of somebody who is led.
func _let_go(id := company.partner("me")) -> void:
	if id == "":
		return
	if company.hands.get("me", "") == id:
		company.hands.erase("me")
		_tell_hands()
	else:
		company.hands.erase(id)
		party.tell("hand", {"do": "drop"}, id)
	say("let_go", {}, 2.0)


## People can walk in a line, each led by the next, but not in a ring, which is what two people make who take each
## other's hands at the same moment. Whoever goes first of them leads the rest.
func _break_ring() -> void:
	var ring := ["me"]
	var next: String = company.hands.get("me", "")
	while next != "" and next not in ring:
		ring.append(next)
		next = company.hands.get(next, "")
	if next == "me" and not ring.slice(1).any(_goes_before_me):
		company.hands.erase("me")
		_tell_hands()


## Whoever is led keeps beside whoever leads.
func _follow() -> void:
	_break_ring()
	var leader: String = company.hands.get("me", "")
	if leader == "" or not company.people.has(leader):
		return
	var to := company.tile_of(leader)
	var mine := company.tile_of("me")
	if maxi(absi(to.x - mine.x), absi(to.y - mine.y)) <= 1 and to != mine or game.person.action in Company.SITS and not company.people[leader].walker.is_walking():
		return
	var taken := company.tiles()
	for r in [1, 2]:  # In a tight corner, a step further off.
		var beside := {}
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := to + Vector2i(x, y)
				if t != to and game.open_at_home(t) and not taken.has(t):
					beside[t] = true
		if beside.has(mine):
			return
		if not beside.is_empty():
			var tiles: Array[Vector2i] = []
			tiles.assign(beside.keys())
			game.walker.go(tiles, false)  # Things built in the way don't part them: go squeezes through.
			return


# --- Seats --------------------------------------------------------------------------------------------------------


## A place on this that nobody is sitting on, the nearest first: [where, which way, how]. [] if there is none.
func free_seat(item: Dictionary, quiet := false) -> Array:
	var home: Home = game.here_home()
	if not home.things.has(int(item.uid)):
		return []
	var node: Node3D = home.things[int(item.uid)]
	var all := ObjectModels.seats(item.id) if not others().is_empty() or item.id == "feast_table" else [ObjectModels.seat(item.id)]
	var best := []
	var near := INF
	for seat: Array in all:
		var at: Vector3 = node.position + home.way_out(item) * (seat[0] as Vector3)
		var taken := company.people.values().any(func(g: Company.Guest) -> bool: return not g.down and g.stance.get("a", "") in Company.SITS and (g.stance.at as Vector3).distance_to(at) < 0.6)
		var gap: float = at.distance_to(game.person.position)
		if not taken and gap < near:
			near = gap
			best = seat
	if best.is_empty() and not quiet:
		say_taken()
	return best


## The player has just sat down on this. `beside` somebody, it is settle.gd that finds another place if two want this one.
func sat_on(item: Dictionary, beside := false) -> void:
	_seat = {"uid": int(item.uid), "tile": Sim.tile_of(item), "turn": int(item.turn), "errand": game.walker.errand, "beside": beside}


## Gets up if the seat has been carried off, or if somebody who goes first sat down in it at the same moment. Whoever
## sat in the middle by themselves moves up.
func _keep_seat() -> void:
	if _was_down or _seat.is_empty() or _seat.errand != game.walker.errand or not game.walker._hop.is_empty():
		return
	var item: Dictionary = game.here_sim().by_uid(_seat.uid)
	if item.is_empty() or Sim.tile_of(item) != _seat.tile or int(item.turn) != _seat.turn:
		game.walker.stop()
		return
	var here: Vector3 = game.person.position
	for id: String in company.people:
		var stance: Dictionary = company.people[id].stance
		if not _seat.beside and not company.people[id].down and stance.get("a", "") in Company.SITS and (stance.at as Vector3).distance_to(here) < 0.6 and _goes_before_me(id):
			game.walker.stop()
			game.uses.sit(item)
			return
	if item.id in ["bench", "tarp_shelter"] and not others().is_empty():
		var node: Node3D = game.here_home().things[int(item.uid)]
		var seat := free_seat(item, true)
		if not seat.is_empty() and (node.position + game.here_home().way_out(item) * (ObjectModels.seat(item.id)[0] as Vector3)).distance_to(here) < 0.3:
			game.walker.take_seat(Transform3D(Basis(Vector3.UP, game.person.rotation.y), node.position + game.here_home().way_out(item) * seat[0]), seat[2])


## Asks each part whether a touched thing is its business. True if one took it.
func use(thing: Dictionary) -> bool:
	for part in parts:
		if part.use(thing):
			return true
	return false


func say_taken() -> void:
	say("taken", {}, 3.0)


# --- Touch --------------------------------------------------------------------------------------------------------


func button_has(at: Vector2) -> bool:
	return _button.modulate.a > 0.4 and Rect2(_button.position, _button.size).grow(10).has_point(at)


## Whether a touch was for somebody, for the building site or for the speech button.
func tap(at: Vector2) -> bool:
	if party == null or not (hosting() or away.on()):
		return false
	if button_has(at):
		game.sound.effect("tap", 1.0, 0.5)
		open_words()
		return true
	for part in parts:
		if part.tap(at):
			return true
	var id := company.at(at)
	if id != "":
		game.sound.play("tap")
		_touch(id)
		return true
	if _site_has(at):
		game.sound.play("tap")
		_lend_a_hand()
		return true
	if company.hands.has("me") and game.here_home().tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at)) != null:
		_let_go()  # Going one's own way.
	return false


func _show_button(dt: float) -> void:
	var on: bool = party != null and not others().is_empty() and (hosting() and game.mode == game.Mode.HOME or game.mode == game.Mode.VISITING) \
			and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.framing and not _turning
	_button.modulate.a = move_toward(_button.modulate.a, float(on), dt * 5.0)
	_button.visible = _button.modulate.a > 0.0
	var size: Vector2 = game.hud._root.get_viewport_rect().size
	_button.position = Vector2(size.x - 18.0 - BUTTON if game.hud.left_hand else 18.0, size.y - game.hud._safe.y - 84)


## A speech bubble on the same round of cloth as the cog.
func _draw_button() -> void:
	var c := Vector2.ONE * BUTTON * 0.5
	_button.draw_circle(c + Vector2(0, 2), BUTTON * 0.5 + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	_button.draw_circle(c, BUTTON * 0.5, Hud.CREAM, true, -1.0, true)
	_button.draw_circle(c, BUTTON * 0.5 - 2.0, Cloth.DYE, true, -1.0, true)
	var bubble := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		bubble.append(c + Vector2(cos(a) * 15.5, sin(a) * 11.5 - 2.0))
	_button.draw_colored_polygon(bubble, Hud.CREAM)
	_button.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 5), c + Vector2(1, 8), c + Vector2(-10, 16)]), Hud.CREAM)
	for x: float in [-6.5, 0.0, 6.5]:
		_button.draw_circle(c + Vector2(x, -2), 1.9, Cloth.DYE, true, -1.0, true)


# --- Pages --------------------------------------------------------------------------------------------------------


## Ten things to do and twenty to say. There is no way to type anything.
func open_words() -> void:
	var hud: Hud = game.hud
	var wide := 3 if Paper.text < 1.2 else 2
	var acts := Friends.gestures().map(func(g: Array) -> Control: return hud._answer(g[1], _do.bind(g[0]), 19))
	var says := Friends.phrases().map(func(p: Array) -> Control:
		var b := hud._answer(p[1], _speak.bind(p[0]), 19)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return b)
	for b: Button in acts:
		b.add_theme_color_override("font_color", Hud.CREAM)
	hud.open_parts(portrait.answers() + [hud.many(acts, wide, 218.0 if wide == 3 else 225.0), hud.many(says, 2 if Paper.text < 1.2 else 1, 300.0)], hud.close)


## `with` is somebody this answers, or "".
func _do(what: String, with := "") -> void:
	game.hud.close()
	game.person.play(what)
	if party:
		if with == "":
			party.tell("gesture", {"id": what})
		else:
			for id: String in others():  # Nobody knows their own id, so to them it is "you".
				party.tell("gesture", {"id": what, "with": "you" if id == with else with}, id)
		for part in parts:
			part.moved("me", what, with)


func _speak(what: String) -> void:
	game.hud.close()
	company.speak("me", Friends.phrase(what))
	if party:
		party.tell("say", {"id": what})
		for part in parts:
			part.spoke("me", what)


func open_page() -> void:
	game.sim.mark_seen("friends_page")  # Whoever has looked isn't asked again: not everybody has somebody to ask.
	var hud: Hud = game.hud
	if Friends.shown(game.sim) == "":
		_choose_name(open_page)
		return
	var names := others().map(called)
	if hosting():
		_page_waits = false
		door.page_gone()
		var parts := [hud._line(_start_name(Friends.say("with", {"names": Friends.listed(names) + (" is" if names.size() == 1 else " are")})) if not names.is_empty() else Friends.say("unheard" if door.is_unheard() else "alone"))]
		if names.size() < Party.MOST - 1:
			parts.append(hud._answer("Invite a friend", door.invite))
			parts.append(hud._answer("Share your code, " + door.code_text(), door.share))
		if not names.is_empty() and site.is_empty() and game.mode == game.Mode.HOME:
			parts.append(hud._answer("Build something together", _choose_build))
		if not typed_names().is_empty():
			parts.append(hud._answer("Report a name", report.bind(typed_names(), open_page), 18))
		if not names.is_empty():
			parts.append(hud._answer("Send somebody home", _choose_who_goes, 18))
		parts.append(hud._answer("Say goodnight", _ask_goodnight if not names.is_empty() else func() -> void:
			hud.close()
			goodnight()))
		parts.append(hud._answer("Close", hud.close, 18))
		_home_page = parts[0]
		hud.open_parts(parts, hud.close)
	elif not away.pal.is_empty():
		var options := [["Stay a while", hud.close], ["Walk home", go_home]]
		if game.shore:
			options.push_front(["Back up to the garden", away.go_up])
		elif away.has_beach():
			options.push_front(["Down to the beach", away.go_down])
		if guests.can_write():
			options.insert(options.size() - 1, [Friends.say_in("guest_book", "door"), guests.ask])
		hud.open_choice(Friends.say("visiting_copy", {"host": host_name()}), options)
	elif away.on():
		hud.open_choice(Friends.say("visiting", {"host": called(party.host)}), [["Stay a while", hud.close]] + ([[Friends.say_in("guest_book", "door"), guests.ask]] if guests.can_write() else []) + [["Walk home", go_home]] + ([["Report a name", report.bind(typed_names(), open_page)]] if not typed_names().is_empty() else []))
	elif party:
		_wait_page()
	elif not Friends.on():
		neighbours.open_page()
	else:
		var more := [hud._answer("Friends who are away", neighbours.open_page)] if Visits.on() else []
		hud.open_parts([hud._line(Friends.say("open"), 19), hud._answer("Open my home", _host_now), hud._answer("Visit a friend", func() -> void: _ask_code("code", Gate.written(_last_code) if _last_code != "" else ""))] + more + [
			hud._answer("I'm called " + Friends.name_of(Friends.shown(game.sim)), _choose_name.bind(open_page)), hud._answer("Close", hud.close, 18)], hud.close)


func _host_now() -> void:
	game.hud.close()
	game.hud.say(Friends.say("signing_in"), 8.0)
	door.open_home()


func _choose_who_goes() -> void:
	if others().size() == 1:
		_ask_to_go(others()[0])
		return
	game.hud.open_choice(Friends.say("send_home_who"), others().map(func(id: String) -> Array: return [called(id), _ask_to_go.bind(id)]) + [["Back", open_page]])


func _ask_to_go(id: String) -> void:
	if not others().has(id):  # They have gone meanwhile.
		open_page()
		return
	game.hud.open_choice(Friends.say("send_home", {"name": called(id)}), [["Send them home", func() -> void:
		game.hud.close()
		send_home(id)], ["Back", open_page]])


## They hear that the visit is over, as after a goodnight, and can't come back until the home is opened another time.
func send_home(id: String) -> void:
	if hosting() and party.people.has(id):
		party.send_home(id)
		door.gate.send_home(id)


func _ask_goodnight() -> void:
	game.hud.open_choice(Friends.say("goodnight"), [["Goodnight", func() -> void:
		game.hud.close()
		goodnight()], ["Not yet", game.hud.close]])


func _wait_page() -> void:
	var hud: Hud = game.hud
	_at_door = door.gate.is_expected()
	_wait_line = hud._line(Friends.say("at_door" if _at_door else "looking" if _looking_for < LONG_LOOK else "looking_long"))
	hud.open_parts([_wait_line, hud._answer("Stop looking", func() -> void:
		hud.close()
		stop())])


## Apple says nothing when a home is closed, or has as many people in it as there can be. So after a while we do.
func _keep_looking(dt: float) -> void:
	if hosting() or party.host != "" or door.code == "":
		return
	var before := _looking_for
	_looking_for = _looking_for + dt if not door.gate.is_expected() else 0.0
	if (door.gate.is_expected() != _at_door or before < LONG_LOOK and _looking_for >= LONG_LOOK) and is_instance_valid(_wait_line) and _wait_line.is_visible_in_tree():
		_wait_page()


## Somebody has the code, which may have been passed on, or came by Apple's invite, which doesn't tell us whom it was for.
## So the host has a look. The question waits while something else is open, apart from the page the invite was sent from.
func _answer_door() -> void:
	_knocks = _knocks.filter(func(k: String) -> bool: return hosting() and door.gate.is_waiting(k))
	var asking := is_instance_valid(_question) and _question.is_visible_in_tree()
	if asking and not _asked_about in _knocks:
		game.hud.close()  # They have gone again.
		return
	if asking or _knocks.is_empty() or game.mode == game.Mode.MOVING or game.hud.is_open() and not (is_instance_valid(_home_page) and _home_page.is_visible_in_tree()):
		return
	var id: String = _knocks[0]
	var hud: Hud = game.hud
	var name := str(door.gate.people[id].name).replace("\n", " ").left(24)
	_question = hud._line(Friends.say("knock", {"name": name}))
	_asked_about = id
	hud.open_parts([_question, hud._answer("Let them in", func() -> void:
		hud.close()
		door.gate.open(id)), hud._answer("Not now", func() -> void:
		hud.close()
		door.gate.turn_away(id))])


## Before the first friend, the player hears who sees their name, also if Nipper has asked for it already.
func _choose_name(then: Callable, asks := "who") -> void:
	game.ask_you(Friends.say(asks), func(chosen: String) -> void:
		if not FitName.is_fit(Friends.tidy_call(chosen)):
			_choose_name(then, "who_not")
			return
		Friends.call_me(game.sim, chosen)
		game.sim.state.friends.shown = true
		tell_name()
		game.save()
		then.call())


## Friends hear of another name, those who are here and those who are out.
func tell_name() -> void:
	neighbours.tell_name()
	if party:
		party.change_me(_me())


## Names that were typed, by those who are here.
func typed_names() -> Array:
	var out := []
	for id: String in others():
		var name: String = _card(id).name
		if Friends.is_typed(name) and name not in out:
			out.append(name)
	return out


## A name nobody should have to read. The player writes to us from their own mail, and sees another in its place.
func report(names: Array, back: Callable) -> void:
	var hud: Hud = game.hud
	if names.size() > 1:
		hud.open_choice(Friends.say("report_which"), names.map(func(n: String) -> Array: return [Friends.name_of(n), report.bind([n], back)]) + [["Back", back]])
		return
	var name: String = names[0]
	hud.open_choice(Friends.say("report", {"name": Friends.name_of(name)}), [["Write the email", func() -> void:
		OS.shell_open("mailto:%s?subject=%s&body=%s" % [Friends._data.report_to, "A name in the game".uri_encode(), ("The name: " + Friends.name_of(name)).uri_encode()])
		Friends.hide(game.sim, name)
		game.save()
		back.call()], ["Only hide it", func() -> void:
		Friends.hide(game.sim, name)
		game.save()
		back.call()], ["Back", back]])


func _choose_build() -> void:
	var options := Friends.builds().map(func(b: Dictionary) -> Array: return [game.content.name_of(b.id), start_building.bind(b.id)])
	options.append([game.content.name_of(Friends.BLANKET), sewing.set_out])
	game.hud.open_choice(Friends.say("build_what"), options + [["Not now", game.hud.close]])


func _ask_code(words := "code", typed := "") -> void:
	var hud: Hud = game.hud
	var field := LineEdit.new()
	field.placeholder_text = "8 letters and numbers"
	field.max_length = 12
	field.select_all_on_focus = true
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size.y = 54
	field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	field.add_theme_font_size_override("font_size", mini(Paper.pt(26), 32))  # Larger, and the hint is cut off.
	field.add_theme_color_override("font_placeholder_color", Color(Paper.INK, 0.62))
	var go := hud._answer("Go", func() -> void:
		var code := Gate.read_code(field.text)
		if code != "":
			DisplayServer.virtual_keyboard_hide()
			visit(code)
		else:
			_ask_code("code_not_quite", field.text))
	field.text = typed
	hud.open_parts([hud._line(Friends.say(words)), field, go, hud._answer("Back", open_page, 18)], hud.close)
