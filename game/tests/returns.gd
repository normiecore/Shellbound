extends "res://tests/months.gd"
## Comes back to homes after days, months or a year away, from the middle of anything: a beach, a walk, the ice, a burrow, a word with
## somebody. The people of months.gd live there; now and then the phone is put away mid-visit, and a copy of the home is
## opened again after each of GAPS. What is lost, what no longer fits and what Nipper sends them back to that isn't there
## are faults. Not one of the tests, because it takes minutes. Draws nothing. Run with:
##   KIND=weekly HOMES=1 godot --headless --path game -s res://tests/returns.gd
## Everything months.gd takes works here too. SHARE=0.1 is how often a moment is tried, SHOW=1 prints what they come back to, and
## KEEP=folder saves each home as it was left, for returns_play.gd.

const GAPS := [2.5, 4.0, 9.0, 31.0, 100.0, 400.0]  ## Days.


## As much of the game as Nipper's word on coming home asks for.
class Stand extends Node:
	var sim: Sim
	var words := {}


var stand := Stand.new()
var known_play: KnownPlay
var luck := RandomNumberGenerator.new()  ## Of its own, so that the lives go as they do without this.
var tried := 0
var trying := false


func _initialize() -> void:
	luck.seed = 11
	stand.words = words
	known_play = KnownPlay.new(stand)
	super()
	print("%d moments left and come back to" % tried)
	known_play.free()
	stand.free()


# --- The moments ----------------------------------------------------------------------------------------------------------


func tend(busy: float) -> void:
	super(busy)
	leave_at("after watering")


func talk_to(who: String, where: String) -> void:
	super(who, where)
	leave_at("having talked to " + who)


func neighbours(place: String, light: String, busy: float) -> void:
	super(place, light, busy)
	leave_at("with the neighbours at " + place)


func on_beach(place: String, light: String, busy: float) -> void:
	leave_at("just come to " + place)
	super(place, light, busy)
	leave_at("about to leave " + place)


func craft(busy: float) -> void:
	super(busy)
	leave_at("having made things")


func garden(busy: float) -> void:
	super(busy)
	leave_at("having planted")


func travel(to: String) -> void:
	if not sim.is_walking() and luck.randf() < 0.2 and to in sim.can_go():  # On the way there: a copy sets off and is left at that.
		var mine := sim
		sim = copy(mine)
		if sim.go_to(to, t):
			leave_at("about to go to " + to)
			sim.set_off(t + 5.0)
			leave_at("on the way to " + to)
		sim = mine
	super(to)


func copy(of: Sim) -> Sim:
	var out := Sim.new(content, luck.randi_range(1, 1 << 30))
	out.state = SaveFile.decode(SaveFile.encode(of.state))
	return out


# --- And back -------------------------------------------------------------------------------------------------------------


func leave_at(doing: String) -> void:
	if trying or luck.randf() > (float(OS.get_environment("SHARE")) if OS.has_environment("SHARE") else 0.03):
		return
	trying = true
	var mine := sim
	var then := t
	var luck_then := r.state
	sim.tick(t)
	for line in ear.all():
		fault("error: " + line, doing)
	if OS.has_environment("KEEP"):
		var file := FileAccess.open(OS.get_environment("KEEP").path_join("%s_%s_%03d.json" % [OS.get_environment("KIND"), sim.state.save_id, int(sim.state.visit.number)]), FileAccess.WRITE)
		file.store_string(SaveFile.encode(sim.state))
	for gap: float in GAPS:
		var hour: float = [7.0, 12.4, 18.2, 21.5][luck.randi() % 4]
		var now := then + gap * DAY
		now += hour * H - fposmod(now + GameClock.zone(), DAY)
		sim = copy(mine)
		t = now
		come_back(mine, "%s, %.0f days away, at %.1f o'clock" % [doing, gap, hour])
	sim = mine
	t = then
	r.state = luck_then
	trying = false
	tried += 1


func come_back(was: Sim, when: String) -> void:
	when = "visit %d, %s" % [int(was.state.visit.number), when]
	var light := light_at(t)
	sim.by_night = light == "night"
	sim.by_dusk = light == "dusk"
	sim.resume(sim.state, t)
	for what in lost(was.state, sim.state):
		fault("lost: " + what, when)
	look_over(when)
	greeted(light, when)
	# And the visit can be played: whoever comes back can go somewhere, and home again.
	day_of(light, 9)
	sim.tick(t)
	look_over(when + ", after a visit")


## What was there and is gone. Being away costs nothing.
func lost(a: Dictionary, b: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var uids := func(list: Array) -> Array: return list.map(func(o: Dictionary) -> int: return int(o.uid))
	for part: String in ["items", "plants"]:
		var now: Array = uids.call(b.home[part])
		for o: Dictionary in a.home[part]:
			if int(o.uid) not in now:
				out.append("%s from the %s" % [o.id, part])
	for part: String in ["materials", "seeds", "gifts"]:
		for id: String in a.bag[part]:
			if int(b.bag[part].get(id, 0)) < int(a.bag[part][id]):
				out.append("some of the %s" % part)
	if b.bag.stored_items.size() < a.bag.stored_items.size() or b.bag.potted.size() < a.bag.potted.size():
		out.append("something packed away")
	for part: String in ["steps_seen", "secrets"]:
		for id: String in a[part]:
			if id not in b[part]:
				out.append("%s from %s" % [id, part])
	for id: String in a.bag.keepsakes:
		if id not in b.bag.keepsakes:
			out.append("keepsake " + id)
	for id: String in a.creatures:
		if not b.creatures.has(id) or a.creatures[id].step == "settled" and b.creatures[id].step != "settled":
			out.append("the %s that lived here" % id)
	for id: String in a.neighbours:
		for c: String in a.neighbours[id].told:
			if not b.neighbours[id].told.has(c):
				out.append("%s:%s" % [id, c])
	var older := Sim.new(content, 1)
	older.state = a
	var newer := Sim.new(content, 1)
	newer.state = b
	if newer.crabs.mine().size() < older.crabs.mine().size():
		out.append("a small crab")
	if Kin.mine(newer).size() < Kin.mine(older).size():
		out.append("one of the family")
	if not Young.egg(older).is_empty() and Young.egg(newer).is_empty() and Young.born(newer).size() == Young.born(older).size():
		out.append("an egg")
	for id: String in Favours.of(older).asked:
		if not Favours.of(newer).asked.has(id) and not Favours.of(newer).done.has(id):
			out.append("the favour " + id)
	var after := Tasks.all(newer, words).map(func(task: Dictionary) -> String: return task.id)
	for task: Dictionary in Tasks.open(older, words):
		if task.id not in after and not task.id.begins_with("see_") and not (task.id.begins_with("young_") and Young.born(newer).size() > Young.born(older).size()):
			out.append("In mind, " + task.id)
	return out


## What they are told and shown on coming home, and whether it is so.
func greeted(light: String, when: String) -> void:
	stand.sim = sim
	var said := known_play.reminder()
	var ideas := Guide.ideas(sim, t)
	var top: Array = ideas.slice(0, Guide.TOP).map(func(i: Dictionary) -> String: return i.id)
	if ideas.is_empty():
		fault("nothing to do", when)
	if sim.away_for >= KnownPlay.LONG and sim.seen("made"):
		if said == "":
			fault("no word on where they were", when)
		if "{" in said or "  " in said or ".." in said:
			fault("reads badly: " + said, when)
		var task := Known.unfinished(sim, words)
		if not task.is_empty() and Known.is_news(task):
			var id: String = task.id.trim_prefix("news_")
			if id not in seen_at(task.place, light):
				fault("sent to %s (%s), who isn't there: %s, %s" % [id, Named.ready(sim, id, t).get("id", "?"), task.place, light], when)
	for id: String in top:
		if not words.guide.has(id) and not id.begins_with("use_"):
			fault("no words for the idea " + id, when)
	if OS.has_environment("SHOW"):
		print("-- %s\n   he says: %s\n   note: %s\n   at %s%s, ice %s%s, tide %s" % [when, said, top, sim.state.crab.place, " walking to " + sim.bound_for() if sim.is_walking() else "",
			sim.state.berg.place, " asked" if sim.state.berg.asked else "", Tides.waiting(sim)])


func seen_at(place: String, light: String) -> Array:
	var stop: String = sim.state.crab.place
	if place != "home":
		sim.state.crab.place = content.landing_of(place)
	sim.ashore = place != "home"
	var out := about(place, light)
	sim.state.crab.place = stop
	sim.ashore = false
	return out


## As in months.gd, but an animal of the garden is only there while what it lives in stands there.
func about(place: String, light: String) -> Array:
	var out := super(place, light)
	if place == "home" and "norris" in out and here_count(sim, "burrow_box") == 0:
		out.erase("norris")
	return out
