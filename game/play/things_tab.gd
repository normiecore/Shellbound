class_name ThingsTab
extends RefCounted
## The tab of the Build tray for what stands about: touch things or draw over them to choose them, then drag any of them
## and all go along. With some chosen, the tray turns them or puts them away. With none, it keeps how everything stands
## and goes back to how it stood (core/layouts.gd). In a hut or a cottage it is the only tab. Undo covers all of it.

const FORGET := "forget"  ## What "Remove" is here: the next layout that is touched goes.
const LAYOUT := "layout"  ## And its place in the list.
const GOLD := Color("f6d36b")

var game: Node
var tray: BuildTray
var chosen: Array[int] = []  ## By uid, in the order they were chosen.
var _marks: MeshInstance3D  ## What lies round them on the ground.
var _marked := []  ## What that was drawn for.
var _first := -1  ## The thing under the finger when it came down, if it was chosen already.
var _before := {}  ## Where everything stood when the group was lifted, or {}.
var _home: Home
var _now := -1  ## Which layout everything stands in, or -1.


func _init(main: Node, from: BuildTray) -> void:
	game = main
	tray = from


func step() -> void:
	if not _before.is_empty() and not game.hands.busy():
		_set_down()
	if _home != game.home or not tray.on or tray.tab != BuildTray.THINGS:
		if not chosen.is_empty() or _home != game.home:
			clear()
		_home = game.home
	_show_marks()


func clear() -> void:
	chosen.clear()
	_first = -1
	if _home != game.home:
		_before = {}


## They may have gone meanwhile: a friend is about, or something was finished.
func things() -> Array:
	return chosen.map(game.sim.by_uid).filter(func(t: Dictionary) -> bool: return not t.is_empty())


# --- What the tray shows --------------------------------------------------------------------------------------------


func choices() -> Array:
	if not chosen.is_empty():
		return ["turn", "stow", "none"]
	var out := ["all"] if game.rooms.on() else []
	out.append("keep")
	for i in Layouts.all(game.sim).size():
		out.append(LAYOUT + str(i))
	return out


func remover() -> String:
	return FORGET if chosen.is_empty() and not Layouts.all(game.sim).is_empty() else ""


## In the place where the other tabs say what there is to pay with.
func line() -> String:
	var said: Dictionary = game.words.things
	if tray.what == FORGET:
		return said.which
	if chosen.is_empty():
		return said.choose
	return said.one if chosen.size() == 1 else said.some % chosen.size()


func name_of(id: String) -> String:
	if not id.begins_with(LAYOUT):
		return game.words.things.names[id]
	var kept: Array = Layouts.all(game.sim)
	var i := int(id.trim_prefix(LAYOUT))
	if i >= kept.size():
		return ""
	return when(float(kept[i].t))


## The hour if it was today, and otherwise the day.
func when(t: float) -> String:
	var zone := GameClock.zone()
	var d := Time.get_datetime_dict_from_unix_time(int(t + zone))
	if Crabs.day_of(t) == Crabs.day_of(game.clock.now()):
		return "%d:%02d %s" % [(d.hour + 11) % 12 + 1, d.minute, "am" if d.hour < 12 else "pm"]
	return "%d %s" % [d.day, CrabBook.MONTHS[d.month].left(3)]


func is_lit(id: String) -> bool:
	return id == LAYOUT + str(_now)


## Which layout this is, looked for again whenever something may have changed.
func look() -> void:
	_now = Layouts.all(game.sim).find_custom(func(l: Dictionary) -> bool: return Layouts.is_now(game.sim, l))


func draw_picture(on: CanvasItem, id: String, box: Rect2) -> void:
	if id.begins_with(LAYOUT):
		_draw_plan(on, Layouts.all(game.sim)[int(id.trim_prefix(LAYOUT))], box.grow(-2.0))
		return
	var c := box.get_center()
	match id:
		"turn", "none", "stow": _draw_sign(on, id, c)
		"all":
			for at: Vector2 in [Vector2(-9, -9), Vector2(9, -9), Vector2(-9, 9), Vector2(9, 9)]:
				on.draw_style_box(_frame(3.0), Rect2(c + at - Vector2.ONE * 7.0, Vector2.ONE * 14.0))
		"keep":
			on.draw_style_box(_frame(8.0), Rect2(c - Vector2.ONE * 18.0, Vector2.ONE * 36.0))
			for way: Vector2 in [Vector2(8, 0), Vector2(0, 8)]:
				on.draw_line(c - way, c + way, Cloth.CREAM, 3.2, true)


func _frame(round_by: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = Cloth.CREAM
	s.set_border_width_all(2)
	s.set_corner_radius_all(int(round_by))
	s.anti_aliasing = true
	return s


func _draw_sign(on: CanvasItem, id: String, c: Vector2) -> void:
	var line := PackedVector2Array()
	var way := Vector2.ZERO
	match id:
		"turn":
			for i in 25:
				line.append(c + Vector2.from_angle(lerpf(-0.15 * PI, 1.35 * PI, i / 24.0)) * 13.0)
			way = Vector2.from_angle(1.85 * PI)
		"stow":  # Down into something open at the top.
			on.draw_polyline(PackedVector2Array([c + Vector2(-15, 3), c + Vector2(-12, 16), c + Vector2(12, 16), c + Vector2(15, 3)]), Cloth.CREAM, 3.2, true)
			line = PackedVector2Array([c + Vector2(0, -16), c + Vector2(0, 2)])
			way = Vector2.DOWN
		"none":
			for a: Vector2 in [Vector2(9, 9), Vector2(9, -9)]:
				on.draw_line(c - a, c + a, Cloth.CREAM, 3.6, true)
			return
	on.draw_polyline(line, Cloth.CREAM, 3.6, true)
	var side := way.orthogonal() * 6.5
	on.draw_colored_polygon(PackedVector2Array([line[-1] + way * 8.0, line[-1] + side, line[-1] - side]), Cloth.CREAM)


## The floor from above, and what stood on it.
func _draw_plan(on: CanvasItem, layout: Dictionary, box: Rect2) -> void:
	var content: Content = game.content
	var floor_ := Rect2i()
	for level: String in game.sim.state.home.terraces:
		floor_ = Content.rect_of(level) if not floor_.has_area() else floor_.merge(Content.rect_of(level))
	var parts := Layouts.parts(layout)
	for p: Dictionary in parts:
		p.tile = House.down(p.tile)
		floor_ = floor_.merge(Rect2i(p.tile, content.size_of(p.id, p.turn)))
	var side: float = minf(box.size.x / floor_.size.x, box.size.y / floor_.size.y)
	var from := box.get_center() - Vector2(floor_.size) * side * 0.5
	on.draw_rect(Rect2(from, Vector2(floor_.size) * side), Color("e9d9b4"))
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return content.is_ground(a.id) and not content.is_ground(b.id))
	for p: Dictionary in parts:
		var at := from + Vector2(p.tile - floor_.position) * side
		if content.plants.has(p.id):
			on.draw_circle(at + Vector2.ONE * side * 0.5, side * 0.42, Color("5f8a45"), true, -1.0, true)
		elif content.layer_of(p.id) not in [Content.RIM, Content.WALL]:
			on.draw_rect(Rect2(at, Vector2(content.size_of(p.id, p.turn)) * side).grow(-side * 0.08), Color("3f8790") if content.is_ground(p.id) else Color("9a5f38"))


# --- Choosing -------------------------------------------------------------------------------------------------------


## What could be chosen under a finger, or {}. A plant in a pot stands for the pot.
func under(at: Vector2) -> Dictionary:
	var thing: Dictionary = game.hands.thing_at(at)
	if thing.is_empty() or not Groups.can_go(game.content, thing) or House.is_up(Sim.tile_of(thing)) != tray.is_high():
		return {}
	return Groups.whole(game.sim, thing)


## A finger has come down over the garden. Returns whether it is on something, so that it doesn't turn the view.
func touch(at: Vector2) -> void:
	_first = -1
	var thing := under(at)
	if thing.is_empty():
		return
	if int(thing.uid) in chosen:
		_first = int(thing.uid)
	else:
		_choose(thing)


## It goes on from `from` to `to`: with what is chosen already in the hand, or choosing what it passes over.
func slide(from: Vector2, to: Vector2) -> void:
	if _first >= 0:
		_lift(_first)
		return
	var n := maxi(1, ceili(from.distance_to(to) / BuildTray.STEP))
	for i in range(1, n + 1):
		var tile: Variant = tray._tile_at(from.lerp(to, float(i) / n), false)
		if tile == null:
			continue
		var thing: Dictionary = game.sim.item_at(tile)
		if thing.is_empty():
			thing = game.sim.plant_at(tile)
		if thing.is_empty():
			thing = game.sim.item_at(tile, true)
		if not thing.is_empty() and Groups.can_go(game.content, thing) and int(thing.uid) not in chosen:
			_choose(thing)


## It has let go without going anywhere.
func let_go() -> void:
	if _first >= 0:
		chosen.erase(_first)
		game.sound.effect("tap", 0.9, 0.5)
		_after()
	elif chosen.is_empty():
		game.hud.say(game.words.things.nothing, 4.0)
	_first = -1


func _choose(thing: Dictionary) -> void:
	chosen.append(int(thing.uid))
	game.home.pop(int(thing.uid), 0.08)
	game.sound.effect("tap", 1.1 + 0.02 * mini(chosen.size(), 20), 0.45)
	game.buzz(0.2)
	_after()


func _after() -> void:
	if tray.what == FORGET:
		tray.what = ""
	tray._slide = 0.0
	look()


## All of it comes off the ground, led by the one under the finger.
func _lift(lead: int) -> void:
	_first = -1
	var thing: Dictionary = game.sim.by_uid(lead)
	if thing.is_empty():
		return
	_before = Layouts.places(game.sim)
	var crew := [thing] + things().filter(func(t: Dictionary) -> bool: return int(t.uid) != lead)
	for one: Dictionary in crew:
		game.chores.finish_now(int(one.uid))
	game.hands.lift({"id": thing.id, "how": "move", "thing": thing, "plant": thing.has("stage"), "turn": int(thing.get("turn", 0)), "uid": lead, "crew": crew}, game.home.things[lead])


## The hand is empty again.
func _set_down() -> void:
	var step := Layouts.step_since(game.sim, _before)
	_before = {}
	game.arrange.clear()  # Undo is over the tray. The buttons beside a thing are for when that is put away.
	if not Layouts.is_nothing(step):
		tray.undo.add(game.sim, step)
		game.sim.mark_seen(tray._step())  # They know how now.
		game.hud.hush()
	look()


# --- What the tray does ---------------------------------------------------------------------------------------------


func act(id: String) -> void:
	if id.begins_with(LAYOUT):
		var i := int(id.trim_prefix(LAYOUT))
		if tray.what == FORGET:
			_forget(i)
		else:
			_go_back_to(i)
		return
	tray.what = ""
	match id:
		"none":
			chosen.clear()
			game.sound.effect("tap", 0.9, 0.5)
		"all":
			for thing: Dictionary in Layouts.movable(game.sim):
				if int(thing.uid) not in chosen:
					chosen.append(int(thing.uid))
					game.home.pop(int(thing.uid), 0.08)
			if chosen.is_empty():
				game.hud.say(game.words.things.nothing, 4.0)
			game.sound.effect("tap", 1.3, 0.5)
		"turn": _turn()
		"stow": _stow()
		"keep": _keep()
	_after()


func _turn() -> void:
	var moves := Groups.turned(game.sim, things())
	if moves.is_empty() or _is_busy_there(moves):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.things.no_turn, 4.0)
		return
	_carry_out({"moves": moves})


func _stow() -> void:
	var stays := func(t: Dictionary) -> bool: return Sites.is_site(t.id) or t.id in [Friends.PARCEL, Bond.SHELL]
	var going := things().filter(func(t: Dictionary) -> bool: return not stays.call(t))
	if going.size() < chosen.size():
		game.hud.say(game.words.things.stays, 4.0)
	if going.is_empty():
		return
	_carry_out({"stow": going})
	chosen.assign(things().map(func(t: Dictionary) -> int: return int(t.uid)))


func _keep() -> void:
	look()
	var said: Dictionary = game.words.things
	if _now >= 0:
		game.hud.say(said.kept_already, 3.0)
		return
	var before := Layouts.all(game.sim).duplicate()
	if not Layouts.keep(game.sim, game.clock.now()):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(said.full, 4.0)
		return
	tray.undo.add(game.sim, {"layouts": before, "where": Layouts.here(game.sim)})
	game.sound.effect("page", 1.3, 0.6)
	game.buzz(0.3)
	game.hud.say(said.kept, 4.0)


func _forget(i: int) -> void:
	tray.undo.add(game.sim, {"layouts": Layouts.all(game.sim).duplicate(), "where": Layouts.here(game.sim)})
	Layouts.drop(game.sim, i)
	game.sound.effect("page", 0.9, 0.6)
	tray.what = ""
	_after()


func _go_back_to(i: int) -> void:
	var said: Dictionary = game.words.things
	look()
	if _now == i:
		game.hud.say(said.already, 3.0)
		return
	var plan := Layouts.plan(game.sim, Layouts.all(game.sim)[i])
	if plan.is_empty() or _is_busy_there(plan.moves + plan.bring):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(said.no_layout, 4.0)
		return
	_carry_out(plan)
	var words := []
	if not plan.stow.is_empty():
		words.append(said.stowed_one if plan.stow.size() == 1 else said.stowed % plan.stow.size())
	if not plan.missing.is_empty():
		words.append(said.missing_one % game.content.name_of(plan.missing[0]).to_lower() if plan.missing.size() == 1 else said.missing % plan.missing.size())
	if plan.shifted > 0:
		words.append(said.shifted)
	if not words.is_empty():
		game.hud.say(" ".join(words), 6.0)
	_now = i


## Whether friends are putting something up just there.
func _is_busy_there(moves: Array) -> bool:
	return moves.any(func(m: Dictionary) -> bool:
		return game.together.is_building_on_any([m.tile] if m.thing.has("stage") else game.sim.cells(m.thing.id, m.tile, m.turn)))


func _carry_out(plan: Dictionary) -> Dictionary:
	for part: String in ["moves", "stow"]:
		for one: Dictionary in plan.get(part, []):
			game.chores.finish_now(int((one.thing if part == "moves" else one).uid))
	if plan.has("stow"):  # What hangs on a wall goes with it.
		plan.stow = plan.stow + Inner.hung_on(game.sim, plan.stow).filter(func(t: Dictionary) -> bool: return t not in plan.stow)
	var out := []
	_hopping(func() -> void:
		var step := Layouts.carry_out(game.sim, plan, game.clock.now(), game.furniture.put_away)
		if not Layouts.is_nothing(step):
			tray.undo.add(game.sim, step)
		out.append(step))
	return out[0]


## The last step is taken back. Returns whether it could be.
func go_back() -> bool:
	var done := [false]
	for uid: int in game.home.things:
		game.chores.finish_now(uid)
	_hopping(func() -> void: done[0] = tray.undo.things_back(game.sim, game.clock.now(), game.furniture.put_away))
	chosen.assign(things().map(func(t: Dictionary) -> int: return int(t.uid)))
	look()
	return done[0]


## Whatever changes its place hops there.
func _hopping(change: Callable) -> void:
	var was := {}
	for uid: int in game.home.things:
		was[uid] = game.home.things[uid].position
	var turned := {}
	for thing: Dictionary in game.sim.state.home.items:
		turned[int(thing.uid)] = int(thing.turn)
	game.arrange.clear()
	change.call()
	game.home.refresh()
	for uid: int in game.home.things:
		if not was.has(uid):
			game.home.pop(uid, 0.12)
		elif was[uid].distance_to(game.home.things[uid].position) > 0.01:
			game.arrange._hop(uid, was[uid])
		elif turned.has(uid) and turned[uid] != int(game.sim.by_uid(uid).turn):
			game.home.pop(uid, 0.12)
	game.sound.effect("pick", 0.95, 0.7)
	game.buzz(0.4)
	game.hands._make_room()  # Somebody may stand, or be on the way to, where a thing has just come to be.


# --- Marks ----------------------------------------------------------------------------------------------------------


## A band on the ground round each thing that is chosen. All of them are one mesh.
func _show_marks() -> void:
	var want := []
	if _before.is_empty():
		for thing: Dictionary in things():
			want.append([thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))])
	if want == _marked and (want.is_empty() or is_instance_valid(_marks)):
		return
	_marked = want
	if is_instance_valid(_marks):
		_marks.queue_free()
	_marks = null
	if want.is_empty():
		return
	var m := MeshKit.new(3)
	for one: Array in want:
		var plant: bool = game.content.plants.has(one[0])
		var middle: Vector3 = game.home.thing_middle(one[0], one[1], one[2], plant) + Vector3(0, 0.07, 0)
		var size := Vector2.ONE if plant else Vector2(game.content.size_of(one[0], one[2]))
		if not plant and game.content.layer_of(one[0]) in [Content.RIM, Content.WALL]:
			var side := Vector2(Rims.SIDES[one[2] % 4])
			middle += Vector3(side.x, 0, side.y) * 0.5
			size = Vector2(1.0, 0.36) if side.x == 0.0 else Vector2(0.36, 1.0)
		for way: float in [-1.0, 1.0]:
			m.box(middle + Vector3(0, 0, way * (size.y * 0.5 - 0.04)), Vector3(size.x - 0.02, 0.05, 0.08), GOLD, Vector3.ZERO, 0.0)
			m.box(middle + Vector3(way * (size.x * 0.5 - 0.04), 0, 0), Vector3(0.08, 0.05, size.y - 0.02), GOLD, Vector3.ZERO, 0.0)
	_marks = game.look.put(m, game.home, Vector3.ZERO, false)
