class_name Sim
extends RefCounted
## The rules of the game. Knows nothing about how anything looks, and is always told what time it is.
## Times are UTC seconds. `state` is exactly what gets saved.

## Something worth showing or playing a sound for. `kind` is one of: grown, stage, creature, arrived, standing,
## left, terrace, wonder, choice, secret, pattern.
signal happened(kind: String, id: String)

const HOUR := 3600.0
const DAY := 86400.0
const RIDE_WAITS := 5 * DAY  ## Away for longer than this, and the crab waits where somebody it carried has to get off.
const VISIT_GAP := 2.0 * HOUR  ## Away for longer than this and coming back counts as a new visit.
## What is already in a new home: [thing, tile across, tile towards the face].
const LEFT_BEHIND := [["tarp_shelter", 0, 0], ["washing_line", 3, 0], ["rug", 3, 2], ["lantern", 5, 2]]
const NO_GAME_BEFORE := 1767225600.0  ## The start of 2026. A clock that says less is a flat phone's that has yet to find the time.
const SNAPSHOTS := 40
const STAND_UP := 60.0  ## The crab stands this long before it goes, so there is time to step off.

var content: Content
var crabs: Crabs  ## The small ones. Their rules are in core/crabs.gd.
var state := {}
var rng := RandomNumberGenerator.new()
var ashore := false
var walked_in := ""  ## The place further in from the landing, while the player is there.
var outdoors := {}  ## The garden, while the player is in a room and that stands in state.home. See core/rooms.gd.
var shells_glow := false  ## Halves of a shell are lit while a friend is home. See core/visits.gd.
var on_ice := false  ## Whether the player stands on the iceberg.
var came_across := {}  ## Who has come onto the ice on this visit, by id. They stay for the rest of it.
var by_night := false  ## Whether it is dark where the player is, by their own clock. Some places are cold then.
var by_dusk := false  ## Whether the sun is going down there. For whoever comes out in the evening, and not for cold or tides.
var dirty := false
var away_for := 0.0  ## Seconds between the last visit and this one. Not saved.
var _standing_told := false


func _init(c: Content, seed_value := 0) -> void:
	content = c
	crabs = Crabs.new(self)
	if seed_value:
		rng.seed = seed_value
	else:
		rng.seed = randi() << 32 | randi()  # As random as the game, and the same again in a test that sets its seed.


# --- Starting and coming back ---------------------------------------------------------------------------------


func start_new(now: float) -> void:
	var areas := ["beach", "forest", "headland"]
	state = {
		"save_version": 1, "content_version": 1, "save_id": "%08x%08x" % [rng.randi(), rng.randi()],
		"created_utc": now, "last_seen_utc": now, "steps_seen": [], "player": {"look": "look_01"},
		"visit": {"started_utc": now, "number": 1, "creature_stepped": false},
		"crab": {
			"name": "", "seed": rng.randi() % 100000, "favourite_area": areas[rng.randi() % 3],
			"place": "long_sand", "state": "resting", "arrived_utc": now, "leaves_utc": now + _own_stay(),
			"rest_until_utc": now, "asked_to_stay_until_utc": null, "walk_started_utc": null,
			"next_place": null, "whims": {}, "last_visit_utc": {"long_sand": now}, "walks": 0, "nudges": {},
			"nudged_this_stop": false, "stay_asked_this_stop": false, "scratches": 0, "gifts": 0,
		},
		"home": {"terraces": ["terrace_1"], "items": [], "plants": [], "next_uid": 1},
		"bag": {
			"materials": {"driftwood": 0, "stone": 0, "fibre": 0}, "seeds": {}, "gifts": {}, "keepsakes": [],
			"stored_items": [], "material_sources": {}, "seed_sources": {},
		},
		"creatures": {}, "places": {}, "people": {}, "choices": {}, "secrets": [], "wonders": {}, "events": [],
		"home_snapshots": [],
	}
	# The one plant that is already here. It flowers within two minutes of its first drink.
	_add_plant("pigface", Vector2i(2, 3), "long_sand", now)
	state.home.plants[0].stage_ready_utc = null
	_leave_belongings(now)
	Then.keep(self, now)
	_furnish(now)
	_choose_heading(now)
	dirty = true


## Whoever lived here before left a few things behind, so it is a home from the first minute.
func _leave_belongings(now: float) -> void:
	for l: Array in LEFT_BEHIND:
		state.home.items.append({"id": l[0], "from_place": "long_sand", "skin": null, "uid": _uid(), "tile": [l[1], l[2]], "turn": 0,
			"placed_utc": now, "placed_at": "long_sand", "memory": "here_before"})
	var tree := _add_plant("lilly_pilly", Vector2i(0, 3), "river_mouth", now)
	tree.stage = 1
	tree.cared_this_stage = true
	tree.memory = "here_before"


## What each part of home life keeps in the save. A home from before there was any gets it here.
func _furnish(now: float) -> void:
	Wardrobe.ensure(self, now)
	Kitchen.ensure(self)
	Berg.ensure(self)
	Tales.ensure(self)
	Tides.ensure(self)
	Friends.ensure(self)
	Calm.ensure(self)
	Favours.ensure(self)
	Folk.ensure(self)
	Patterns.ensure(self)
	Wildlife.ensure(self)
	Colours.ensure(self)
	Rooms.ensure(self)
	Cups.ensure(self)
	Hopes.ensure(self)
	Bond.ensure(self)
	Links.ensure(self)
	Crosses.ensure(self)
	Revive.ensure(self, Dunes.PLACE)
	Fields.ensure(self)
	Swamp.ensure(self)
	Unfold.ensure(self)
	Wild.ensure(self)
	MakeSpace.ensure(self)
	Kin.ensure(self)
	Named.ensure(self)
	Hoard.ensure(self)
	Layouts.ensure(self)
	Handy.ensure(self)


## A home started before anything was left behind gets whatever it lacks, in the satchel. Returns how many things.
func hand_over_belongings() -> int:
	mark_seen("packed")
	var given := 0
	for l: Array in LEFT_BEHIND:
		var id: String = l[0]
		if stored_count(id) == 0 and not Rooms.items(self).any(func(i: Dictionary) -> bool: return i.id == id):
			state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "memory": "here_before"})
			given += 1
	dirty = true
	return given


## The first visit moves faster, so that everything can be tried once in one sitting. After that, real time.
func is_first_visit() -> bool:
	return int(state.visit.number) == 1


## Nobody has woken up here yet, and nothing goes on without them: the first morning is still to come.
func sleep_on(saved: Dictionary, now: float) -> void:
	state = saved
	_furnish(now)
	_shift_pending(now - state.last_seen_utc)
	state.merge({"created_utc": now, "last_seen_utc": now}, true)
	state.visit.started_utc = now
	resume(state, now)


func resume(saved: Dictionary, now: float) -> void:
	state = saved
	ashore = false
	walked_in = ""
	_furnish(now)
	var last: float = state.last_seen_utc
	away_for = maxf(0.0, now - last)
	var number := int(state.visit.number)
	if now < last:
		_shift_pending(now - last)
	elif now - last >= VISIT_GAP:
		state.visit = {"started_utc": now, "number": int(state.get("visit", {}).get("number", 0)) + 1,
			"creature_stepped": false}
	_bring_back(now)  # A home from before this was done may still hold such dates.
	_advance_crab(now, true)
	if int(state.visit.number) != number:
		came_across.clear()
	Berg.step(self, now, int(state.visit.number) != number)
	_advance_plants(now)
	_check_creatures(now)
	_check_terraces(now)
	if int(state.visit.number) != number:
		_snapshot(now)  # Once everything has grown and whoever was to leave has left, or it would show the home of a month ago.
		Tales.new_visit(self, now)
		Cups.new_visit(self, now)
		Bond.new_visit(self, now)
		Tides.new_visit(self, now)
		Folk.new_visit(self, now)
		Favours.new_visit(self)
	crabs.tick(now)
	Revive.look_after(self, now)
	Fields.look_after(self, now)
	Workshop.step(self, now)
	Kin.step(self, now)
	Patterns.step(self, now, true)
	state.last_seen_utc = now
	dirty = true


## Call about once a second while the game is open.
func tick(now: float) -> void:
	var room := Rooms.step_out(self)
	if now < state.last_seen_utc:
		_shift_pending(now - state.last_seen_utc)
	_advance_crab(now, false)
	_advance_plants(now)
	_check_creatures(now)
	_check_terraces(now)
	_check_wonders(now)
	Tales.step(self, now)
	Berg.step(self, now, false)
	crabs.tick(now)
	Kin.step(self, now)
	Patterns.step(self, now)
	Cups.step(self, now)
	Hopes.step(self)
	Bond.step(self, now)
	Links.step(self, now)
	Crosses.step(self, now)
	Revive.look_after(self, now)
	Fields.look_after(self, now)
	Workshop.step(self, now)
	Rooms.step_in(self, room)
	state.last_seen_utc = now


## The phone's clock went backwards. Keep every wait as long as it was, and undo nothing.
func _shift_pending(by: float) -> void:
	var stay := Calm.stay(self)
	for plant: Dictionary in Rooms.plants(self):
		for key: String in ["stage_ready_utc", "gift_ready_utc"]:
			if plant[key] != null:
				plant[key] += by
	for key: String in ["arrived_utc", "leaves_utc", "rest_until_utc", "asked_to_stay_until_utc", "walk_started_utc"]:
		if state.crab.get(key) != null:
			state.crab[key] += by
	state.visit.started_utc += by
	for place: Dictionary in state.places.values():
		place.refills_utc += by
	Patches.shift(self, by)
	Patterns.shift(self, by)
	for creature: Dictionary in state.creatures.values():
		creature.since_utc += by
	Wardrobe.shift(self, by)
	Kitchen.shift(self, by)
	Holds.shift(self, by)
	Berg.shift(self, by)
	Cups.shift(self, by)
	Bond.shift(self, by)
	Links.shift(self, by)
	Crosses.shift(self, by)
	Revive.shift(self, by)
	Fields.shift(self, by)
	Swamp.shift(self, by)
	Unfold.shift(self, by)
	Workshop.shift(self, by)
	Refine.shift(self, by)
	Tales.shift(self, by)
	Tides.shift(self, by)
	Visits.shift(self, by)
	Wildlife.shift(self, by)
	Kin.shift(self, by)
	Calm.moved(self, stay)
	crabs.shift(by)
	_bring_back(state.last_seen_utc + by, by)


## What happened while the clock was ahead comes back with it, or whatever comes some days after would wait for that date.
## What happened before that keeps its own date, and so does everything while a flat phone has the time quite wrong.
func _bring_back(now: float, by := 0.0) -> void:
	if now < NO_GAME_BEFORE:
		return
	if state.created_utc > now:
		state.created_utc = minf(state.created_utc + by, now)
	for dates: Dictionary in [state.crab.last_visit_utc, Tides.of(self).seen_utc, Tides.of(self).last_utc, state.cups_utc, state.cups_due_utc] + Favours.dates(self) + Named.dates(self):
		for id: String in dates:
			if dates[id] > now:
				dates[id] = minf(dates[id] + by, now)
	for shot: Dictionary in state.home_snapshots:
		if shot.t > now:
			shot.t = minf(shot.t + by, now)
	for event: Dictionary in state.events:
		if event.t > now:
			event.t = minf(event.t + by, now)


func seen(step: String) -> bool:
	return step in state.steps_seen


func mark_seen(step: String) -> void:
	if not seen(step):
		state.steps_seen.append(step)
		dirty = true


func _event(kind: String, id: String, now: float) -> void:
	state.events.append({"t": now, "type": kind, "id": id})
	dirty = true


## A plan of the home about once a week, for looking back. Over the years they thin out, evenly, or they would soon be most
## of the save. The first and the last always stay.
func _snapshot(now: float) -> void:
	var plans: Array = state.home_snapshots
	if not plans.is_empty() and now - plans[-1].t < 7 * DAY:
		return
	Then.keep(self, now)
	while plans.size() > SNAPSHOTS:
		var least := 1
		for i in range(2, plans.size() - 1):
			if plans[i + 1].t - plans[i - 1].t < plans[least + 1].t - plans[least - 1].t:
				least = i
		plans.remove_at(least)


# --- The crab -------------------------------------------------------------------------------------------------


func _own_stay() -> float:
	var hours: Array = content.rules.crab_own_stay_hours
	return rng.randf_range(hours[0], hours[1]) * HOUR


func _score(place: String, now: float) -> float:
	var crab: Dictionary = state.crab
	var points: Dictionary = content.rules.crab_choice_points
	var score: float = crab.whims.get(place, 0.0) + Folk.wish_for(self, place)
	if crab.last_visit_utc.has(place):
		score += clampf((now - crab.last_visit_utc[place]) / DAY, 0.0, points.days_cap) * points.per_day_since_last_there
	else:
		score += points.days_cap + points.never_visited
	if content.places[place].area == crab.favourite_area:
		score += points.favourite_area
	return score


## Works out where the crab would like to go next. Its body turns that way, so the player can see it.
func _choose_heading(now: float) -> void:
	var crab: Dictionary = state.crab
	var best := ""
	for place: String in content.neighbours(crab.place):
		if not crab.whims.has(place):
			crab.whims[place] = rng.randf() * content.rules.crab_choice_points.whim_max
		if best == "" or _score(place, now) > _score(best, now):
			best = place
	crab.next_place = best
	dirty = true


func is_walking() -> bool:
	return state.crab.state == "walking"


func is_standing(now: float) -> bool:
	return not is_walking() and state.crab.leaves_utc - now <= STAND_UP


func walk_progress(now: float) -> float:
	if not is_walking():
		return 0.0
	return clampf((now - state.crab.walk_started_utc) / walk_seconds(), 0.0, 1.0)


func walk_seconds() -> float:
	return (content.rules.first_visit.walk_minutes if is_first_visit() and int(state.crab.walks) == 0 else content.rules.crab_walk_minutes) * 60.0


const PASSING := 25.0  ## Seconds it stops at a place on the way to one further along.
const NEARLY := 0.96  ## How far along a walk is once the rest of it has been skipped.


## The rest of a walk goes by at once, but for the last few seconds, and so do any stops on the way.
func skip_walk(now: float) -> bool:
	if not is_walking() or walk_progress(now) >= NEARLY:
		return false
	var to := bound_for()
	while state.crab.next_place != to:
		var way := content.way_to(state.crab.next_place, to)
		state.crab.place = state.crab.next_place
		state.crab.next_place = way
	state.crab.walk_started_utc = now - walk_seconds() * NEARLY
	dirty = true
	return true


## Back to the last place it was at, for whoever didn't mean to set off. That goes by at once as well, but for the end of it.
func turn_back(now: float) -> bool:
	if not is_walking() or walk_progress(now) >= NEARLY:
		return false
	var crab: Dictionary = state.crab
	var ahead: String = crab.next_place
	crab.next_place = crab.place
	crab.place = ahead
	crab.erase("bound_for")
	crab.walk_started_utc = now - walk_seconds() * NEARLY
	dirty = true
	return true


## Where it was asked to go, which can be further than the next place, or else just the next place.
func bound_for() -> String:
	var to: Variant = state.crab.get("bound_for")
	return to if to is String and to != "" else str(state.crab.next_place)


## How long until it is where it was asked to go, in seconds.
func walk_left(now: float) -> float:
	var left := walk_seconds() * (1.0 - walk_progress(now))
	var at: String = state.crab.next_place
	while at != bound_for():
		at = content.way_to(at, bound_for())
		left += walk_seconds() + PASSING
	return left


## The places the player can ask for from here: those next to this one, and any other that has been seen.
func can_go() -> Array:
	var near := content.neighbours(state.crab.place)
	return near + content.landings().filter(func(p: String) -> bool: return p != state.crab.place and p not in near and state.places.has(p))


## The player picks a place and it goes, whatever it had in mind and however long it has rested. Left alone, it goes where
## it likes. Returns whether that was somewhere it can go.
func go_to(place: String, now: float) -> bool:
	var crab: Dictionary = state.crab
	if is_walking() or place not in can_go():
		return false
	crab.nudged_this_stop = true
	mark_seen("nudged")
	crab.bound_for = place
	crab.next_place = content.way_to(crab.place, place)
	crab.asked_to_stay_until_utc = null
	crab.rest_until_utc = minf(crab.rest_until_utc, now)
	crab.leaves_utc = minf(crab.leaves_utc, now + STAND_UP)
	_standing_told = false
	dirty = true
	return true


## The player is on its back and has watched it get up, so there is nobody to wait for.
func set_off(now: float) -> void:
	if is_walking() or ashore or now < state.crab.rest_until_utc:
		return
	state.crab.leaves_utc = now
	_standing_told = true
	_advance_crab(now, false)


## Ask it to stay another day. It does.
func ask_to_stay(now: float) -> void:
	var crab: Dictionary = state.crab
	if is_walking():
		return
	crab.erase("bound_for")
	var day: float = content.rules.crab_stay_adds_hours * HOUR
	crab.leaves_utc = maxf(crab.leaves_utc, now + day) if crab.stay_asked_this_stop else maxf(crab.leaves_utc, now) + day  # Asking over and over adds nothing.
	crab.stay_asked_this_stop = true
	crab.asked_to_stay_until_utc = crab.leaves_utc
	_standing_told = false
	dirty = true


func scratch() -> void:
	state.crab.scratches += 1
	dirty = true


func mood(now: float, light: String) -> String:
	if is_standing(now) or is_walking():
		return "curious"
	if now < state.crab.rest_until_utc or light == "night":
		return "sleepy"
	return "content"


## Whether a passenger is where they wanted to go. They get off when the player is back to see it.
func _somebody_got_there() -> bool:
	return Folk.seats(self).any(func(seat: Dictionary) -> bool: return Folk.has_landed(self, seat))


func _depart(at: float) -> void:
	var crab: Dictionary = state.crab
	if crab.next_place == null or crab.next_place not in content.neighbours(crab.place):
		_choose_heading(at)
	crab.state = "walking"
	crab.walk_started_utc = at
	dirty = true


func _arrive(at: float) -> void:
	var crab: Dictionary = state.crab
	if crab.last_visit_utc.has(crab.place):  # It hasn't, if it turned back on the way there.
		crab.last_visit_utc[crab.place] = crab.walk_started_utc
	crab.place = crab.next_place
	crab.nudges.erase(crab.place)
	crab.merge({
		"state": "resting", "arrived_utc": at, "leaves_utc": at + _own_stay(), "walk_started_utc": null,
		"rest_until_utc": at + (content.rules.first_visit.rest_minutes if is_first_visit() else content.rules.crab_rest_minutes) * 60.0, "asked_to_stay_until_utc": null,
		"nudged_this_stop": false, "stay_asked_this_stop": false, "whims": {},
	}, true)
	crab.last_visit_utc[crab.place] = at
	var on: String = bound_for() if crab.get("bound_for") != null else crab.place
	crab.walks = int(crab.walks) + 1
	_standing_told = false
	_choose_heading(at)
	if on == crab.place:
		crab.erase("bound_for")
	else:  # Only passing through. There is time to climb down, and then it waits.
		crab.next_place = content.way_to(crab.place, on)
		crab.leaves_utc = at + PASSING
		crab.rest_until_utc = at
	if not state.events.any(func(e: Dictionary) -> bool: return e.type == "place" and e.id == crab.place):
		_event("place", crab.place, at)


func _advance_crab(now: float, was_away: bool) -> void:
	var crab: Dictionary = state.crab
	var moves := 0
	while true:
		if is_walking():
			var due: float = crab.walk_started_utc + walk_seconds()
			if now < due:
				return
			_arrive(due)
			moves += 1
			if not was_away:
				happened.emit("arrived", crab.place)
		if ashore:
			# It never leaves without you, and gives you time to get settled once you are back.
			if crab.leaves_utc < now + STAND_UP + 30.0:
				crab.leaves_utc = now + STAND_UP + 30.0
				_standing_told = false
			return
		if now < crab.leaves_utc:
			if is_standing(now) and not _standing_told and not was_away:
				_standing_told = true
				happened.emit("standing", crab.next_place)
			return
		if was_away and (moves >= content.rules.crab_moves_while_away_max or moves > 0 and now - state.last_seen_utc > RIDE_WAITS and _somebody_got_there()):
			crab.leaves_utc = now + _own_stay() * 0.5
			return
		_depart(crab.leaves_utc)
		if not was_away:
			happened.emit("left", crab.next_place)


# --- Tiles ----------------------------------------------------------------------------------------------------


func terrace_of(tile: Vector2i) -> String:
	if House.is_up(tile):
		return House.level_up(tile) if House.floors(self).has(tile) else ""
	for id: String in state.home.terraces:  # Asked hundreds of times a frame.
		if (Content.TERRACE_RECTS[id] if Content.TERRACE_RECTS.has(id) else Content.rect_of(id)).has_point(tile):
			return id
	if Land.at(self, tile).is_empty():
		return ""
	var level := Content.land_level(tile)
	return level if level in state.home.terraces else ""


## Everywhere with tiles: the terraces that are open, and the floors above them.
func levels() -> Array:
	var out: Array = state.home.terraces.duplicate()
	for tile: Vector2i in House.floors(self):
		if terrace_of(tile) not in out:
			out.append(terrace_of(tile))
	return out


## Every tile of a terrace, with what has been laid beside it.
func tiles_of(level: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if level.begins_with("above_"):
		out.assign(House.floors(self).keys().filter(func(t: Vector2i) -> bool: return terrace_of(t) == level))
		return out
	var r := Content.rect_of(level)
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	for tile in Content.land_tiles(level):
		if terrace_of(tile) == level:
			out.append(tile)
	return out


## The same for one thing: squares of ground go where there is none yet.
func tiles_for(id: String, level: String) -> Array[Vector2i]:
	return Content.land_tiles(level) if content.layer_of(id) == Content.LAND else tiles_of(level)


func cells(id: String, tile: Vector2i, turn: int) -> Array[Vector2i]:
	var size := content.size_of(id, turn)
	var out: Array[Vector2i] = []
	for x in size.x:
		for y in size.y:
			out.append(tile + Vector2i(x, y))
	return out


static func tile_of(thing: Dictionary) -> Vector2i:
	return Vector2i(int(thing.tile[0]), int(thing.tile[1]))


## The cells of a thing in the order they have when it is not turned, along x first, wherever they are now.
func own_cells(id: String, tile: Vector2i, turn: int) -> Array[Vector2i]:
	var size := content.size_of(id, 0)
	var turned := content.size_of(id, turn)
	var middle := Vector2(turned - Vector2i.ONE) * 0.5
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var p := Vector2(x, y) - Vector2(size - Vector2i.ONE) * 0.5
			for i in turn % 4:
				p = Vector2(-p.y, p.x)
			out.append(tile + Vector2i((p + middle).round()))
	return out


## What stands on a tile, or lies there. Squares of ground are found with Land.at(), and rims have their own core/rims.gd.
func item_at(tile: Vector2i, ground := false) -> Dictionary:
	var layer := Content.GROUND if ground else Content.SOLID
	var widest := content.widest()
	for item: Dictionary in state.home.items:
		var from: Array = item.tile  # Read here and not by tile_of(), which would cost more than all the rest.
		var over := Vector2i(tile.x - int(from[0]), tile.y - int(from[1]))
		if over.x < 0 or over.y < 0 or over.x >= widest or over.y >= widest:  # Asked many times a frame, so most things are passed over quickly.
			continue
		var size := content.size_of(item.id, int(item.turn)) if over != Vector2i.ZERO else Vector2i.ONE
		if over.x < size.x and over.y < size.y and content.layer_of(item.id) == layer:
			return item
	return {}


## All that item_at and plant_at would find, for whoever asks about many tiles at once: [tile to what stands or grows
## there, tile to what lies flat there].
func standing() -> Array:
	var solid := {}
	var flat := {}
	for item: Dictionary in state.home.items:
		if Groundwork.is_drawn(item):
			continue
		var layer := content.layer_of(item.id)
		if item.has("tile") and (layer == Content.SOLID or layer == Content.GROUND):
			for cell in cells(item.id, tile_of(item), int(item.turn)):
				(solid if layer == Content.SOLID else flat)[cell] = item
	for plant: Dictionary in state.home.plants:
		if plant.has("tile") and not solid.has(tile_of(plant)):
			solid[tile_of(plant)] = plant
	return [solid, flat]


## Whether somebody can walk through a thing here: under the middle of an arch or a string of lanterns.
func goes_under(item: Dictionary, tile: Vector2i) -> bool:
	if item.get("id", "") == "gate":
		return item.get("look") != null and int(item.look.get("open", 0)) != 0
	var under: Array = content.objects.get(item.get("id", ""), {}).get("under", [])
	if not under.is_empty():
		return float(own_cells(item.id, tile_of(item), int(item.turn)).find(tile)) in under
	return item.get("id", "") in ["driftwood_arch", "lantern_string"] and tile == cells(item.id, tile_of(item), int(item.turn))[1]


func plant_at(tile: Vector2i) -> Dictionary:
	for plant: Dictionary in state.home.plants:
		var at: Array = plant.tile  # Read here for the same reason as in item_at().
		if int(at[0]) == tile.x and int(at[1]) == tile.y:
			return plant
	return {}


func by_uid(uid: int) -> Dictionary:
	for thing: Dictionary in state.home.items + state.home.plants:
		if int(thing.uid) == uid:
			return thing
	return {}


## Rugs and paths may lie under other things, but not under a plant, in a pot or out of it. A pot may hold one plant.
## Otherwise it is one thing to a tile.
func can_place(id: String, tile: Vector2i, turn: int, ignore_uid := -1) -> bool:
	match content.layer_of(id):
		Content.LAND: return Land.fits(self, id, tile, ignore_uid)
		Content.RIM: return Inner.fits(self, tile, turn, ignore_uid) if Inner.is_wall(id) else Rims.fits(self, tile, turn, ignore_uid)
		Content.SURFACE: return Groundwork.fits(self, id, tile, ignore_uid)
		Content.HOUSE: return House.fits(self, tile, ignore_uid)
		Content.WALL: return Hanging.fits(self, tile, turn, ignore_uid, id)
	var ground := content.is_ground(id)
	var level := terrace_of(tile)
	if Content.ROOM_RECTS.has(level) and Sites.of(id) in Rooms.TOO_BIG:
		return false
	for cell in cells(id, tile, turn):
		if level == "" or terrace_of(cell) != level or not takes(id, cell):
			return false
		var there := item_at(cell, ground)
		if not there.is_empty() and int(there.uid) != ignore_uid:
			return false
		if not plant_at(cell).is_empty() and not (ignore_uid >= 0 and there.get("uid", -2) == ignore_uid) and not (ground and content.is_planter(item_at(cell).get("id", ""))):  # A rug goes under a pot, whatever grows in that.
			return false
	return Rims.under(self, cells(id, tile, turn)).is_empty()


## Whether the place itself would have such a thing, whatever stands there now: no pond, no stairs, and no
## house inside a house.
func takes(id: String, tile: Vector2i) -> bool:
	return not Groundwork.is_wet(self, tile) and not House.is_stair(self, tile) and (House.at(self, tile).is_empty() or not House.is_too_big(id))


## Whether nothing stands or grows here and it is dry. Rugs and paths don't count.
func is_bare(tile: Vector2i) -> bool:
	return item_at(tile).is_empty() and plant_at(tile).is_empty() and not Groundwork.is_wet(self, tile)


## Where a thing can stand turned this way: with its middle as near as can be to `about`, on the same level, at most
## `reach` tiles off. Where it stands now wins a tie. Null if there is nowhere.
func room_turned(thing: Dictionary, turn: int, about: Vector2, reach: float) -> Variant:
	var uid := int(thing.uid)
	var own := tile_of(thing)
	var size := content.size_of(thing.id, turn)
	if size.x == size.y or content.layer_of(thing.id) in [Content.LAND, Content.RIM]:  # It covers the same ground whichever way it faces.
		return own if can_place(thing.id, own, turn, uid) else null
	var best: Variant = null
	var least := reach + 0.01
	for to: Vector2i in [own] + tiles_of(terrace_of(own)):
		var gap := (Vector2(to) + Vector2(size - Vector2i.ONE) * 0.5).distance_to(about)
		if gap < least - 0.001 and can_place(thing.id, to, turn, uid):
			least = gap
			best = to
	return best


func can_plant(tile: Vector2i, ignore_uid := -1) -> bool:
	var item := item_at(tile)
	if terrace_of(tile) == "" or item.is_empty() and not (item_at(tile, true).is_empty() and Groundwork.takes_roots(self, tile)):  # A pot may stand on a rug.
		return false
	if not item.is_empty() and not content.is_planter(item.id) or item.is_empty() and (House.is_up(tile) or House.is_stair(self, tile) or Content.ROOM_RECTS.has(terrace_of(tile))):
		return false
	var plant := plant_at(tile)
	return plant.is_empty() or int(plant.uid) == ignore_uid


## What grew in a pot can't stay on a rug or on floorboards without the pot. It waits in the satchel.
func _off_the_rug(plant: Dictionary) -> void:
	if not plant.is_empty() and not can_plant(tile_of(plant), int(plant.uid)):
		MakeSpace.lift_out(self, plant, state.last_seen_utc)


func _uid() -> int:
	var uid := int(state.home.next_uid)
	state.home.next_uid = uid + 1
	return uid


# --- Tending --------------------------------------------------------------------------------------------------


func _stage_seconds(id: String) -> float:
	return content.plants.get(id, {}).get("grow_hours", 24.0) * HOUR / content.rules.growth_stages  # One from a later build waits a day.


func _add_plant(id: String, tile: Vector2i, from: String, now: float) -> Dictionary:
	var plant := {"uid": _uid(), "id": id, "tile": [tile.x, tile.y], "planted_utc": now, "from_place": from,
		"stage": 0, "stage_ready_utc": now + _stage_seconds(id) * Workshop.haste(self, tile), "cared_this_stage": false, "gift_ready_utc": null}
	state.home.plants.append(plant)
	return plant


func plant_seed(id: String, tile: Vector2i, now: float) -> Dictionary:
	if int(state.bag.seeds.get(id, 0)) < 1 or not can_plant(tile):
		return {}
	state.bag.seeds[id] = int(state.bag.seeds[id]) - 1
	if state.bag.seeds[id] == 0:
		state.bag.seeds.erase(id)
	var plant := _add_plant(id, tile, state.bag.seed_sources.get(id, state.crab.place), now)
	if is_first_visit():
		plant.stage_ready_utc = minf(plant.stage_ready_utc, now + content.rules.first_visit.sprout_seconds)
	mark_seen("planted")
	_check_terraces(now)
	return plant


## A seed that was sown by mistake is a seed again. Only until it has come up.
func unplant(plant: Dictionary) -> bool:
	if int(plant.get("stage", 1)) != 0:
		return false
	state.home.plants.erase(plant)
	state.bag.seeds[plant.id] = int(state.bag.seeds.get(plant.id, 0)) + 1
	dirty = true
	return true


func is_grown(plant: Dictionary) -> bool:
	return int(plant.stage) >= int(content.rules.growth_stages)


func has_gift(plant: Dictionary, now: float) -> bool:
	return is_grown(plant) and plant.gift_ready_utc != null and plant.gift_ready_utc <= now


func can_care(plant: Dictionary) -> bool:
	return content.plants.has(plant.id) and not is_grown(plant) and not plant.cared_this_stage


## Water a plant. Works once per stage and takes a quarter off what is left of it, or a third after a meal.
func care(plant: Dictionary, now: float) -> bool:
	if not can_care(plant):
		return false
	plant.cared_this_stage = true
	if plant.stage_ready_utc == null:  # The first seedling, which has been waiting for this.
		plant.stage = 1
		plant.stage_ready_utc = now + 75.0
	else:
		var left: float = maxf(0.0, plant.stage_ready_utc - now)
		plant.stage_ready_utc = now + left * (1.0 - (Kitchen.FED_CARE if Kitchen.is_fed(self, now) else content.rules.care_cuts_remaining_stage_by))
	mark_seen("water")
	dirty = true
	return true


## Pick what a grown plant is offering, and one more where bees come. Returns {gift, seed, n} or nothing.
func pick(plant: Dictionary, now: float) -> Dictionary:
	if not has_gift(plant, now):
		return {}
	var bag: Dictionary = state.bag
	var n := int(content.rules.harvest_gives.gift) + int(Links.has_bees(self, plant)) + int(plant in Links.by_a_lamp(self))
	bag.gifts[plant.id] = int(bag.gifts.get(plant.id, 0)) + n
	var seed_given: bool = int(bag.seeds.get(plant.id, 0)) < content.rules.harvest_seed_only_if_holding_fewer_than
	if seed_given:
		bag.seeds[plant.id] = int(bag.seeds.get(plant.id, 0)) + int(content.rules.harvest_gives.seed)
		bag.seed_sources[plant.id] = plant.from_place
	Colours.learn(self, plant.id)
	var crossed := Crosses.take(self, plant, now)
	plant.gift_ready_utc = now + content.plants[plant.id].bear_hours * HOUR * Workshop.haste(self, tile_of(plant))
	mark_seen("picked")
	dirty = true
	return {"gift": plant.id, "seed": seed_given, "n": n, "crossed": crossed}


## One picked thing leaves the satchel.
func give_away(plant_id: String) -> bool:
	var gifts: Dictionary = state.bag.gifts
	if int(gifts.get(plant_id, 0)) < 1:
		return false
	gifts[plant_id] = int(gifts[plant_id]) - 1
	if gifts[plant_id] == 0:
		gifts.erase(plant_id)
	dirty = true
	return true


func give_gift(plant_id: String) -> bool:
	if not give_away(plant_id):
		return false
	state.crab.gifts = int(state.crab.gifts) + 1
	dirty = true
	return true


## A bowl of something, which counts as a present like any other.
func give_dish(dish: String) -> bool:
	if not Kitchen.take_bowl(self, dish):
		return false
	state.crab.gifts = int(state.crab.gifts) + 1
	crabs.saw("dishes", dish)
	return true


func _advance_plants(now: float) -> void:
	var wet := Workshop.watered(self)
	for plant: Dictionary in Rooms.plants(self):
		if not content.plants.has(plant.id):
			continue
		while not is_grown(plant) and plant.stage_ready_utc != null and plant.stage_ready_utc <= now:
			var at: float = plant.stage_ready_utc
			plant.stage = int(plant.stage) + 1
			plant.cared_this_stage = false
			dirty = true
			if is_grown(plant):
				plant.stage_ready_utc = null
				plant.gift_ready_utc = at
				if not state.events.any(func(e: Dictionary) -> bool: return e.type == "grown" and e.id == plant.id):
					_event("grown", plant.id, at)
				happened.emit("grown", str(plant.uid))
			else:
				plant.stage_ready_utc = at + _stage_seconds(plant.id) * Workshop.haste(self, tile_of(plant), plant)
				if wet.has(tile_of(plant)):  # Watered the moment it can be, also while nobody was here.
					Workshop.soak(self, plant, at)
				happened.emit("stage", str(plant.uid))
		if wet.has(tile_of(plant)):
			Workshop.soak(self, plant, now)


# --- Making and placing ---------------------------------------------------------------------------------------


func can_make(id: String) -> bool:
	if content.objects[id].get("found", false) or not Patterns.knows(self, id):
		return false
	var cost: Dictionary = content.objects[id].cost
	return cost.keys().all(func(m: String) -> bool: return int(state.bag.materials.get(m, 0)) >= int(cost[m]))


## Turns materials into something in the bag, ready to place.
func make(id: String) -> bool:
	if not can_make(id) and not Sites.can_begin(self, id):
		return false
	for material: String in content.objects[id].cost:
		state.bag.materials[material] = int(state.bag.materials[material]) - int(content.objects[id].cost[material])
	Patterns.shown(self, id)
	for i in int(content.objects[id].get("gives", 1)):
		state.bag.stored_items.append({"id": id, "from_place": _source_of(id), "skin": null, "fresh": true})
	dirty = true
	return true


## Undo a make that was never placed, so changing your mind costs nothing.
func unmake(id: String) -> void:
	id = Hanging.of(id)
	var gives := int(content.objects[id].get("gives", 1))
	if stored_count(id) < gives:
		return
	for i in gives:
		_take_stored(id)
	for material: String in content.objects[id].cost:
		state.bag.materials[material] = int(state.bag.materials[material]) + int(content.objects[id].cost[material])
	dirty = true


func _source_of(id: String) -> String:
	var cost: Dictionary = content.objects[id].cost
	if cost.is_empty():
		return state.crab.place
	var main: String = cost.keys().reduce(func(a: String, b: String) -> String: return a if cost[a] >= cost[b] else b)
	return state.bag.material_sources.get(main, state.crab.place)


func stored_count(id: String) -> int:
	id = Hanging.of(id)
	return state.bag.stored_items.filter(func(item: Dictionary) -> bool: return item.id == id).size()


## Whether the next one out of the bag has only ever been materials, and still has to be put together.
func is_fresh(id: String) -> bool:
	for i in range(state.bag.stored_items.size() - 1, -1, -1):
		if state.bag.stored_items[i].id == id:
			return state.bag.stored_items[i].get("fresh", false)
	return false


## Things of one kind that look the same are one pile in the satchel. This tells the piles apart.
static func look_key(item: Dictionary) -> String:
	var own: Dictionary = item.get("look", {}) if item.get("look") != null else {}
	return item.id + ("" if item.get("skin") == null else ":" + str(item.skin)) + ("" if own.is_empty() else ":%x" % hash(own)) + (":room %d" % int(item.room) if Rooms.has_room(item) else "")


## The next one out of the satchel will be one that looks like this.
func pick_stored(key: String) -> Dictionary:
	var stored: Array = state.bag.stored_items
	for i in range(stored.size() - 1, -1, -1):
		if look_key(stored[i]) == key:
			stored.append(stored.pop_at(i))
			return stored[-1]
	return {}


## The one that would come out next.
func next_stored(id: String) -> Dictionary:
	for i in range(state.bag.stored_items.size() - 1, -1, -1):
		if state.bag.stored_items[i].id == id:
			return state.bag.stored_items[i]
	return {}


func _take_stored(id: String) -> Dictionary:
	id = Hanging.of(id)
	for i in range(state.bag.stored_items.size() - 1, -1, -1):
		if state.bag.stored_items[i].id == id:
			return state.bag.stored_items.pop_at(i)
	return {}


func place_stored(id: String, tile: Vector2i, turn: int, now: float) -> Dictionary:
	if stored_count(id) < 1 or not can_place(id, tile, turn):
		return {}
	var item := _take_stored(id)
	item.id = id
	item.erase("fresh")
	if id == Land.SEED:  # It goes into boards that lie there already.
		was_made(id, now)
		return Land.sow(self, tile, now)
	if item.get("memory") == "here_before":
		mark_seen("unpacked")
	item.merge({"uid": _uid(), "tile": [tile.x, tile.y], "turn": turn})
	item.merge({"placed_utc": now, "placed_at": state.crab.place, "memory": null})
	if id == "feeder" and item.get("look") is Dictionary:
		item.look.eats_utc = null  # Nobody could come to it in the satchel.
	state.home.items.append(item)
	if id == "washing_line":
		Wardrobe.line_placed(self, int(item.uid), now)
	if not Sites.is_site(id):
		was_made(id, now, item.memory != "here_before")
	dirty = true
	_check_terraces(now)
	return item


## Something stands in the garden that has been made. The first of each is written down.
func was_made(id: String, now: float, by_hand := true) -> void:
	id = Hanging.of(id)
	if not state.events.any(func(e: Dictionary) -> bool: return e.type == "made" and e.id == id):
		_event("made", id, now)
	if by_hand:
		mark_seen("made")
	dirty = true


func move_thing(thing: Dictionary, tile: Vector2i, turn: int) -> bool:
	var uid := int(thing.uid)
	if thing.has("stage"):
		if not can_plant(tile, uid):
			return false
	else:
		if not can_place(thing.id, tile, turn, uid):
			return false
		if content.is_planter(thing.id):
			var was := own_cells(thing.id, tile_of(thing), int(thing.turn))
			var held := was.map(plant_at)
			var to := own_cells(thing.id, tile, turn)
			for i in was.size():
				if not held[i].is_empty():
					held[i].tile = [to[i].x, to[i].y]
		thing.turn = turn
	thing.tile = [tile.x, tile.y]
	Land.forget()
	dirty = true
	return true


## Back into the bag whole, remembering where it came from.
func put_away(item: Dictionary, from: Dictionary = state.home) -> void:
	if item.has("stage"):
		return
	if Sites.is_site(item.id):
		Sites.give_back(self, item, from)
		return
	if item.id == Bond.SHELL:
		Bond.take(self, item)
		return
	take_held(item)
	Shelf.clear(self, item)
	Holds.clear(self, item)
	Refine.clear(self, item)
	Wardrobe.line_put_away(self, int(item.uid))
	from.items.erase(item)
	if Groundwork.is_drawn(item):
		Groundwork.hand_back(state, item)
		dirty = true
		return
	if item.id == Land.LAWN:
		Land.lift(self, item)
		return
	if content.is_planter(item.id):
		for cell in cells(item.id, tile_of(item), int(item.turn)):
			_off_the_rug(plant_at(cell))
	var kept := item.duplicate()
	for key: String in ["uid", "tile", "turn", "on"]:
		kept.erase(key)
	kept.id = Hanging.of(kept.id)
	state.bag.stored_items.append(kept)
	dirty = true


## Lanterns start lit and fires start out.
func is_on(item: Dictionary) -> bool:
	if item.id == Visits.HALF:
		return shells_glow
	if item.id == GuestBook.BOOK:  # It lies open while there is something new in it.
		return GuestBook.is_new(self)
	return item.get("on", item.id != "fire_ring" and FurnitureModels.fact("STARTS_OFF", item.id) != true)


func switch(item: Dictionary) -> bool:
	item.on = not is_on(item)
	dirty = true
	return item.on


## Sets one dish, picked thing or keepsake down on a table. `kind` is dish, gift or keepsake.
func set_on(table: Dictionary, kind: String, id: String) -> bool:
	if table.get("holds") != null:
		return false
	match kind:
		"dish":
			if not Kitchen.take_bowl(self, id):
				return false
		"gift":
			if not give_away(id):
				return false
		"keepsake":
			if id not in state.bag.keepsakes:
				return false
			state.bag.keepsakes.erase(id)
	table.holds = {"kind": kind, "id": id}
	dirty = true
	return true


## Takes whatever a table holds back into the satchel. Returns {kind, id} or nothing.
func take_held(table: Dictionary) -> Dictionary:
	if table.get("holds") == null:
		return {}
	var held: Dictionary = table.holds
	table.erase("holds")
	match held.kind:
		"dish": Kitchen.give_bowl(self, held.id)
		"gift": state.bag.gifts[held.id] = int(state.bag.gifts.get(held.id, 0)) + 1
		"keepsake": state.bag.keepsakes.append(held.id)
	dirty = true
	return held


func things_placed() -> int:
	var count := float(Rooms.plants(self).size())
	for item: Dictionary in Rooms.items(self):
		if item.id in [Friends.PARCEL, Bond.SHELL] or Sites.is_site(item.id) or content.layer_of(item.id) in [Content.LAND, Content.RIM, Content.SURFACE, Content.HOUSE]:
			continue
		count += 1.0 / content.objects.get(item.id, {}).get("gives", 1)
	return int(count + 0.01)


func settled_count() -> int:
	return state.creatures.values().filter(func(c: Dictionary) -> bool: return c.step == "settled").size()


func _check_terraces(now: float) -> void:
	if Rooms.is_inside(self):
		return
	for id: String in content.terraces:
		var opens: Variant = content.terraces[id].opens
		if id in state.home.terraces or opens == null:
			continue
		if things_placed() >= opens.things_placed:
			state.home.terraces.append(id)
			_event("terrace", id, now)
			happened.emit("terrace", id)


# --- Ashore ---------------------------------------------------------------------------------------------------


## What is lying about at a place right now: a list of {kind, taken}, where kind is a material or "seed:ID".
func pickups(place: String, now: float) -> Array:
	var here: Dictionary = state.places.get(place, {})
	var full_by: float = now + content.rules.gathering.beach_back_minutes * 60.0
	if not here.is_empty():
		here.refills_utc = minf(here.refills_utc, full_by)  # The first builds kept a beach bare for half a day.
	if here.is_empty() or now >= here.refills_utc:
		var first := here.is_empty()
		here = {"refills_utc": full_by, "spots": [], "visits": here.get("visits", 0), "picked": here.get("picked", {})}
		state.places[place] = here
		for kind: String in content.places[place].spots:
			for i in int(content.places[place].spots[kind]):
				here.spots.append({"kind": _pick_seed(place) if kind == "seed" else kind, "taken": false})
				if kind != "seed" and not (first and place in ["long_sand", "river_mouth"]):  # The first evening is measured out by hand.
					here.spots[-1].n = int(content.rules.gathering.heap)
		if not first:
			for kind: String in content.places[place].get("later", []):
				here.spots.append({"kind": kind, "taken": false, "n": int(content.rules.gathering.heap)})
		if first and place == "long_sand":
			# The first landing always holds enough for a choice of things to make, plus a second seed.
			for kind: String in ["driftwood", "driftwood", "fibre", _pick_seed(place)]:
				here.spots.append({"kind": kind, "taken": false})
		elif first and place == "river_mouth":
			# With Long Sand's stone, enough for a water bowl. The frog here wants that and some taro.
			var taro: bool = here.spots.any(func(s: Dictionary) -> bool: return s.kind == "seed:taro")
			for kind: String in ["stone", _pick_seed(place) if taro else "seed:taro"]:
				here.spots.append({"kind": kind, "taken": false})
		dirty = true
	return here.spots


## Someone who has eaten, or who is warm somewhere cold, finds one more thing each. Once each time a beach refills.
func _leave_extras(place: String, now: float) -> void:
	var here: Dictionary = state.places[place]
	var had: Array = here.get("extras", [])
	if Kitchen.is_fed(self, now) and "fed" not in had:
		had.append("fed")
		here.spots.append({"kind": ["driftwood", "stone", "fibre"][rng.randi() % 3], "taken": false})
	if Berg.is_cold(self, place, by_night) and not Berg.is_at(self, place) and is_warm(now) and "warm" not in had:
		had.append("warm")
		here.spots.append({"kind": "fibre", "taken": false})
	here.extras = had
	dirty = true


## Warm from what they wear or have eaten. A lit fire warms as well, but only while sitting at it.
func is_warm(now: float) -> bool:
	return Wardrobe.is_warm(self) or Kitchen.is_hot(self, now)


func _pick_seed(place: String) -> String:
	return new_seed(content.places[place].get("seed_areas", [content.places[place].area]), place)


## A seed from these parts of the island, one the player has never had if there is one. Some plants are found in one
## place first. Once you have been there, they turn up elsewhere too.
func new_seed(areas: Array, place := "") -> String:
	var pool: Array = content.plants.keys().filter(func(id: String) -> bool:
		var first: String = content.plants[id].get("first_at", place)
		return content.plants[id].area in areas and (first == place or been_to(first)))
	var lying: Array = state.places.get(place, {}).get("spots", []).map(func(s: Dictionary) -> String: return s.kind)
	var fresh := pool.filter(func(id: String) -> bool:
		return not state.bag.seeds.has(id) and "seed:" + id not in lying \
				and not state.home.plants.any(func(p: Dictionary) -> bool: return p.id == id))
	var own := fresh.filter(func(id: String) -> bool: return content.plants[id].get("first_at", "") == place)
	var wanted := Guide.wanted_plants(self)
	var one_lies: bool = wanted.any(func(id: String) -> bool: return "seed:" + id in lying)
	wanted = wanted.filter(func(id: String) -> bool: return id in pool)
	if own.is_empty() and not one_lies and not wanted.is_empty():  # What an animal waits for must not be a matter of luck. One at a time, and the rest is a surprise.
		return "seed:" + wanted[rng.randi() % wanted.size()]
	var from: Array = pool if fresh.is_empty() else (fresh if own.is_empty() else own)
	return "seed:" + from[rng.randi() % from.size()]


## Where the seedlings of a plant turn up, of the places the player has been to.
func plant_places(id: String) -> Array:
	var plant: Dictionary = content.plants[id]
	return content.places.keys().filter(func(place: String) -> bool:
		return been_to(place) and plant.area in content.places[place].get("seed_areas", [content.places[place].area]) \
				and plant.get("first_at", place) == place)


## How much there is in what lies there. A home saved a while ago may still have smaller ones.
static func heap(spot: Dictionary) -> int:
	return int(spot.get("n", 1))


## With `now`, the wait for more begins afresh, so that a beach picked bare is never full again on the way back up.
func take(place: String, index: int, now := -1.0) -> String:
	var spot: Dictionary = state.places[place].spots[index]
	if spot.taken:
		return ""
	spot.taken = true
	if now >= 0.0:
		state.places[place].refills_utc = now + content.rules.gathering.beach_back_minutes * 60.0
	dirty = true
	var bag: Dictionary = state.bag
	if spot.kind.begins_with("seed:"):
		var id: String = spot.kind.trim_prefix("seed:")
		bag.seeds[id] = int(bag.seeds.get(id, 0)) + 1
		bag.seed_sources[id] = place
	else:
		bag.materials[spot.kind] = int(bag.materials.get(spot.kind, 0)) + heap(spot)
		bag.material_sources[spot.kind] = place
	return spot.kind


## Whether some of a material lies at a place now, or will by the time anybody looks.
func has_lying(place: String, kind: String, now: float) -> bool:
	var patch := Patches.giving(self, place, kind)
	if patch != "" and Patches.is_ready(self, place, patch, now):
		return true
	var there: Dictionary = state.places.get(place, {})
	if there.is_empty() or now >= there.refills_utc:
		return _washes_up(place, kind)
	return there.spots.any(func(s: Dictionary) -> bool: return s.kind == kind and not s.taken)


## Whether the next filling of a beach holds this material. All but the very first also bring what comes later (see pickups).
func _washes_up(place: String, kind: String) -> bool:
	return int(content.places[place].spots.get(kind, 0)) > 0 or state.places.has(place) and kind in content.places[place].get("later", [])


## Where the nearest wood, stone or grass is: {how, place, when}. `how` is "down_here", "here", "pool", "dunes", "heading", "near" or
## "later", and only "later" has a `when`, in words.
func where_is(kind: String, now: float) -> Dictionary:
	if kind in Materials.MADE:
		return Refine.where_is(self, kind, now)
	var at := here()
	if ashore and has_lying(at, kind, now):
		return {"how": "down_here", "place": at, "when": ""}
	var landing: String = state.crab.place
	if is_walking():
		landing = state.crab.next_place
		if has_lying(landing, kind, now):
			return {"how": "heading", "place": landing, "when": ""}
	elif has_lying(landing, kind, now):
		return {"how": "here", "place": landing, "when": ""}
	for inland: String in content.further(landing):
		if not is_walking() and been_to(inland) and has_lying(inland, kind, now):
			return {"how": "pool" if inland == "green_pool" else inland, "place": inland, "when": ""}
	var near := content.neighbours(landing)
	if not is_walking():
		for place: String in near:
			if has_lying(place, kind, now):
				return {"how": "near", "place": place, "when": ""}
	var best := Materials.home_of(kind)  # Which may be anywhere on the island.
	if best != "" and has_lying(best, kind, now):
		return {"how": "far", "place": best, "when": ""}
	for place: String in [landing] + near:
		if (_washes_up(place, kind) or Patches.giving(self, place, kind) != "") and (best == "" or _more_at(place, kind, now) < _more_at(best, kind, now)):
			best = place
	return {"how": "later", "place": best, "when": Guide.in_words((_more_at(best, kind, now) - now) / HOUR, GameClock.hour_of(now))}


## The next landing with a beach full of things to pick up, or "": the one the player has been away from longest.
func full_nearby(now: float) -> String:
	var full := content.neighbours(state.crab.place).filter(func(p: String) -> bool: return now >= float(state.places.get(p, {}).get("refills_utc", 0.0)) or Guide.left_lying(self, p) >= Guide.ENOUGH)
	full.sort_custom(func(a: String, b: String) -> bool: return float(state.places.get(a, {}).get("refills_utc", 0.0)) < float(state.places.get(b, {}).get("refills_utc", 0.0)))
	return "" if full.is_empty() else full[0]


## When there will be more of a material at a place.
func _more_at(place: String, kind: String, now: float) -> float:
	var patch := Patches.giving(self, place, kind)
	var grown := Patches.back_at(self, place, patch) if patch != "" else INF
	var washed: float = state.places.get(place, {}).get("refills_utc", now) if _washes_up(place, kind) else INF
	return maxf(now, minf(grown, washed))


func go_ashore(now: float) -> bool:
	if is_walking():
		return false
	ashore = true
	pickups(state.crab.place, now)
	_leave_extras(state.crab.place, now)
	state.places[state.crab.place].visits = int(state.places[state.crab.place].visits) + 1
	for further: String in content.further(state.crab.place):
		pickups(further, now)
	mark_seen("shore")
	return true


## Where the player is: further in, or wherever the crab is.
func here() -> String:
	return walked_in if walked_in != "" else state.crab.place


func been_to(place: String) -> bool:
	return int(state.places.get(place, {}).get("visits", 0)) > 0


## On foot to the next place along, or to one further in. Returns whether it is the first time ever. On the way back
## out it only says where they are.
func walk_in(now: float, to := "") -> bool:
	var ways := content.further(state.crab.place)
	var place: String = to if to != "" else (ways[0] if not ways.is_empty() else "")
	if not ashore or place not in ways or walked_in == place:
		return false
	var back := walked_in != "" and ways.find(place) < ways.find(walked_in)
	walked_in = place
	var first := not been_to(place)  # Also on the way out, for whoever came in by a door further in.
	if back and not first:
		return false
	state.places[place].visits = int(state.places[place].visits) + 1
	if first:
		_event("place", place, now)
	dirty = true
	if place == Swamp.PLACE:
		Swamp.came(self, now)
	# Rain goes up the first time there is a frog at home to have told the others. Later, now and then.
	if place == "green_pool" and content.wonders.has("rising_rain") and creature_step("tree_frog") == "settled":
		var known: bool = state.wonders.has("rising_rain")
		if not known or rng.randf() < 0.15:
			if not known:
				state.wonders["rising_rain"] = now
				_event("wonder", "rising_rain", now)
			happened.emit("wonder", "rising_rain")
	return first


func walk_out() -> void:
	walked_in = ""


## Through a door to a place behind another landing (core/ways.gd). The crab has walked round meanwhile, and rests there.
## Returns whether they have never been to that place.
func come_out(at: String, now: float) -> bool:
	var landing := content.landing_of(at)
	if not ashore or landing == "" or is_walking():
		return false
	if landing != state.crab.place:
		state.crab.next_place = landing
		state.crab.walk_started_utc = now
		_arrive(now)
	walked_in = ""
	for place: String in [landing] + content.further(landing):
		pickups(place, now)
	dirty = true
	return walk_in(now, at) if at != landing else false


## With `was_away`, days may have gone by with the phone put down on the beach.
func come_home(now: float, was_away := false) -> void:
	ashore = false
	walked_in = ""
	_advance_crab(now, was_away)
	_bring_crablets(now)


func talk(person: String) -> int:
	var known: Dictionary = state.people.get(person, {"talks": 0})
	known.talks = int(known.talks) + 1
	state.people[person] = known
	dirty = true
	return known.talks


func choose(choice: String, option: String, now: float) -> void:
	if state.choices.has(choice):
		return
	state.choices[choice] = option
	_event("choice", choice, now)
	happened.emit("choice", choice)


## Whether a choice was made in this very visit. Whoever it was made with stays where they are until the next one.
func has_just_chosen(choice: String) -> bool:
	return state.events.any(func(e: Dictionary) -> bool:
		return e.type == "choice" and e.id == choice and e.t >= state.visit.started_utc)


func find_secret(id: String, now: float) -> bool:
	if id in state.secrets:
		return false
	state.secrets.append(id)
	state.bag.keepsakes.append(id)
	_event("secret", id, now)
	happened.emit("secret", id)
	return true


# --- Creatures and wonders ------------------------------------------------------------------------------------


func creature_step(id: String) -> String:
	return state.creatures.get(id, {}).get("step", "")


func needs_met(id: String) -> bool:
	for need: Dictionary in content.creatures[id].needs:
		var count := 0
		for plant: Dictionary in state.home.plants:
			if is_grown(plant) and (plant.id == need.get("plant") or need.get("tag") in content.plants.get(plant.id, {}).get("tags", [])):
				count += 1
		for item: Dictionary in state.home.items:
			if need.get("tag") in content.objects.get(item.id, {}).get("tags", []):
				count += 1
		if count < need.count:
			return false
	return true


## The four crablets come all together, once there is a pigface in flower and the player is home to see it.
func _bring_crablets(now: float) -> void:
	var id := Residents.CRABLETS
	if ashore or creature_step(id) == "settled" or creature_step(id) == "" and not needs_met(id):
		return
	state.creatures[id] = {"step": "settled", "since_utc": state.creatures.get(id, {}).get("since_utc", now), "home_uid": null}
	state.visit.creature_stepped = true  # They are enough company for one visit.
	_event("creature_settled", id, now)
	dirty = true
	happened.emit("creature", id)


func _check_creatures(now: float) -> void:
	_bring_crablets(now)
	if state.visit.creature_stepped:
		return
	var steps: Array = content.rules.creature_steps
	# The one that has waited longest goes first, so nobody is crowded out.
	var ids: Array = content.creatures.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return state.creatures.get(a, {}).get("since_utc", 0.0) < state.creatures.get(b, {}).get("since_utc", 0.0))
	for id: String in ids:
		if id == Residents.CRABLETS:
			continue
		var step := steps.find(creature_step(id))
		if step == steps.size() - 1 or step < 0 and not needs_met(id):  # Whoever is on the way comes, even if what they like is packed for a while.
			continue
		if step >= 0 and now - state.creatures[id].since_utc < content.rules.creature_step_min_hours * HOUR:
			continue
		state.creatures[id] = {"step": steps[step + 1], "since_utc": now, "home_uid": null}
		state.visit.creature_stepped = true
		_event("creature_" + steps[step + 1], id, now)
		happened.emit("creature", id)
		return


## The whale comes for certain two days in, once there is washing for its shadow to cross. Later, now and then.
func _check_wonders(now: float) -> void:
	if ashore or now - state.visit.started_utc < 20.0 or state.visit.get("wonder_rolled", false):
		return
	var line := {}
	for item: Dictionary in state.home.items:
		if item.id == "washing_line":
			line = item
	if line.is_empty() or now - state.created_utc < 2 * DAY:
		return
	state.visit.wonder_rolled = true
	var first: bool = not state.wonders.has("whale_over")
	if not first and rng.randf() > 0.15:
		return
	crabs.saw("whale_over")
	if first:
		state.wonders["whale_over"] = now
		line.memory = "first_whale"
		_event("wonder", "whale_over", now)
	dirty = true
	happened.emit("wonder", "whale_over")
