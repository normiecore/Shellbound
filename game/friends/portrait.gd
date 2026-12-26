class_name Portrait
extends VisitPart
## A picture of everybody. Whoever opens a postcard in company asks the others in. Those who step in turn to the camera
## and wave, and when it is taken each of their phones draws the same view for itself, so no picture is ever sent.
## What the phones tell each other:
##   picture  {on, eye}          I am framing one, seen from here in the garden. Or no longer.
##   pose     {on, eye}          I am in one, looking there. Or no longer.
##   snap     {at, q, high, off} It is taken: where the camera was, which way it looked and how much it saw.
##   leans    {by, up}           Host: how far the crab has turned towards what it wants, and how high its eyes are.

const SEE_FOR := 60.0  ## Seconds the words "See the picture" wait.
const WAVES_FOR := 20.0  ## Nobody waves for ever.
const FAR := 120.0  ## Metres from the garden a camera can be.
const TURNED := 1.5  ## Metres the camera goes before the others hear of it again.
const HEAD := Vector3(0, 1.2, 0)

var lean := 0.0  ## Guest: the host's crab turns, and the garden and everything behind it with it. See away.gd.
var _up := 0.8
var _leans := []  ## Host: what the others were last told of that.
var _framers := {}  ## Who else is framing a picture.
var _eyes := {}  ## Everybody else who faces a camera, and where it is, in the garden's own space.
var _since := {}  ## When each of them, or "me", began to wave.
var _in := ""  ## Whose picture I am in, or "".
var _spot := Vector2i.ZERO  ## Where I stand for it.
var _told_eye: Variant = null  ## Where the others think my camera is, or null when I have none out.
var _next_eye := 0.0
var _next_under := 0.0
var _time := 0.0
var _drawing := false
var _mine: Texture2D  ## The picture I am in and have not looked at yet.
var _mine_under := ""
var _mine_until := 0.0


# --- What the postcard asks ---------------------------------------------------------------------------------------


## Whether a picture taken here would have friends in it. Nobody sees somebody who is down at the beach.
func in_company() -> bool:
	return visit.party != null and (visit.hosting() or visit.away.on()) and game.shore == null and visit.others().any(_is_here)


## Whether somebody is where I am. Those in another room, or left behind in the garden, are in no picture of mine.
func _is_here(id: String) -> bool:
	return visit.company.people.has(id) and not visit.company.people[id].down


## What a card says from here, or [] for the usual words.
func lines() -> Array:
	if in_company():
		return _lines("us", {})
	return _lines("at", {"host": visit._start_name(visit.host_name())}) if _visiting() else []


## At a friend's, whether they are in or out. Not once the visit has ended and the page is about to turn.
func _visiting() -> bool:
	return visit.away.on() and (visit.party != null or not visit.away.pal.is_empty())


func _lines(kind: String, with: Dictionary) -> Array:
	return range(1, 5).map(func(i: int) -> String: return Friends.say_in("portrait", "%s_%d" % [kind, i], with))


## Who is in the picture, from left to right, and when. "" at the player's own home with nobody there.
func under(date: String) -> String:
	if in_company() and game.postcards.page:
		var names := _names_in(game.postcards.lens_of(game.postcards.page.window()))
		if not names.is_empty():
			return Friends.listed(names) + "\n" + date
	if not _visiting():
		return ""
	return Friends.say_in("portrait", "home", {"host": visit._start_name(visit.host_name())}) + "\n" + date


func _names_in(lens: Dictionary) -> Array:
	var found := []
	var bodies := {"me": game.person}
	for id: String in visit.others():
		if visit.company.people.has(id) and not visit.company.people[id].down:
			bodies[id] = visit.company.body(id)
	for id: String in bodies:
		var at := _across(lens, bodies[id].global_transform * HEAD)
		if at.x == clampf(at.x, 0.0, 1.0) and at.y == clampf(at.y, 0.0, 1.0):
			var name: String = str(visit.party.me.get("name", "")) if id == "me" else visit._card(id).name
			found.append([at.x, Friends.name_of(name)])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.map(func(f: Array) -> String: return f[1])


## Where in a picture something is, from 0 to 1 each way. Outside that it isn't in it.
static func _across(lens: Dictionary, world: Vector3) -> Vector2:
	var p: Vector3 = (lens.from as Transform3D).affine_inverse() * world
	if p.z > -0.1:
		return Vector2(-1, -1)
	var high: float = lens.high
	var wide := high * Postcard.WINDOW.size.x / Postcard.WINDOW.size.y
	return (Vector2(p.x, p.y) / -p.z - lens.off) / Vector2(wide, high) + Vector2(0.5, 0.5)


## Mine has just been taken.
func taken(lens: Dictionary) -> void:
	if not in_company():
		return
	var from: Transform3D = game.here_home().global_transform.affine_inverse() * lens.from
	var q := from.basis.orthonormalized().get_rotation_quaternion()
	visit.party.tell("snap", {"at": _short(from.origin), "q": [snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001)],
		"high": snappedf(lens.high, 0.0001), "off": [snappedf(lens.off.x, 0.0001), snappedf(lens.off.y, 0.0001)]})


## The first line under the speech button: the same things as the words by the satchel, for whenever they are wanted.
func answers() -> Array:
	var hud: Hud = game.hud
	var out := []
	if _mine:
		out.append(hud._answer(Friends.say_in("portrait", "see"), see))
	for id: String in _framers.keys().filter(_is_here):
		out.append(hud._answer(Friends.say_in("portrait", "in"), join.bind(id)))
		return out
	out.append(hud._answer(Friends.say_in("portrait", "page"), game.postcards.open))
	return out


# --- The visit ----------------------------------------------------------------------------------------------------


func began() -> void:
	lean = 0.0
	_up = 0.8
	_leans = []


func ended() -> void:
	var cards: Postcards = game.postcards
	var goes: bool = (visit.away.on() or visit._turning) and not visit.is_staying()
	if cards.framing and goes:
		cards.close()
	elif cards.framing:  # They have gone and I am where I was, so the picture goes on without them.
		write_under()
	elif _mine and _time < _mine_until and not cards.is_open() and game.mode in [game.Mode.HOME, game.Mode.VISITING]:
		see()  # Or a picture taken as somebody says goodnight would be lost.
	cards.stays = cards.is_open() and goes
	_framers.clear()
	_eyes.clear()
	_since.clear()
	_in = ""
	_told_eye = null
	_forget()


## Through a door, and out of the picture.
func moved_place() -> void:
	_leave_picture()
	_since.clear()


## Says again who is in the picture and where it is.
func write_under() -> void:
	if game.postcards.framing:
		game.postcards.page.card.under = game.postcards.under()


func went(id: String) -> void:
	_framers.erase(id)
	_eyes.erase(id)
	_since.erase(id)
	if _in == id:
		_leave_picture()


func step(dt: float) -> void:
	_time += dt
	if _mine and _time > _mine_until + SEE_FOR:  # Long enough to come across it on the page of words.
		_forget()
	_same_garden()
	_tell_of_mine(dt)
	if _in != "":
		_stay_in()
	for id: String in _eyes:
		if _is_here(id):
			var g: Company.Guest = visit.company.people[id]
			_face(id, g.person, g.walker, _eyes[id], dt)
	if _in != "" and _eyes.has(_in):
		_face("me", game.person, game.walker, _eyes[_in], dt)
	elif _told_eye != null:  # Whoever takes it is in it, too, and waves again when touched. See Postcards.wave.
		_face("me", game.person, game.walker, _told_eye, dt)


## The same picture on every phone needs the same coast behind the garden, and the crab's eyes in the same place.
func _same_garden() -> void:
	var crab: CrabModel = game.crab
	if not visit.hosting():
		crab.peek = _up
		crab.stare = 0.55
		return
	var now := [snappedf(crab.lean, 0.02), snappedf(crab.peek, 0.1)]
	if now != _leans and game.mode == game.Mode.HOME:
		_leans = now
		visit.party.tell("leans", {"by": now[0], "up": now[1]})


## The others hear when I begin to frame a picture, when I am done, and when I have gone round to the other side.
func _tell_of_mine(dt: float) -> void:
	_next_eye -= dt
	if not game.postcards.framing or not in_company():
		if _told_eye != null:
			_told_eye = null
			_since.erase("me")
			visit.party.tell("picture", {"on": false})
		return
	var eye := _eye()
	if _told_eye == null or _next_eye <= 0.0 and eye.distance_to(_told_eye) > TURNED:
		_next_eye = 1.0
		_told_eye = eye
		_leave_picture()
		visit.party.tell("picture", {"on": true, "eye": _short(eye)})
		visit._stood = ""  # They think I face where I faced before.
	_next_under -= dt
	if _next_under <= 0.0:
		_next_under = 0.4
		var says: String = game.postcards.under()
		if game.postcards.page.card.under != says:
			game.postcards.page.card.under = says


func _eye() -> Vector3:
	return game.here_home().global_transform.affine_inverse() * game.view.global_position


static func _short(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]


## Somebody in a picture faces the camera and waves, sitting or standing. Every phone does this for everybody it shows.
func _face(id: String, person: PersonModel, walker: Walker, eye: Vector3, dt: float) -> void:
	if not _turn(person, walker, eye, dt):
		return
	var since: float = _since.get_or_add(id, _time)
	if person.gesture == "" and _time - since < WAVES_FOR:
		person.play("wave")


## True once they stand, or sit, where they can wave.
func _turn(person: PersonModel, walker: Walker, eye: Vector3, dt: float) -> bool:
	if walker.is_walking() or not walker._hop.is_empty():
		return false
	if person.action in Company.SITS:
		return true
	if person.action not in ["", "wave"]:
		return false
	var d := eye - person.position
	person.rotation.y = lerp_angle(person.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 7.0))
	return true


# --- What the others say ------------------------------------------------------------------------------------------


func told(id: String, what: String, with: Dictionary) -> bool:
	match what:
		"hi":  # Somebody new, or back after a moment out of reach, hears whether I frame a picture or am in one. The rest is said by together.gd.
			if visit.hosting() and not _leans.is_empty():
				visit.party.tell("leans", {"by": _leans[0], "up": _leans[1]}, id)
			visit.party.tell("picture", {"on": true, "eye": _short(_told_eye)} if _told_eye != null else {"on": false}, id)
			visit.party.tell("pose", {"on": true, "eye": _short(_eyes[_in])} if _in != "" else {"on": false}, id)
			return false
		"picture":
			_picture(id, with)
		"pose":
			if not Friends.yes(with.get("on")):
				if not _framers.has(id):
					_stop_facing(id)
			elif visit.party.may(id, "pose", 6.0, 1.0) and _point(with.get("eye")) != null:
				_eyes[id] = _point(with.eye)
		"snap":
			if id == _in and _is_here(id) and visit.party.may(id, "snap", 2.0, 0.1):
				_draw_mine(id, _lens(with))
		"leans":
			if id == visit.party.host:
				lean = clampf(Friends.number(with.get("by")), -0.5, 0.5)
				_up = clampf(Friends.number(with.get("up")), 0.0, 1.0)
		_:
			return false
	return true


func _picture(id: String, with: Dictionary) -> void:
	var eye: Variant = _point(with.get("eye"))
	if not Friends.yes(with.get("on")) or eye == null:
		_framers.erase(id)
		_stop_facing(id)
		if _in == id:
			_leave_picture()
		return
	var fresh := not _framers.has(id)
	if not visit.party.may(id, "picture", 6.0, 1.0):
		return
	_framers[id] = true
	_eyes[id] = eye
	if _in == id:
		visit.party.tell("pose", {"on": true, "eye": _short(eye)})
	if not fresh or not _is_here(id) or not visit.party.may(id, "asks us in", 3.0, 0.1):
		return
	var name := visit.called(id)
	if visit.hosting() and not game.sim.seen("friends_picture"):
		game.sim.mark_seen("friends_picture")
		game.hud.say(Friends.say_in("portrait", "may_keep"), 5.0)
	else:
		game.hud.say(visit._start_name(Friends.say_in("portrait", "taking", {"name": name})), 4.0)
	if _can_join():
		visit.answers.offer(id, Friends.say_in("portrait", "in"), join.bind(id), 20.0, true, func() -> bool: return _framers.has(id) and _is_here(id) and _can_join())


func _stop_facing(id: String) -> void:
	_eyes.erase(id)
	_since.erase(id)


## A place in the garden's own space, or null.
static func _point(value: Variant) -> Variant:
	if not value is Array or value.size() != 3 or not value.all(Friends.is_number):
		return null
	return Vector3(clampf(value[0], -FAR, FAR), clampf(value[1], -FAR, FAR), clampf(value[2], -FAR, FAR))


## The camera another phone took it with, in this phone's world, or {} if it makes no sense.
func _lens(with: Dictionary) -> Dictionary:
	var at: Variant = _point(with.get("at"))
	var q: Variant = with.get("q")
	var off: Variant = with.get("off")
	if at == null or not q is Array or q.size() != 4 or not q.all(Friends.is_number) or not off is Array or off.size() != 2 or not off.all(Friends.is_number):
		return {}
	var turn := Quaternion(clampf(q[0], -1, 1), clampf(q[1], -1, 1), clampf(q[2], -1, 1), clampf(q[3], -1, 1))
	if turn.length() < 0.5:
		return {}
	var home: Home = game.here_home()
	return {"from": (home.global_transform * Transform3D(Basis(turn.normalized()), at)).orthonormalized(), "high": clampf(Friends.number(with.get("high"), 0.6), 0.05, 3.0),
		"off": Vector2(clampf(off[0], -2, 2), clampf(off[1], -2, 2))}


# --- Being in one -------------------------------------------------------------------------------------------------


func _can_join() -> bool:
	return in_company() and game.mode in [game.Mode.HOME, game.Mode.VISITING] and not visit._turning and not game.postcards.is_open()


## Over to whoever is taking it. Somebody sitting or lying down stays comfortable.
func join(id: String) -> void:
	game.hud.close()
	if not _can_join():
		return
	if not _framers.has(id) or not _is_here(id):
		game.hud.say(visit._start_name(Friends.say_in("portrait", "gone", {"name": visit.called(id)})), 3.0)
		return
	_in = id
	_since.erase("me")
	_spot = game.walker.tile
	if game.person.action not in Company.SITS:
		_spot = _place_by(id)
		if _spot != game.walker.tile:
			game.walker.go([_spot] as Array[Vector2i], false)
		else:
			game.walker.stop()  # Whatever they were doing is put down.
	visit.party.tell("pose", {"on": true, "eye": _short(_eyes[id])})


func _leave_picture() -> void:
	if _in == "":
		return
	_in = ""
	_since.erase("me")
	if visit.party:
		visit.party.tell("pose", {"on": false})


## Anybody can walk away, and then they aren't in it. A step to one side doesn't count.
func _stay_in() -> void:
	var at := visit.company.tile_of("me")
	if maxi(absi(at.x - _spot.x), absi(at.y - _spot.y)) > 2 or not _is_here(_in) or not _can_join():
		_leave_picture()


## A free tile beside whoever takes it, where nobody hides anybody from the camera and nothing tall is in the way.
func _place_by(id: String) -> Vector2i:
	var home: Home = game.here_home()
	var eye: Vector3 = _eyes[id]
	var by := visit.company.tile_of(id)
	var taken := visit.company.tiles()
	var best := game.walker.tile as Vector2i
	var least := INF
	for x in range(-3, 4):
		for y in range(-3, 4):
			var tile := by + Vector2i(x, y)
			if tile == by or taken.has(tile) or not game.open_at_home(tile):
				continue
			var here := home.tile_middle(tile)
			var cost := here.distance_to(home.tile_middle(by)) + 0.05 * here.distance_to(game.person.position)
			for other: Vector2i in taken:
				cost += 6.0 * clampf(1.0 - _beside(here, home.tile_middle(other), eye) / 0.9, 0.0, 1.0)
			cost += 3.0 * _hidden(here, eye, tile)
			if cost < least:
				least = cost
				best = tile
	return best


## How far one person stands to the side of another, as the camera sees them.
static func _beside(a: Vector3, b: Vector3, eye: Vector3) -> float:
	var way := Vector2(eye.x - b.x, eye.z - b.z).normalized()
	return absf(Vector2(a.x - b.x, a.z - b.z).cross(way))


## How many things stand on the few tiles between somebody and the camera.
func _hidden(from: Vector3, eye: Vector3, tile: Vector2i) -> int:
	var home: Home = game.here_home()
	var sim: Sim = game.here_sim()
	var way := Vector2(eye.x - from.x, eye.z - from.z).normalized()
	var many := 0
	for x in range(-2, 3):
		for y in range(-2, 3):
			var near := tile + Vector2i(x, y)
			var thing := sim.item_at(near)
			if near == tile or sim.terrace_of(near) == "" or sim.plant_at(near).is_empty() and (thing.is_empty() or game.content.is_ground(thing.id)):
				continue
			var d := home.tile_middle(near) - from
			if Vector2(d.x, d.z).dot(way) > 0.3 and absf(Vector2(d.x, d.z).cross(way)) < 0.6:
				many += 1
	return many


# --- My own card --------------------------------------------------------------------------------------------------


func _draw_mine(id: String, lens: Dictionary) -> void:
	if lens.is_empty() or _drawing or not _can_join():
		return
	_drawing = true
	var names := _names_in(lens)
	var visiting := visit.party
	var image: Image = await game.postcards.photograph(lens)
	_drawing = false
	if visit.party != visiting or visit.party == null:
		return
	_mine = ImageTexture.create_from_image(image) if image else PlaceholderTexture2D.new() as Texture2D
	_mine_under = (Friends.listed(names) + "\n" if not names.is_empty() else "") + Postcards._date(game.clock.now())
	_mine_until = _time + SEE_FOR
	game.sound.effect("knock", 1.5, 0.35)
	game.hud.say(Friends.say_in("portrait", "ready"), 4.0)
	visit.answers.offer(id, Friends.say_in("portrait", "see"), see, SEE_FOR, true)


## Opens it with my own border and words, to send or to put away.
func see() -> void:
	game.hud.close()
	if _mine == null or game.postcards.is_open() or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.VISITING]:
		return
	game.postcards.show_taken(_mine, _lines("us", {}), _mine_under)
	_leave_picture()
	_forget()


func _forget() -> void:
	_mine = null
	_mine_under = ""
