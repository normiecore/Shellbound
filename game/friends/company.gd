class_name Company
extends Node
## The other people at a home, as they are seen: where they walk, what they do and what they say. It is told by
## together.gd, which hears it from their phones, and works the same for a host and for a guest.

const DOES := ["water", "pick", "sit", "floor", "lie", "dig", "hammer", "pat", "tie", "stir", "splash", "hug", "wave", "point", "mend", "swing", "recline"]
const SITS := ["sit", "floor", "lie", "mend", "swing", "recline"]
const SPEAKS := 5.0  ## Seconds words stay over a head.
const HAND := 1.9  ## Metres within which hands can meet.


## Somebody else.
class Guest:
	var id := ""
	var person: PersonModel
	var walker: Walker
	var name: Label
	var words: Label
	var until := 0.0
	var stance := {}  ## {a, at, r, eat}
	var seated := false
	var eats := ""
	var goal := Vector2i.ZERO  ## Where they say they are.
	var wants: Variant = null  ## A tile they have gone to where something still seems to stand. Word of it is on its way.
	var place := 0  ## The garden, or the number of the room they are in.
	var beach := false  ## Off at the beach.
	var mine := 0  ## The place the player is in.
	var down: bool:  ## Somewhere else than the player, who can't see them.
		get: return beach or place != mine


var game: Node
var people := {}  ## ID to Guest.
var hands := {}  ## Who is led to who leads. "me" is the player.
var _home: Home
var _layer := Control.new()
var _mine := Label.new()
var _mine_until := 0.0
var _time := 0.0
var _placed: Array[Rect2] = []  ## Where words already are, this frame.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.add_over(_layer)
	game.hud._root.move_child(_layer, 0)
	_mine = _label(21)


func _label(size: int) -> Label:
	var l := Label.new()
	game.hud._words(l, size)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(Hud.NIGHT, 0.75))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.visible = false
	_layer.add_child(l)
	return l


# --- Coming and going ---------------------------------------------------------------------------------------------


## The home everybody is at, which is its garden or the room the player is in. Whoever was at another one is gone.
func settle(home: Home) -> void:
	clear()
	_home = home


func clear() -> void:
	for id: String in people.keys():
		remove(id)
	hands.clear()
	game.person.holding = null
	_mine_until = 0.0


## The player has gone through a door. Everybody comes along to the other side, but only those who are there are seen. Called
## while the place they come from still stands, or they would go with it.
func move_to(home: Home) -> void:
	_home = home
	for g: Guest in people.values():
		g.mine = game.together.my_place()
		if g.person.get_parent() != home:
			g.person.reparent(home, false)
		_appear(g)
	for id: String in people:
		if people[id].down:
			let_go(id)


## Somebody has gone from one place to another.
func goes_to(id: String, place: int, beach: bool, tile: Vector2i) -> void:
	if not people.has(id):
		return
	var g: Guest = people[id]
	g.place = place
	g.beach = beach
	g.goal = tile
	g.stance = {}
	_appear(g)


## Stands somebody where they have said they are, or out of sight if that is not here.
func _appear(g: Guest) -> void:
	g.seated = false
	g.wants = null
	g.person.visible = not g.down
	g.walker.enter(g.goal if g.down or game.open_at_home(g.goal) else free_near(g.goal if game.here_sim().terrace_of(g.goal) != "" else Vector2i(5, 4) if g.mine == 0 else game.walker.tile, g.id), _home.tile_middle, game.open_at_home)


func add(id: String, card: Dictionary, tile := Vector2i(99, 99)) -> void:
	if people.has(id) or not is_instance_valid(_home):
		return
	var g := Guest.new()
	g.id = id
	g.person = PersonModel.new()
	g.person.build(game.look)
	g.person.scale = Vector3.ONE * 0.95
	_home.add_child(g.person)
	g.walker = Walker.new(g.person)
	g.goal = tile
	g.mine = game.together.my_place()
	_appear(g)
	g.name = _label(16)
	g.words = _label(21)
	people[id] = g
	dress(id, card)


func dress(id: String, card: Dictionary) -> void:
	if people.has(id):
		people[id].person.looks = HeadModels.tidy(card.get("looks"))
		people[id].person.dress(card.worn, card.rosy)


func remove(id: String) -> void:
	if not people.has(id):
		return
	let_go(id)
	var g: Guest = people[id]
	people.erase(id)
	if is_instance_valid(g.person):
		g.person.queue_free()
	g.name.queue_free()
	g.words.queue_free()


# --- What they do -------------------------------------------------------------------------------------------------


## Where somebody is, or is going.
func tile_of(id: String) -> Vector2i:
	if id != "me" and people[id].wants != null:
		return people[id].wants
	var w: Walker = game.walker if id == "me" else people[id].walker
	return w._path[-1] if w.is_walking() else w.tile


## Everybody's tile but one person's.
func tiles(but := "me") -> Dictionary:
	var out := {}
	for id: String in people:
		if id != but and not people[id].down:
			out[tile_of(id)] = id
	if but != "me":
		out[tile_of("me")] = "me"
	return out


func free_near(tile: Vector2i, but := "me") -> Vector2i:
	var taken := tiles(but)
	for r in 7:
		var ring := []
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := tile + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and game.open_at_home(t) and not taken.has(t):
					ring.append(t)
		if not ring.is_empty():
			return ring.pick_random()
	return free_near(House.down(tile), but) if House.is_up(tile) else tile  # The floor has gone.


func walk(id: String, tile: Vector2i) -> void:
	if not people.has(id):
		return
	var g: Guest = people[id]
	g.goal = tile
	g.stance = {}
	if g.place != g.mine:  # Seen once one of us goes to the other.
		g.wants = null
		g.walker.tile = tile
		return
	g.wants = null if game.can_stand_at_home(tile) else tile
	if g.wants != null:
		return
	g.seated = false
	g.walker.go([tile] as Array[Vector2i], false)


## What stood in their way has gone from this phone, too.
func _catch_up(g: Guest) -> void:
	if g.wants == null or not game.can_stand_at_home(g.wants):
		return
	if g.seated:
		g.walker.tile = g.wants
		g.wants = null
		return
	var does := g.stance
	walk(g.id, g.wants)
	g.stance = does


## `with` came from another phone: {a: what they are doing, at, r, eat}.
func stand(id: String, with: Dictionary) -> void:
	if not people.has(id):
		return
	var does: String = with.a if with.get("a") is String and with.a in DOES else ""
	var at: Variant = with.get("at")
	var where := Vector3.ZERO
	if at is Array and at.size() == 3 and at.all(func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n)):
		where = Vector3(clampf(at[0], -12, 40), clampf(at[1], 0, 20), clampf(at[2], -20, 14))
	elif does in SITS:
		does = ""
	var turn: Variant = with.get("r")
	people[id].stance = {"a": does, "at": where, "r": fposmod(turn, TAU) if (turn is float or turn is int) and is_finite(turn) else 0.0,
		"eat": with.eat if with.get("eat") is String and Kitchen.dishes().has(with.eat) else ""}


func gesture(id: String, what: String) -> void:
	if people.has(id) and Friends.is_gesture(what):
		people[id].person.play(what)


func speak(id: String, words: String) -> void:
	if words == "":
		return
	if id == "me":
		_mine.text = words
		_mine_until = _time + SPEAKS
	elif people.has(id):
		people[id].words.text = words
		people[id].until = _time + SPEAKS


func is_speaking(id: String) -> bool:
	return _time < (_mine_until if id == "me" else people[id].until)


# --- Hands --------------------------------------------------------------------------------------------------------


## Whoever this person holds hands with, or "".
func partner(id: String) -> String:
	if hands.has(id):
		return hands[id]
	for led: String in hands:
		if hands[led] == id:
			return led
	return ""


func let_go(id: String) -> void:
	hands.erase(id)
	for led: String in hands.keys():
		if hands[led] == id:
			hands.erase(led)


func body(id: String) -> PersonModel:
	return game.person if id == "me" else people[id].person


func _join_hands() -> void:
	var want := {}
	for led: String in hands:
		var a := body(led)
		var b := body(hands[led])
		if a.global_position.distance_to(b.global_position) < HAND:
			want[a] = _shoulder(b, a)
			want[b] = _shoulder(a, b)
	for each: PersonModel in [game.person] + people.values().map(func(g: Guest) -> PersonModel: return g.person):
		each.holding = want.get(each)


func _shoulder(of: PersonModel, towards: PersonModel) -> Vector3:
	var side := signf((of.global_transform.affine_inverse() * towards.global_position).x)
	return of.global_transform * Vector3(0.2 * (side if side != 0.0 else 1.0), 0.9, 0)


# --- Touch --------------------------------------------------------------------------------------------------------


## Who is under a point on the screen, or "".
func at(point: Vector2, within := 30.0) -> String:
	var best := ""
	for id: String in people:
		if people[id].down:
			continue
		for high: float in [0.45, 0.9, 1.35]:
			var gap: float = game.screen_gap(people[id].person.global_transform * Vector3(0, high, 0), point)
			if gap < within:
				within = gap
				best = id
	return best


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	for g: Guest in people.values():
		if not is_instance_valid(g.person):
			continue
		if g.place != g.mine:
			g.person.visible = false
			continue
		_catch_up(g)
		_hold(g)
		g.walker.step(dt)
		g.person.visible = not g.down and (not House.is_up(g.walker.tile) or _home.houses.shows(g.walker.tile))
	_join_hands()
	_place_words()


func _hold(g: Guest) -> void:
	if g.walker.is_walking() or not g.walker._hop.is_empty():
		return
	var does: String = g.stance.get("a", "")
	if does not in SITS and g.walker.tile != g.goal and game.can_stand_at_home(g.goal):
		g.seated = false
		g.walker.go([g.goal] as Array[Vector2i], false)
		return
	if does in SITS:
		g.walker.tile = g.goal  # Where they get off again, also if this phone never saw them walk there.
		if not g.seated:
			g.seated = true
			g.person.low_roof = game.shore == null and game.here_home().roof_over(g.stance.at, game.here_sim())
			g.walker.take_seat(Transform3D(Basis(Vector3.UP, g.stance.r), g.stance.at), does)
	elif g.seated:
		g.seated = false
		g.walker.get_up()
	else:
		g.person.action = does
		if does != "":
			g.person.rotation.y = lerp_angle(g.person.rotation.y, g.stance.r, 0.2) if g.person.gesture == "" else g.person.rotation.y
		if does in ["hammer", "pat"] and g.person.strike <= 0.0:
			g.person.strike = 1.0
	var eats: String = g.stance.get("eat", "")
	if eats != g.eats:
		g.eats = eats
		g.person.hold_bowl(game.look, FoodModels.bowl(eats) if eats != "" else null)
		g.person.eating = float(eats != "")


func _place_words() -> void:
	var hidden: bool = game.hud.is_open() or game.hud.cloth.out > 0.5 or game.hud.framing or game.postcards.is_open()
	_placed.clear()
	_put(_mine, game.person, 1.75, not hidden and _time < _mine_until, 0.0)
	var nearest := people.values()
	nearest.sort_custom(func(a: Guest, b: Guest) -> bool: return _far(a) < _far(b))
	for g: Guest in nearest:
		var here := not hidden and not g.down
		g.name.text = game.together._start_name(game.together.called(g.id))
		if game.together.party and game.together.party.is_away(g.id):
			g.name.text += Friends.say("away_row")
		_put(g.name, g.person, 1.72, here, 0.0)
		_put(g.words, g.person, 1.72, here and _time < g.until, float(Paper.pt(17)))


func _far(g: Guest) -> float:
	return game.view.global_position.distance_squared_to(g.person.global_position)


## Over somebody's head, always all on the screen, and above any words already there.
func _put(l: Label, over: PersonModel, high: float, on: bool, up: float) -> void:
	var where: Vector3 = over.global_transform * Vector3(0, high, 0)
	l.visible = on and not game.view.is_position_behind(where)
	if not l.visible:
		return
	l.reset_size()
	var screen: Vector2 = game.hud._root.get_viewport_rect().size
	var p: Vector2 = game.view.unproject_position(where) - Vector2(l.size.x * 0.5, l.size.y + up)
	p = p.clamp(Vector2(8, game.hud._safe.x + 8), (screen - l.size - Vector2(8, 120)).max(Vector2(8, 8)))
	for i in _placed.size():
		for other: Rect2 in _placed:
			if other.intersects(Rect2(p, l.size)):
				p.y = other.position.y - l.size.y
	l.position = p
	_placed.append(Rect2(p + Vector2(0, 4), l.size - Vector2(0, 8)))  # Letters don't fill the whole line.
