class_name Touches
extends VisitPart
## Things in a friend's home that answer a guest: lamps, the chime, the perch and water, and the animals who live there.
## A guest's own phone walks, plays the sound and shows the splash at once. A light changes only when the host's phone
## says so, or two copies of one lamp could disagree. At a friend's who is out, nobody else can hear, and lamps stay.
## Said between phones: touch {u} asks the host. rang {u, n} tells everybody else what was rung or splashed in, `n` steps
## lower. cooking {u} says a pot has started on that fire, and u 0 that it is done.

const LAMPS := ["lantern", "lantern_string", "small_lantern_string"]
const BELLS := ["shell_chime", "perch_post"]
const WATER := ["water_bowl", "small_pond"]
const LOWER := [0, 5, 12]  ## Semitones down for a second and a third person ringing in answer.
const ANSWERS := 6.0  ## Seconds in which somebody else's ring is an answer.
const LAMP_RESTS := 2.0  ## Seconds before one lamp can be switched again.
const REST := 1.0  ## Seconds between one person's touches.
const STEAMS := 7.0  ## Seconds before a pot nobody says is done stops steaming.
const COMES := 6.0  ## Metres from which a small crab hears a splash.

var _next := 0.0  ## When I can do something again.
var _switched := {}  ## Host: lamp to when a guest last switched it.
var _rung := {}  ## Thing to {t: when, n, who}.
var _cooks := false  ## Host: the others have been told of a pot.
var _fire := 0  ## Guest: the fire that steams.
var _steam_for := 0.0
var _steam: Array[MeshInstance3D] = []
var _bubble := 0.0


func ended() -> void:
	_switched.clear()
	_rung.clear()
	_cooks = false
	_stop_steam()


# --- A touch on this phone ----------------------------------------------------------------------------------------


func use(thing: Dictionary) -> bool:
	if thing.id not in LAMPS + BELLS + WATER:
		return false
	if visit.away.on():
		if thing.id in LAMPS and visit.party == null:
			return false
		game.here_home().pop(int(thing.uid), 0.10, false)
		game.hands.touched(thing.id)
		_go_to(thing)
		return true
	if not visit.hosting() or visit.others().is_empty() or thing.id in LAMPS:
		return false
	if thing.id in WATER:
		_go_to(thing)
		return true
	var n := _note(int(thing.uid), "me")  # The host rings from where they stand, as when alone.
	visit.party.tell("rang", {"u": int(thing.uid), "n": n})
	if n == 0:
		return false
	_sound(thing, n)
	return true


func _go_to(thing: Dictionary) -> void:
	if visit.company.hands.has("me"):
		visit._let_go()
	var uid := int(thing.uid)
	game.walker.go(game.here_sim().cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))), true, func() -> void: _reach(uid))


## My hands do it now. The host's phone hears of it.
func _reach(uid: int) -> void:
	if visit.away.on() and visit.party == null and visit.away.pal.is_empty():
		return  # They said goodnight as I walked up to it.
	var thing: Dictionary = game.here_sim().by_uid(uid)
	if thing.is_empty() or not game.here_home().things.has(uid) or visit._time < _next:
		return
	_next = visit._time + REST
	var n := 0
	if thing.id in WATER:
		_hands("splash", 1.1)
	else:
		_hands("pat", 0.5)
	if thing.id in LAMPS:
		game.sound.effect("tap", 1.1, 1.0)
	else:
		n = _note(uid, "me")
		_sound(thing, n)
	if visit.hosting():
		visit.party.tell("rang", {"u": uid, "n": n})
	elif visit.party:
		visit.ask_host("touch", {"u": uid})
	if thing.id in BELLS:
		game.stories.say("chime" if thing.id == "shell_chime" else "perch", 3.6)
	elif visit.away.on():
		visit.showing.tell_once(thing)


func _hands(action: String, seconds: float) -> void:
	var person: PersonModel = game.person
	person.action = action
	person.strike = 1.0
	await get_tree().create_timer(seconds).timeout
	if person.action == action:
		person.action = ""


## How far down it rings: a step lower than whoever rang just before, and after the third from the top again.
func _note(uid: int, who: String) -> int:
	var last: Dictionary = _rung.get(uid, {})
	var n := 0
	if not last.is_empty() and visit._time - last.t < ANSWERS:
		n = last.n if last.who == who else (last.n + 1) % LOWER.size()
	_rung[uid] = {"t": visit._time, "n": n, "who": who}
	return n


## What is heard and seen of it, on whichever phone.
func _sound(thing: Dictionary, n: int) -> void:
	var home: Home = game.here_home()
	var uid := int(thing.uid)
	match thing.id:
		"shell_chime":
			game.crabs.tune(Stories.CHIME.map(func(note: int) -> int: return note + 12 - LOWER[n]), 0.17, 0.5)
			home.pop(uid, 0.06, false)
		"perch_post":
			game.sound.effect("chirp", 0.6 * pow(2.0, LOWER[n] / -12.0), 1.0)
			home.pop(uid, 0.05, false)
		_:
			game.sound.play("water")
			game.drip(home.things[uid].global_position + Vector3(0, 0.25, 0))
			home.pop(uid, 0.08, false)
			home.call_to_drink(Sim.tile_of(thing), Uses.DRINKING)
			if visit.party == null or visit.hosting():
				_call_crabs(thing)


## Up to two small crabs with nothing to do come and look.
func _call_crabs(thing: Dictionary) -> void:
	var group: SmallCrabs = visit.away.pals if visit.away.on() else game.crabs.at_home
	if not is_instance_valid(group) or not group._now.has("ahead") or visit.my_place() != 0:
		return
	var at: Vector3 = game.here_home().things[int(thing.uid)].position
	var idle := group.pals.filter(func(p: SmallCrabs.Pal) -> bool:
		return p.path.is_empty() and p.hop.is_empty() and p.perch.is_empty() and not p.held and not p.stay and p.pose != "nap" and p.joy <= 0.8 and p.node.position.distance_to(at) < COMES)
	idle.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return a.node.position.distance_to(at) < b.node.position.distance_to(at))
	for p: SmallCrabs.Pal in idle.slice(0, 2):
		group.go(p, group.free_near(Sim.tile_of(thing), p, 1), {"face": at, "pose": "peer", "for": 8.0})


# --- What other phones say ----------------------------------------------------------------------------------------


func told(id: String, what: String, with: Dictionary) -> bool:
	match what:
		"touch":
			if visit.hosting() and visit.party.may(id, "touch", 2.0, 1.0 / REST):
				visit.in_place(visit.place_of(id), _asked.bind(id, Friends.whole(with.get("u"), -1)))
		"rang":
			if id == visit.party.host and visit.away.on() and visit.party.may(id, "rang", 4.0, 2.0):
				_heard(Friends.whole(with.get("u"), -1), clampi(Friends.whole(with.get("n")), 0, LOWER.size() - 1))
		"cooking":
			if id == visit.party.host and visit.away.on():
				_start_steam(Friends.whole(with.get("u")))
		_:
			return false
	return true


## Host: a guest has touched something. If it is one of these it answers, also while the host is down at the beach or
## in another room. That room may not be up on this phone, and then there is only the thing itself.
func _asked(id: String, uid: int) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	if thing.is_empty() or game.home and not game.home.things.has(uid):
		return
	var here: bool = game.shore == null and visit.place_of(id) == visit.my_place()
	if thing.id in LAMPS:
		if visit._time - _switched.get(uid, -99.0) < LAMP_RESTS:
			return
		_switched[uid] = visit._time
		var on: bool = game.sim.switch(thing)
		if here:
			game.sound.effect("tap", 1.3 if on else 0.9, 0.7)
		if game.home:
			game.home.refresh()
		visit._tell_changes()  # At once, because somebody is waiting to see it.
	elif thing.id in BELLS + WATER:
		var n := _note(uid, id)
		for other: String in visit.others():
			if other != id:
				visit.party.tell("rang", {"u": uid, "n": n}, other)
		if here:
			_sound(thing, n)
			_caption(thing)
		elif thing.id in WATER:
			_call_crabs(thing)


func _heard(uid: int, n: int) -> void:
	var thing: Dictionary = game.here_sim().by_uid(uid)
	if thing.is_empty() or thing.id not in BELLS + WATER or not game.here_home().things.has(uid):
		return
	_rung[uid] = {"t": visit._time, "n": n, "who": "them"}
	_sound(thing, n)
	_caption(thing)


func _caption(thing: Dictionary) -> void:
	if thing.id in BELLS:
		game.caption("chime" if thing.id == "shell_chime" else "whistle")


# --- The shared pot -----------------------------------------------------------------------------------------------


func came(id: String) -> void:
	if visit.hosting() and _cooks:
		visit.party.tell("cooking", {"u": game.cooking._fire}, id)


func step(dt: float) -> void:
	if visit.hosting() and game.cooking.busy() != _cooks:
		_cooks = not _cooks
		visit.party.tell("cooking", {"u": game.cooking._fire if _cooks else 0})
	if _steam_for > 0.0:
		_move_steam(dt)


func _start_steam(uid: int) -> void:
	var fire: Dictionary = game.here_sim().by_uid(uid)
	if fire.get("id", "") != "fire_ring":
		_stop_steam()
		return
	_fire = uid
	_steam_for = STEAMS
	_bubble = 0.4
	if _steam.is_empty():
		for i in 6:
			var m := MeshKit.new(i)
			m.ball(Vector3.ZERO, 0.075, Color("f4efe2"), 7, 5, 0.1)
			_steam.append(game.look.put(m, game, Vector3.ZERO, false))


func _stop_steam() -> void:
	_steam_for = 0.0
	for puff in _steam:
		puff.visible = false


## The same small clouds as over the host's own pot. See play/kitchen.gd.
func _move_steam(dt: float) -> void:
	_steam_for -= dt
	var home: Home = game.here_home()
	if _steam_for <= 0.0 or home == null or not home.things.has(_fire):
		_stop_steam()
		return
	var top: Vector3 = home.things[_fire].global_position
	for i in _steam.size():
		var t := fposmod(visit._time * 0.75 + i / 6.0, 1.0)
		_steam[i].visible = true
		_steam[i].global_position = top + Vector3(0.12 * sin(i * 2.4 + t * 2.0), 0.66 + 1.1 * t, 0.12 * cos(i * 2.4 + t * 2.0))
		_steam[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI) * (0.7 + 0.5 * t))
	_bubble -= dt
	if _bubble <= 0.0:
		_bubble = 0.75
		game.sound.effect("water", 1.7, 0.28)


# --- Animals ------------------------------------------------------------------------------------------------------


## A guest touches somebody who lives here. Returns whether there was anyone.
func tap_animal(at: Vector2) -> bool:
	var home: Home = visit.away.home
	for id: String in home.animals:
		if home.animals[id].visible and game.screen_gap(home.animal_middle(id), at) < minf(game.REACH * 0.75, game.hands.gap_to_thing - 12.0):
			game.hud.say(about_animal(id), 4.5)
			game.sound.answer(Regulars.IDS.get(id, id))
			return true
	return false


## What the host reads about them, with the host's things called the host's.
func about_animal(id: String) -> String:
	var words: String = game.words.creatures_home.get(id, {}).get(visit.away.sim.creature_step(id), "")
	return words.replace(" your ", " %s's " % visit.host_name())
