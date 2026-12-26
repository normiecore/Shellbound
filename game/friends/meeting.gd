class_name Meeting
extends RefCounted
## Friends who are both playing find each other by themselves, once visits are on. Whoever is at home looks for friends who
## have the key to it, and whoever is in the kept copy of a friend's home looks for that friend. When the two are
## connected the copy becomes the home itself, where everybody stands. When the friend goes, it is a copy again, and the
## guest can stay. Nobody is asked anything, because they were let in long ago. friends/together.gd holds it.

const HEAR_FIRST := 4.0  ## Seconds a guest waits while I look for what they left by the door.
const ALONE := 2.0  ## Seconds after the last guest has gone before my home is my own again.
const SAY_AFTER := 3.0  ## Seconds somebody waits before I hear of it, when I am busy with something.

var together: Together
var pal := {}  ## The friend whose home I am in while they are there too, and {} otherwise. Out in their copy, it is Away.pal.
var _hold := HEAR_FIRST
var _asked := false  ## Whether I have looked by the door for those who wait now.
var _alone := 0.0
var _waited := 0.0
var _said := false
var _sent_away := {}  ## IDs of those I have sent home. They can still go to the copy.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


## Whom to look for now, as Door.quietly takes it: [whether it is my home, the secret], or [].
func _wanted() -> Array:
	if not Friends.on() or not together.door.can() or not together.neighbours.is_open() or together.away.on() and _friend().is_empty():
		return []
	if together.away.on():
		var theirs := Visits.live(_friend().get("key", ""))
		return [false, theirs] if theirs != "" else []
	var key: String = Visits.of(game.sim).key
	return [true, Visits.live(key)] if key != "" and not Visits.friends(game.sim).is_empty() else []


## The friend whose home I am in, whether they are there or not.
func _friend() -> Dictionary:
	return together.away.pal if not together.away.pal.is_empty() else pal


## Whether what goes on now came about by itself.
func is_on() -> bool:
	return together.door.quiet_for != ""


## Somebody I am looking for out here has let me in, or is about to.
func is_calling() -> bool:
	return is_on() and together.party == null and together.away.on()


func step(dt: float) -> void:
	if not together.away.on():
		pal = {}
	if together._turning or game.mode in [game.Mode.LOADING, game.Mode.WAKING, game.Mode.NAMING]:
		return
	var door := together.door
	if together.party == null and not door.is_leaving():
		var to := _wanted()
		if to.is_empty():
			door.stop_quietly()
		elif door.quiet_for != Door.who_for(to[0], to[1]):
			door.quietly(to[0], to[1])
	if is_on() and not together.away.on():
		_let_in(dt)
		_end_alone(dt)


# --- At my own home -----------------------------------------------------------------------------------------------


## Whoever knocks knows my key, so they may come in. I finish what I am doing first.
func _let_in(dt: float) -> void:
	var gate := together.door.gate
	var waiting := together._knocks.filter(gate.is_waiting)
	for id: String in waiting.filter(func(w: String) -> bool: return _sent_away.has(w)):
		gate.turn_away(id)
		waiting.erase(id)
	together._knocks = waiting
	if waiting.is_empty():
		_asked = false
		_said = false
		_hold = HEAR_FIRST
		_waited = 0.0
		return
	if not _asked:
		_asked = true
		together.neighbours.look_at_door()
	_hold = _hold - dt if together.neighbours.is_at_door() else 0.0
	if _hold > 0.0:
		return
	if together.party == null:
		_waited += dt
		if not _is_free():
			if _waited > SAY_AFTER and not _said and game.hud.toast_text() == "" and not game.hud.is_open():
				_said = true
				together.say("friend_waits", {}, 6.0)
			return
		together.begin_at_home()
		_alone = 0.0
	for id: String in waiting:
		gate.open(id)


func _is_free() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and not game.stories.is_showing() and not game.hud.is_open() \
			and not game.hud.cloth.open and not game.hands.busy() and not game.postcards.is_open() and not game.travel.busy and not game.build.on


## With nobody here any more everything is as it was before they came.
func _end_alone(dt: float) -> void:
	_alone = _alone + dt if together.party and together.party.people.is_empty() else 0.0
	if _alone > ALONE:
		_alone = 0.0
		together.stop()


func sent_home(id: String) -> void:
	if is_on():
		_sent_away[id] = true


# --- At a friend's ------------------------------------------------------------------------------------------------


## Their home is here as it is now. Whether the copy can give way to it at once.
func can_join() -> bool:
	return not together._turning and game.mode == game.Mode.VISITING and game.shore == null and not together.away.pal.is_empty()


## On their beach there is no company, so the player hears that somebody is up in the garden.
func call_up() -> void:
	if game.shore != null and not _said and game.hud.toast_text() == "" and not game.hud.is_open():
		_said = true
		together.say("friend_home_up", {"name": together.host_name()}, 6.0)


## The copy becomes the home itself. Where the giant crab has gone elsewhere since, the page is turned.
func join(state: Dictionary) -> void:
	var away := together.away
	pal = away.pal
	pal.visited_utc = game.clock.now()
	_said = false
	if state.crab.place == away.sim.state.crab.place and state.crab.next_place == away.sim.state.crab.next_place:
		away.join(state)
		return
	var of := together.party
	together._turning = true
	game.hud.close()
	await game._turn_page(func() -> void:
		if together.party == of and not away.pal.is_empty():  # Otherwise they have gone again, and it stays a copy.
			away.join(state)
		elif not away.pal.is_empty():
			pal = {})
	together._turning = false


## They have gone, and I am still in their garden.
func can_stay(why: String) -> bool:
	return is_on() and why != "sent" and not pal.is_empty() and together.away.on() and together.neighbours.is_open() and Visits.knows(game.sim, pal)


func stay() -> void:
	if together.away.room_number() > 0:  # A kept copy has no rooms.
		together.away.indoors.out_now()
	var whose := pal
	pal = {}
	together.away.keep(whose, together.neighbours.copies.get(int(whose.uid), {}))
