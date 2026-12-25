class_name Nipper
extends Node
## The small blue crab who lives on the giant one, talks to the player, and always knows something worth doing.
## What is worth doing comes from core/guide.gd. This decides where he stands, when he speaks and what the top line says.
## How he holds himself, and what he gets up to by himself, is in play/nipper_life.gd.
## He speaks when things are calm, briefly, never in a box, and never holds the game up. Touch him for another idea.
##
## When he may speak without being touched. All of it is kept here, so whoever adds something new needn't count:
## - An idea: the first time ever that it comes up in a home. After that the line at the top says it. See SILENT too.
## - Something that has just happened: later(). If he has said enough for now it waits with the small news.
## - Small news, and how things are coming along: sometime(). Three dots stand over him, and he tells when he is touched.
## - Somebody who is getting nowhere: once for each idea in a visit, and after the first visits once ever. Else he only points.
## Nothing says a thing the player can see for themselves. nipper_talk_test.gd holds him to it.

const SPEED := 3.6
const BREATH := 5.0  ## Seconds after anybody else has spoken, at home, once someone knows the place.
const EARLY := 3  ## Visits before this one are the first, when more is new and he may say a little more.
const GAP := 14.0  ## Seconds between two things he says by himself, from the end of the one to the next.
const GAP_EARLY := 4.0
const GAP_IDEA := 30.0  ## The same before he explains an idea.
const GAP_IDEA_EARLY := 8.0
const MOST := 3  ## That many things by himself in WINDOW seconds, once the first visits are over.
const WINDOW := 240.0
const HELLO := 20.0 * 3600.0  ## Whoever was away for less than this is waved to, without a word.
const ROOM := 10.0  ## Seconds nobody has said anything before a caption nobody asked for.
const SMALL_NEWS := 18.0  ## Seconds nobody has said anything before small news from home.
const LEDGE := 0.3  ## Height differences above this are jumped.
const STAYS := 40.0  ## Seconds an idea keeps its place when something newer comes up.
const LEADS_TO := {"berg": "ice", "tide_home": "tide", "pool_home": "pool", "dunes_home": "dunes", "burrows_home": "burrows", "beds_back": "beds"}  ## An idea at home, and the same one on the beach.
const CAME_FOR := {"kin_stuff": "kin_find"}  ## The same, where the page In mind goes by the first name.
const PASSING := ["ride", "wait", "rest", "show", "extra", "lift"]  ## Nothing is lost when these make way at once.
const SKIPS := {"look": 14.0, "sky": 22.0, "wear": 26.0, "choose": 60.0}  ## Nice to try, but nobody has to. He moves on after this many seconds.
const TIME_TO_TRY := 12.0  ## Seconds of the first walk in that must be left for something new to be brought up,
const NEARLY_IN := 3.0  ## and that are left when looking round makes way for the beach.
const LOOK_IN := [26.0, 50.0]  ## Seconds without getting anywhere before he looks in on the player, each time. Then he lets them be.
const PATIENT := 2.0  ## That much longer once the first visits are over.
const STILL := 4.0  ## Seconds without a touch before he may turn the view.
const LOOK_IN_SOON := 16.0  ## The first time, when it is a matter of finding something.
const LONGER := 9.0  ## Seconds more each time after that. Somebody half watching the news doesn't want telling at every shell.
const AWAY := 90.0  ## Seconds without a touch after which nobody is watching, and he keeps quiet.
const SILENT := ["wait", "rest", "ride", "extra"]  ## Ideas with nothing to explain. He says them only when he is asked.
const HOW := 2  ## Times he explains each step of making and planting, ever.

var game: Node
var body: NipperModel
var life: NipperLife
var asleep: bool:  ## Fast asleep where he stands. A touch wakes him, and so does anything he has to say or do.
	get: return body.asleep
	set(on): life.sleep(on)
var idea := {}  ## What he is showing now.
var _all := []
var _since_bit := INF  ## Seconds since a bit more of a counted idea was done.
var _asked_where := []  ## At the seat or not, on a beach or not, when he last thought about it.
var _pick := 0  ## Which idea, once the player has asked for others.
var _picked_id := ""  ## The one they chose themselves, by its id. It keeps its place for as long as it can be done.
var _think := 0.0
var _calm := 0.0
var _since := 0.0  ## Seconds this idea has been the one.
var _told := 0
var _said_once := {}
var _greeting := ""  ## The last one, in the queue until there is a calm moment.
var _queue: Array[String] = []  ## Small things to say as soon as it is calm, before any idea.
var _only_at := {}  ## Those that are about something in sight, and where that was.
var _small_news: Array[String] = []
var news: Array[String] = []  ## What happened while the player was away, told first thing.
var _talking := 0.0
var _path: Array[Vector2i] = []
var _tile := Vector2i(1, 4)
var _move_in := 0.0
var _hop := 1.0
var _hop_from := Vector3.ZERO
var _hop_high := 0.7
var _rest := 0.0  ## Seconds of a small stop on the way.
var _time := 0.0
var _ride_line := 0
var _ride_in := 9.0
var _asks := 0  ## Touches on him one after the other.
var _own := []  ## When he last said something by himself, in seconds of play. The newest last.
var _own_ends := -INF
var _asked := false  ## This idea has already been explained by touching him.
var _asked_at := 0.0
var _step := ""  ## Which step of making or planting is being explained.
var _showing_how := ""  ## The words that go with it.
var _beckon := 0.0
var _watched := -1  ## The thing being made that he has already stepped back from.
var _still := 0.0  ## Seconds since the player last got anywhere.
var _so_far := 0  ## A fingerprint of everything the player can change, to tell when they have.
var _looked_in := 0  ## How often he has looked in since then.
var _pointed := 0  ## How often he has pointed out something to find in this visit.
var _calling := 0.0  ## Seconds left of waving the player over.
var _wanted := false  ## Something is going on that is more important than a habit of his. News in passing is not.
var _chosen := false  ## Picked from the cloth or a page just now.
var _wonders := false  ## He has just said that he doesn't know what to call the player.
var _hush := 0.0  ## Seconds since anyone said anything.
var _chatted := {}
var _visit := 0  ## The visit he has said hello for.
var _quiet := 0.0  ## Seconds to leave the player with something just finished.
var _last := ""  ## What he said last, so as not to say it twice running.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	body = CreatureModels.nipper(game.look)
	game.add_child(body)
	body.visible = false
	life = NipperLife.new(self)
	game.chores.finished.connect(func(kind: String, id: String) -> void:
		if kind == "build":  # Time to look at it, and to read how to turn it.
			_quiet = 3.5
			life.admire()
		elif kind == "sow":
			_name_plant(id))


## Lifts him out of a home that is about to be cleared.
func step_off() -> void:
	if body and body.get_parent() != game:
		body.reparent(game, false)
	_path.clear()


## A home has been opened or started again.
func begin() -> void:
	_queue.clear()
	_only_at.clear()
	_small_news.clear()
	_said_once.clear()
	_own.clear()
	_own_ends = -INF
	_pick = 0
	idea = {}
	_asked = false
	_told = 0
	_ride_line = 0
	_visit = 0
	_think = 0.0
	_calm = 0.0
	body.reparent(game.home, false)
	body.visible = game.sim.seen("nipper") or not game.sim.seen("water")
	_hop = 1.0
	body.flying = false
	life.stop()
	_place(_beside(Vector2i(3, 5)) if game.sim.seen("water") else Vector2i(2, 4))


func _place(tile: Vector2i) -> void:
	_tile = tile
	_path.clear()
	body.position = _middle(tile)


## Where he stands, or will in a moment.
func stands_at() -> Vector3:
	return body.get_parent().global_transform * _middle(_path[-1] if not _path.is_empty() else _tile) if body.get_parent() else Vector3.INF


func _middle(tile: Vector2i) -> Vector3:
	return game.shore.at(tile) if game.shore else game.home.tile_middle(tile)


func _open(tile: Vector2i) -> bool:
	return (game.shore.can_walk(tile) if game.shore else game.open_at_home(tile)) and tile != game.walker.tile and not _crablets().has(tile) and not game.crabs.tiles().has(tile) and not game.whereabouts.tiles().has(tile)


## Whether a wall stands between him and the tile this way.
func _is_walled(way: Vector2i) -> bool:
	return game.shore == null and not House.can_cross(game.here_sim(), _tile, way)


## Whether he is down on the ground, and not on somebody's hat, on the front seat or out of sight.
func _on_foot() -> bool:
	return body.visible and body.get_parent() != game.person and not game.travel.seated


## The tiles that are his, for the small crabs to keep off: where he stands and, if `ahead`, where he is going.
func tiles(ahead := true) -> Dictionary:
	if not _on_foot():
		return {}
	var out := {_tile: true}
	if ahead and not _path.is_empty():
		out[_path[0]] = true
		out[_path[-1]] = true
	return out


## Where he is and where his next step goes, in the space he walks about in. Nothing while he is not down there.
func place() -> Dictionary:
	if not _on_foot():
		return {}
	var goes := not _path.is_empty()
	return {"at": body.position if _hop >= 1.0 else _middle(_tile), "to": _middle(_path[0]) if goes else _middle(_tile), "moves": goes}


## Where the crablets are. They are small and he would tread on them.
func _crablets() -> Dictionary:
	if game.shore:
		if not game.shore.animals.has("crablets"):
			return {}
		var t: Vector2i = game.shore.spot("crablets")
		return {t: true, t + Vector2i(1, 0): true, t - Vector2i(1, 0): true}
	return game.home.crablet_tiles()


## Tiles he goes round.
func _busy_tiles() -> Dictionary:
	return game.walker.way_ahead().merged(_crablets()).merged(game.crabs.tiles()).merged(game.tides.pelican_tile()).merged(game.whereabouts.tiles())


## Climbs into view for the first time, up the ladder.
func arrive() -> void:
	_tile = _beside(Vector2i(4, 5))
	_hop_from = game.home.to_global(Home.LADDER + Vector3(0, -0.6, 0.9))
	_hop = 0.0
	body.wave(2.0)
	life.glad()


## Whether a touch is on him rather than on something beside him.
func touched_by(at: Vector2, thing := {}) -> bool:
	if not body.visible or body.get_parent() == game.person:
		return false
	var gap: float = game.screen_gap(head(), at)
	if not thing.is_empty() and game.home.things.has(int(thing.uid)):
		if game.screen_gap(game.home.things[int(thing.uid)].global_position + Vector3(0, 0.3, 0), at) < gap or game.hands.hides(head()):
			return false
	return gap < 30.0


func is_talking() -> bool:
	return _talking > 0.0


func head() -> Vector3:
	return body.global_transform * Vector3(0, 0.4, 0)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	_talking -= dt
	_quiet -= dt
	if not body.visible:
		return
	_stand(dt)
	life.step(dt)
	var asleep: bool = game.mode in [game.Mode.WAKING, game.Mode.NAMING]
	if asleep:
		game.hud.set_goal("")
		game.hud.cog_wants = 0.0
		return
	if game.quiet.hushes():  # Someone is sitting quietly, or busy with something small. He keeps them company.
		_calm = 0.0
		_still = 0.0
		return
	_think -= dt
	if _think <= 0.0:
		_think = 0.4
		_rethink()
	_since += dt
	_since_bit += dt
	var doing: bool = game.hud.cloth.open or game.hud.note.open or game.build.on or game.hands.busy() or game.travel.busy or game.chores.busy() or game.crabs.busy() or _quiet > 0.0 \
			or game.mode in [game.Mode.MOVING, game.Mode.LOOKING] or game._whale_t >= 0.0 or game.person.action in ["water", "pick", "dig"]
	_wanted = doing or not _queue.is_empty()
	var busy: bool = doing or _worth_watching() or game.hud.toast_text() != "" or game.hud.is_open() or game.arrivals.is_showing()
	_calm = 0.0 if busy else _calm + dt
	_hush = 0.0 if game.hud.toast_text() != "" else _hush + dt
	_calling -= dt
	if _calling > 0.0 and fmod(_calling, 1.5) < dt:
		body.wave(1.2)
		_hop_up()
	if not busy and game.travel.untouched < AWAY:
		_still += dt
		_look_in()
	_talk(dt)
	_coach(dt)
	if SKIPS.has(idea.get("id", "")) and _since > SKIPS[idea.id] and not busy and not (idea.id == "look" and game.coming_in_for() > NEARLY_IN):
		game.sim.mark_seen({"look": "turned", "sky": "sky", "wear": "dressed", "choose": "hopes"}[idea.id])


## Something out there is better than anything he has to say, so he watches it too: dolphins, a sky full of jellyfish,
## lights in the caves, or the seal while someone sits by it.
func is_watching() -> bool:
	return _worth_watching()


func _worth_watching() -> bool:
	return game.tides.is_showing() or game.stories.is_showing() \
			or game.chill.on_ice() and game.person.action == "floor" and game.walker.tile == Iceberg.BESIDE_SEAL


func _key(of: Dictionary) -> String:
	return "%s %s %s" % [of.get("id", ""), of.get("uid", -1), of.get("words", {}).get("thing", of.get("words", {}).get("place", ""))]


func _rethink() -> void:
	var sim: Sim = game.sim
	_all = Guide.ideas(sim, game.clock.now())
	if not _was_told(""):  # A home from before he kept count has heard of what there is to do in it now.
		knows("")
		if int(sim.state.visit.number) >= EARLY:
			for each: Dictionary in _all:
				knows(_name_of(each))
	if game.is_coming_in():  # The first walk in to Long Sand. There is no beach to go down to yet.
		var time: bool = game.coming_in_for() > TIME_TO_TRY or idea.get("id", "") == "wear"  # Nothing is begun that the beach would cut short.
		_all = _all.filter(func(i: Dictionary) -> bool: return i.id in ["look", "pick", "water", "pick_some", "water_some", "rest"] or i.id == "wear" and time)
	if game.shore and game.crabs.waiting_tile().x <= -90:  # Whoever waits at this beach keeps away while the one from the iceberg is here.
		_all = _all.filter(func(i: Dictionary) -> bool: return i.id != "shell")
	if game.travel.seated:  # Up here, where to go comes first, unless it has just brought them somewhere new.
		var about_going := func(i: Dictionary) -> bool: return i.id in ["new_beach", "ride", "travel", "see", "see_again"] or i.id == "give" and idea.get("id", "") == "give"  # They came up to give it something.
		_all = _all.filter(about_going) + _all.filter(func(i: Dictionary) -> bool: return not about_going.call(i))
	_stay_with_it()
	var top: Dictionary = _all[0]
	_notice_progress()
	_greet()
	# Something new to do takes over from whatever he was asked about.
	var at: int = _all.map(_key).find(_key(idea))
	if _chosen:  # It may stand elsewhere among them than when it was picked.
		_pick = maxi(at, 0)
		_chosen = false
	elif at != _pick or _pick >= _all.size():
		_pick = 0
	var now: Dictionary = _all[_pick] if _pick > 0 else top
	if game.travel.seated and now.id in ["travel", "see", "see_again"]:
		now = now.duplicate()
		now.id = "show"
	if _key(now) != _key(idea):
		if not idea.is_empty() and _pick == 0:
			if _is_done(idea):
				game.hud.warm_goal(_goal_line(idea, int(idea.need)))
			_praise(idea.id)
		_since = 0.0
		_since_bit = INF
		_told = 0
		_move_in = 0.0
		_asked = false
	idea = now
	show_line()
	game.hud.cog_wants = float(idea.id == "sky" and game.ideas_on)


## The line at the top, unless what it would say has still to arrive (play/arrivals.gd).
func show_line() -> void:
	var held: bool = game.arrivals.holds(idea, _key(idea))
	game.hud.set_goal(_goal_line(idea, int(idea.have)) if game.ideas_on and not held else "", _row(idea))
	game.hud.note.cue = _cue() if not game.sim.seen("went") else ""


func key_now() -> String:
	return _key(idea)


func row_of(of: Dictionary) -> Dictionary:
	return _row(of)


## Seconds in which nothing has been going on.
func calm_for() -> float:
	return _calm


## Something new to do comes from him, so he is seen to have noticed it.
func points_out() -> void:
	_hop_up()
	body.wave(1.2)


## An idea as the note at the top left shows it.
func _row(of: Dictionary) -> Dictionary:
	var text := _fill(game.words.guide[of.id].goal, of)
	return {"key": _key(of), "text": text, "names": Names.spans(text, _names_in(of)), "kind": IdeaKinds.of(of), "have": int(of.have), "need": int(of.need), "from": _from(of)}


## Where an idea that somebody brought up belongs, for the small words over it: who asked and where they are, or where an
## animal was met. "" for any other.
func _from(of: Dictionary) -> String:
	var said: Dictionary = game.words.mind
	if of.id in ["hope_favour", "hope_tell"]:
		var f := Hopes.favour(game.sim, Hopes.id_of(game.sim.state.hope))
		if not f.is_empty() and f.place != "":
			return said["for"].format({"who": Folk.name_of(f.who, game.sim).get_slice(",", 0), "place": game.content.place_in(f.place)})
	if Guide.MET_AT.has(of.id) and game.sim.been_to(Guide.MET_AT[of.id]):
		return said.from.format({"place": game.content.place_in(Guide.MET_AT[of.id])})
	return ""


## The key of the first of these ideas that there is just now, for choose(), or "".
func key_of(ids: Array) -> String:
	for of: Dictionary in _all:
		if of.id in ids:
			return _key(of)
	return ""


## What he is showing now, and then whatever else there is to do. Only the first few of these are ever shown.
func rows() -> Array:
	var out := [_row(idea)]
	for other: Dictionary in _all:
		var row := _row(other)
		if row.text != "" and out.all(func(r: Dictionary) -> bool: return r.text != row.text):
			out.append(row)
	return out


## Touched at the top, or picked from the tray. He shows that one, as if he had been asked about it, and the player sets off
## there. By now it may have been done.
func choose(key: String) -> void:
	var at := _all.find_custom(func(i: Dictionary) -> bool: return _key(i) == key)
	if key != _key(idea):
		if at < 0:
			return
		_pick = at
		_chosen = true
		idea = _all[at]
		_since = 0.0
		_picked_id = idea.id
	if idea.id == "sky":  # That is where the four of them are.
		game.open_settings()
		return
	_asked = false
	game.arrivals.know(idea)
	ask(true, true)


## Something newer may matter more, but not in the middle of what he just asked for. That stays first while it can still
## be done, for a while after he brought it up and after each bit of it that gets done.
func _stay_with_it() -> void:
	var where := [game.travel.seated, game.sim.ashore]
	var same: bool = where == _asked_where
	_asked_where = where
	var here: String = LEADS_TO.get(idea.get("id", ""), CAME_FOR.get(idea.get("id", ""), ""))
	if not same and game.sim.ashore and here != "":  # What they came down here for.
		var found: int = _all.find_custom(func(i: Dictionary) -> bool: return i.id == here)
		if found >= 0 and _picked_id == idea.id:
			_picked_id = here
		if found > 0:
			_all.push_front(_all.pop_at(found))
	if not same and game.sim.ashore:
		var meant: int = _all.map(_key).find(game.hopes.came_for())
		if meant > 0:
			_all.push_front(_all.pop_at(meant))
	if _all[0].id == "line_new" or not same or _pick > 0 or idea.is_empty() or idea.id in PASSING or SKIPS.has(idea.id):
		return
	var at: int = _all.map(_key).find(_key(idea))
	if at > 0 and int(_all[at].have) > int(idea.have):
		_since_bit = 0.0
	if at > 0 and (minf(_since, _since_bit) < STAYS or _picked_id == idea.id):
		_all.push_front(_all.pop_at(at))


func _goal_line(what: Dictionary, have: int) -> String:
	var text := _fill(game.words.guide[what.id].goal, what)
	return text + "  %d of %d" % [have, what.need] if int(what.need) > 0 else text


## While the giant crab is what is meant, its name shows over its eyes, so nobody mistakes which crab that is.
func points_at_crab() -> bool:
	if not game.ideas_on or game.mode not in [game.Mode.HOME, game.Mode.SHORE] or game.hands.busy():
		return false
	return idea.get("id", "") in ["give", "travel"] or idea.get("id", "") in ["back", "bare_up"] or (idea.get("id", "") in ["climb", "bare"] and int(game.sim.state.visit.number) < 3)


func _fill(text: String, about: Dictionary) -> String:
	var gaps := {"have": about.get("have", 0), "need": about.get("need", 0)}
	gaps.merge(about.get("words", {}), true)
	if about.get("at", "") == "pickup":  # Without a beach they are on the way up, and it still has to be a word.
		gaps.found = game.words.nipper.kinds.get((_nearest_spot(about) if game.shore else str(about.get("kind", ""))).get_slice(":", 0), game.words.nipper.kinds.driftwood)
	gaps.crab = game.crab_name()
	gaps.Crab = game.sentence_name()
	gaps.you = Friends.me(game.sim)
	for end: String in [". ", "? ", "! "]:
		text = text.replace(end + "{crab}", end + "{Crab}")
	if about.get("id", "") == "ride":
		gaps.left = _ride_left()
	var out := text.format(gaps)
	return out.left(1).to_upper() + out.substr(1)


## The plants, things and animals that what he says about an idea may name: what is written, to its id.
func _names_in(about: Dictionary) -> Dictionary:
	var out: Dictionary = about.get("names", {}).merged(game.words.guide.get(about.get("id", ""), {}).get("names", {}))
	if about.get("at", "") == "pickup" and game.shore:
		var kind := _nearest_spot(about)
		out[Names.LYING[kind.get_slice(":", 0)]] = kind.trim_prefix("seed:")
	return out


## How much of a walk is left, the way someone would say it.
func _ride_left() -> String:
	var sim: Sim = game.sim
	var minutes := ceili(sim.walk_left(game.clock.now()) / 60.0 - 0.25)
	return "nearly there" if minutes < 1 else (["a minute", "two minutes", "three minutes", "four minutes", "five minutes", "six minutes", "seven minutes"][mini(minutes, 7) - 1] + " or so")


## Whether an idea went because it was done, and not because the player walked off or he moved on by himself.
func _is_done(what: Dictionary) -> bool:
	if what.id in PASSING or _since > SKIPS.get(what.id, INF) or _all.any(func(i: Dictionary) -> bool: return _key(i) == _key(what)):
		return false
	var ashore: bool = game.shore != null
	return ashore if what.at == "beach" or is_ashore(what.at) else not ashore


## Something larger than the next small thing has been reached. The line at the top warms, three notes go up, and he
## says so once it is calm. The one place for this, so that it always looks and sounds the same.
func well_done(words := "") -> void:
	game.hud.warm_goal()
	var notes := create_tween()
	for step: int in [0, 4, 7]:
		notes.tween_callback(func() -> void: game.sound.effect("note", pow(2.0, step / 12.0), 0.5))
		notes.tween_interval(0.13)
	_hop_up()
	life.glad()
	if words != "":
		_queue.append(words)


## What has just been planted, and when it is worth another look.
func _name_plant(id: String) -> void:
	var sim: Sim = game.sim
	var when := ""
	for plant: Dictionary in sim.state.home.plants:
		if plant.id == id and plant.stage_ready_utc != null:
			when = Guide.in_words((plant.stage_ready_utc - game.clock.now()) / 3600.0, game.clock.local_hour())
	if when == "":
		return
	var lines: Array = game.words.steps.planted
	var again: bool = sim.seen("how_planted")
	game.hud.say((lines[1 if again else 0] as String).format({"thing": sim.content.name_of(id), "when": when}), 3.0 if again else 5.0)
	sim.mark_seen("how_planted")


## A word when something has been done for the first time.
func _praise(done: String) -> void:
	var sim: Sim = game.sim
	if done == "make" and sim.seen("made"):
		_queue.append(game.words.nipper.made)
	elif done == "give" and int(sim.state.crab.gifts) > 0:
		_queue.append(game.words.nipper.thanks)


# --- Speaking ---------------------------------------------------------------------------------------------------------


## `aloud` is for the few things that may be said while somebody rests. When he has just been touched his words stand over him,
## where the player is looking. The view stays, because he is mostly talking about something else that is to be seen.
func say(text: String, seconds := 0.0, aloud := false, over_him := false) -> void:
	if text == "":
		return
	var line := _fill(text, idea)
	_last = line
	var held := seconds if seconds > 0.0 else 2.8 + line.length() * 0.05
	game.hud.say(line, held, "Nipper", aloud, Names.spans(line, _names_in(idea)), _head_on_screen if over_him else Callable())
	if game.hud.hushed and not aloud:
		return
	_talking = minf(held, 0.5 + line.length() * 0.035)
	life.speak(_talking)
	game.sound.play("chirp")


func _head_on_screen() -> Vector2:
	var at: Vector3 = body.global_transform * Vector3(0, 0.75, 0)
	if not body.is_visible_in_tree() or game.view.is_position_behind(at):
		return Vector2.INF
	var on: Vector2 = game.view.unproject_position(at)
	return on if game.get_viewport().get_visible_rect().grow(-8.0).has_point(on) else Vector2.INF


func later(text: String) -> void:
	_queue.append(text)


## The same for something that is over there: not said any more once the player has gone up or down in the meantime. With
## `place`, nor once they have walked on from there.
func later_here(text: String, place := "") -> void:
	if text not in _queue:  # It is dropped by its words, so it must not wait there twice.
		_queue.append(text)
	_only_at[text] = [game.shore, place]


func _drop_what_is_past() -> void:
	for text: String in _only_at.keys():
		if text not in _queue:
			_only_at.erase(text)
		elif game.shore != _only_at[text][0] or _only_at[text][1] not in ["", game.sim.here()]:
			_queue.erase(text)
			_only_at.erase(text)


func has_something_to_say() -> bool:
	return not _queue.is_empty()


## For what can wait, such as small news from home. He never says it by himself: three dots over him say that there is
## something, and a touch on him brings it.
func sometime(text: String) -> void:
	if text not in _small_news:
		_small_news.append(text)


## Whether he has small news for whoever touches him. It is all about home, so he keeps it for there.
func has_news() -> bool:
	return not _small_news.is_empty() and game.shore == null and body.visible and body.get_parent() == game.home and not game.travel.seated


## What he counts an idea as, once he has explained it. What others ask for is a new one each time.
func _name_of(of: Dictionary) -> String:
	return of.id + (" " + Hopes.id_of(game.sim.state.hope) if of.id == "hope_favour" else "")


func _was_told(name: String) -> bool:
	return game.sim.state.get("sayings", {}).has("told " + name)


## The player has heard of this now, from him or in what somebody else said, so he won't explain it unasked again.
func knows(name: String) -> void:
	if not _was_told(name):
		game.sim.state.get_or_add("sayings", {})["told " + name] = 1
		game.sim.dirty = true


func _is_early() -> bool:
	return int(game.sim.state.visit.number) < EARLY


## Whether he has said enough by himself for now.
func _has_said_enough() -> bool:
	return not _is_early() and _own.size() >= MOST and _time - float(_own[-MOST]) < WINDOW


## Says something nobody asked for. The one way to do so from in here, so that it is counted.
func _say_unasked(text: String) -> void:
	say(text)
	_own.append(_time)
	_own = _own.slice(-MOST)
	_own_ends = _time + _talking


## Nobody has said anything for a while, so something small may show itself.
func has_been_quiet() -> bool:
	return _hush > SMALL_NEWS


## Whether captions that come by themselves, such as for an animal nobody has met, have room. Touches are always answered.
func leaves_room() -> bool:
	return _hush > ROOM and (int(game.sim.state.visit.number) > 1 or game.sim.seen("met_crab"))


## Walks through making and planting the first time, one step as each is reached.
func _coach(dt: float) -> void:
	var sim: Sim = game.sim
	_beckon -= dt
	# How to get home, told once while there is still plenty to do, so that it is known before it is wanted.
	if game.mode == game.Mode.SHORE and sim.walked_in == "" and idea.get("id", "") == "gather" and int(idea.have) >= 2 and _queue.is_empty() and not sim.seen("way_back"):
		sim.mark_seen("way_back")
		if int(sim.state.visit.number) < 3:
			later(game.words.nipper.way_back.format({"crab": game.sentence_name()}))
			knows("climb")
	var first: bool = not sim.seen("made") or not sim.seen("planted")
	if game.ideas_on and idea.get("at", "") == "satchel" and _beckon <= 0.0 and game.hud.satchel_shown() and not game.hands.busy():
		_beckon = 2.6
		game.hud.bump()
	if game.ideas_on and idea.get("at", "") == "build" and _beckon <= 0.0:
		_beckon = 2.6
		game.build.bump()
	var step := ""
	if first and game.ideas_on and not game.shore:
		if game.hud.cloth.open and game.satchel.mode in ["", "making"] and idea.get("id", "") in ["make", "plant", "unpack"]:
			step = "plant_open" if idea.id == "plant" else "make_open"
		elif game.hands.busy() and game.hands.carrying.how in ["made", "seed", "potted", "stored"]:
			step = "carry"
	if game.ideas_on and not sim.seen("helped") and not sim.seen("built") and not _making().is_empty():
		step = "help"
	if step != _step:
		if _step in ["carry", "help"] and game.hud.toast_text() == _showing_how:  # Never what has been said since.
			game.hud.hush()
		_step = step
		if step != "" and not sim.seen("how_%s_%d" % [step, HOW]):
			sim.mark_seen("how_%s_%d" % [step, 2 if sim.seen("how_%s_1" % step) else 1])
			_showing_how = _fill(game.words.steps[step], idea)
			game.hud.say(_showing_how, 12.0, "Nipper")


func _talk(dt: float) -> void:
	# Somebody left between the first watering and the naming, or while the names were on the screen.
	if game.sim.state.crab.name == "" and _calm >= 0.9 and game.mode == game.Mode.HOME and game.travel.untouched > 0.7:
		game.ask_name(later.bind(game.words.nipper.named), game.words.nipper.met_unnamed)
		return
	if _may_ask_you():
		game.sim.mark_seen("asked_you")
		_wonders = true
		_say_unasked(game.words.nipper.you_hint)
		return
	if not game.ideas_on and _queue.is_empty():
		return
	if game.sim.is_walking() and int(game.sim.state.crab.walks) == 0:
		_first_ride(dt)
	if _calm < 0.9:
		return
	_drop_what_is_past()
	if not _queue.is_empty():
		if _has_said_enough():
			_keep_for_later()
		elif _time - _own_ends > (GAP_EARLY if _is_early() else GAP) and (_hush > BREATH or game.shore or _is_early()):
			_say_unasked(_queue.pop_front())
		return
	if _told > 0 or not game.ideas_on or idea.is_empty():
		return
	if idea.id in SILENT or _was_told(_name_of(idea)):  # The line at the top is enough. He goes and stands by it.
		_told = 1
		life.show_place()
		return
	if game.travel.untouched < 1.2 or _has_said_enough() or _time - _own_ends < (GAP_IDEA_EARLY if _is_early() else GAP_IDEA):
		return
	if game.travel.seated and not _from_seat(idea):  # First, how to get up.
		if not _was_told("stand"):
			knows("stand")
			_say_unasked(game.words.steps.stand)
		return
	_told = 1
	knows(_name_of(idea))
	life.show_place()
	_say_unasked(_fill(_from_here(game.words.guide[idea.id].say), idea))
	# The view comes round to it by itself. On a first visit it does so for the shell and the ring too.
	if idea.id == "ashore" or (int(game.sim.state.visit.number) < 2 and idea.get("at", "") in ["shell", "secret", "line"]):
		show_it()


## "By me" is no help from somebody behind the camera.
func _from_here(words: String) -> String:
	return game.words.nipper.far_off if game.shore and idea.get("at", "") == "pickup" and _head_on_screen() == Vector2.INF else words


## What there is no room for now. What is about something in sight is dropped, because it would make no sense by then.
func _keep_for_later() -> void:
	for text: String in _queue:
		if not _only_at.has(text):
			sometime(text)
	_queue.clear()
	_only_at.clear()


# --- Looking in on the player ---------------------------------------------------------------------------------------


## Picking up, placing, moving, planting, giving, travelling: any of it means they are getting on fine.
func _notice_progress() -> void:
	var s: Dictionary = game.sim.state
	var now := hash([s.bag, s.home.items, s.home.plants.size(), s.places, s.steps_seen, s.crab.gifts, s.crab.next_place, s.crab.place,
		s.choices, s.secrets, game.sim.ashore, _key(_all[0])])
	if now != _so_far:
		_so_far = now
		_still = 0.0
		_looked_in = 0
		_calling = 0.0


## Someone who has not got anywhere for a while gets a hand: with what they were doing, shown to them, and on the first
## visits then with something else to do instead. He counts from the last thing they managed, however much they touch. Once
## he has said how, he only goes there and waves.
func _look_in() -> void:
	if not game.ideas_on or idea.is_empty() or _looked_in >= LOOK_IN.size() or idea.id in SILENT or idea.id == "show":
		return
	var patience: float = LOOK_IN[_looked_in]
	if _looked_in == 0 and is_ashore(idea.get("at", "")) and idea.at not in ["shell", "berg", "tide"]:
		patience = minf(LOOK_IN_SOON + LONGER * _pointed, LOOK_IN[-1])
	if not _is_early():
		patience *= PATIENT
	if _still < patience or _calm < 0.9 or not _queue.is_empty() or _told == 0:
		return
	_still = 0.0
	_looked_in += 1
	_pointed += int(is_ashore(idea.get("at", "")))
	var before := ""
	if _looked_in == 2 and _is_early() and not game.shore and not game.travel.seated:
		var other := _all.find_custom(func(i: Dictionary) -> bool: return i.id not in SILENT and i.id != "look" and _key(i) != _key(idea))
		if other >= 0:
			_pick = other
			idea = _all[other]
			_since = 0.0
			_rethink()
			_told = 1
			before = game.words.nipper.or_else
	_move_in = 0.0
	life.show_place()
	_calling = 6.0
	var helped := "stuck " + _name_of(idea)
	if not _said_once.has(helped) and (_is_early() or not _was_told(helped)) and not _has_said_enough():
		_said_once[helped] = true
		var lines: Dictionary = game.words.guide[idea.id]
		var fresh := before != "" and not _was_told(_name_of(idea))
		knows(helped)
		knows(_name_of(idea))
		_say_unasked((before + _fill(_from_here(lines.say if fresh else lines.get("stuck", lines.say)), idea) + _where_from()).strip_edges())
	if idea.get("at", "") == "satchel":
		game.hud.bump()
	elif idea.get("at", "") == "build":
		game.build.bump()
	# The view comes round once for each idea, and never under somebody who is looking about. He has said where it is.
	if game.travel.untouched > STILL and not _said_once.has("shown " + _key(idea)):
		_said_once["shown " + _key(idea)] = true
		show_it()


## Whether an idea is for someone sitting between the crab's eyes.
static func _from_seat(what: Dictionary) -> bool:
	return what.get("id", "") in ["travel", "see", "see_again", "show", "ride", "give", "wait", "rest"] or what.get("at", "") == "beach"


## Whether what he is talking about can already be seen.
func _in_view() -> bool:
	if idea.get("at", "") in ["thing", "line"]:
		return game.shore != null or game.travel.seated or not _is_hidden(_goal_tile(), game.home.to_local(game.view.global_position))
	if not is_ashore(idea.get("at", "")) and idea.get("at", "") not in ["beach", "crab", "hook", "cup", "doorstep"]:
		return true
	if idea.at in ["beach", "crab", "hook", "cup", "doorstep"]:
		return false
	var at: Vector3 = body.get_parent().global_transform * _middle(_goal_tile())
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	var by: Vector3 = game.person.global_position + Vector3(0, 0.8, 0)
	if game.view.global_position.distance_to(at) > game.view.global_position.distance_to(by) and game.screen_gap(by, game.view.unproject_position(at + Vector3(0, 0.2, 0))) < 40.0:
		return false  # The player is in front of it.
	if game.shore and game.shore.berg and Iceberg.hides(game.shore.to_local(at + Vector3(0, 0.4, 0)), game.shore.to_local(game.view.global_position)):
		return false
	if game.shore and (game.shore.hides(at + Vector3(0, 0.15, 0), game.view.global_position) or game.is_behind_us(at, game.view.global_position)):
		return false
	return not game.view.is_position_behind(at) and Rect2(30, 90, size.x - 60, size.y - 330).has_point(game.view.unproject_position(at))


## Whether something tall in the garden, or the player, stands between the camera and this tile.
func _is_hidden(tile: Vector2i, eye: Vector3) -> bool:
	var from: Vector3 = _middle(tile) + Vector3(0, 0.3, 0)
	var way := (eye - from).normalized()
	var inside: Dictionary = game.sim.item_at(tile)  # Nothing hides itself.
	for i in range(1, 16):
		var p := from + way * i * 0.4
		if p.y - _middle(tile).y > 2.6:
			break
		var t := tile + Vector2i(roundi(p.x - from.x), roundi(p.z - from.z))
		if t == game.walker.tile and t != tile and p.y - from.y < 1.4:
			return true
		var item: Dictionary = game.sim.item_at(t)
		if item.get("id", "") in ["tarp_shelter", "hut", "cottage", "arbour"] and (inside.is_empty() or item.uid != inside.uid):
			return true
	return false


## Back after some hours: what they did last time, and then what they were in the middle of.
func _greet() -> void:
	var sim: Sim = game.sim
	var visit: Dictionary = sim.state.visit
	if _visit == int(visit.number) and news.is_empty():
		return
	_visit = int(visit.number)
	_chatted.clear()
	_pointed = 0
	_hush = 0.0
	if not news.is_empty() and sim.seen("nipper"):  # Instead of what they did last time.
		life.glad()
		_hello(_by_name(Sayings.next(sim, "news", game.words.nipper.news.hello)), news[0])
		_small_news.append_array(news.slice(1))
		news.clear()
		_said_once.clear()
		_told = 0
		_remind()
		return
	if _visit < 2 or not game.ideas_on or not sim.seen("nipper") or game.clock.now() - visit.started_utc > 120.0:
		return
	_said_once.clear()
	_told = 0
	life.glad()
	if sim.away_for < HELLO:  # They were here not long ago.
		body.wave(2.0)
		return
	var did := Guide.last_time(sim)
	var how := "both" if did.made != "" and did.planted != "" else ("made" if did.made != "" else ("planted" if did.planted != "" else "neither"))
	var names := {}
	for what: String in did:
		if did[what] != "":
			names[what] = sim.content.name_of(did[what]).to_lower()
			names["some_" + what] = sim.content.some_of(did[what])
	names.you = Friends.me(sim)
	_hello(_by_name(Sayings.next(sim, "back " + how, game.words.nipper.back[how])).format(names))  # The crab may get its name before he says it.
	_remind()


## After some days away he also says where they are and what they were in the middle of, once, and then leaves it at that.
func _remind() -> void:
	var where: String = game.known.reminder()
	if where != "":
		_queue.append(where)
	var names: String = game.known.names()
	if names != "":
		_small_news.append(names)


## He says hello before anything else. Whatever was waiting to be said comes later, a little at a time, without the hello
## that nobody had time for.
func _hello(text: String, more := "") -> void:
	var waiting := (_queue + _small_news).map(func(l: String) -> String: return l.trim_prefix(_greeting)).filter(func(l: String) -> bool: return l != "")
	_small_news.assign(waiting)
	_greeting = text
	_queue = [text + more]
	_own.clear()  # A new visit, and hello doesn't wait its turn.
	_own_ends = -INF
	_hush = BREATH + 0.1


## He says once that he doesn't know what to call the player, when the first things to do are done. A touch on him then asks.
## Nothing opens by itself, because an open page holds up everything else. After that it is in Settings.
func _may_ask_you() -> bool:
	var sim: Sim = game.sim
	return not sim.seen("asked_you") and Friends.me(sim) == "" and sim.seen("nipper") and sim.seen("made") and sim.seen("planted") and _calm >= 0.9 \
			and _queue.is_empty() and _hush > ROOM and game.mode == game.Mode.HOME and game.shore == null and game.travel.untouched > 1.2 and not game.hud.is_open()


## With the player's name in it, once they have said it.
func _by_name(text: String) -> String:
	if Friends.me(game.sim) != "":
		for plain: String in game.words.nipper.by_name:
			text = text.replace(plain, game.words.nipper.by_name[plain])
	return text


## Something about how things are coming along, or what to look forward to, that he hasn't said in this visit. For whoever
## keeps touching him.
func _small_talk() -> String:
	if game.shore:
		return ""
	for c: Dictionary in Guide.chat(game.sim, game.clock.now()):
		if not _chatted.has(c.id) and c.id != idea.get("id", ""):
			_chatted[c.id] = true
			return _fill(game.words.nipper.chat[c.id], c)
	return ""


## The first journey: a few lines to pass the time, and something large going over.
func _first_ride(dt: float) -> void:
	var sim: Sim = game.sim
	if sim.walk_progress(game.clock.now()) > 0.30 and not sim.seen("shadow"):
		sim.mark_seen("shadow")
		game.pass_shadow()
		_queue.append(" ".join(game.words.nipper.shadow))
		_ride_in = 30.0
	_ride_in -= dt
	if _ride_in <= 0.0 and _ride_line < game.words.nipper.ride.size():
		_ride_in = 45.0
		_queue.append(game.words.nipper.ride[_ride_line])
		_ride_line += 1


## Touched while he waits by something a few steps off. That means "I'm coming", not "something else".
func lead() -> bool:
	if game.shore == null or not game.ideas_on or not is_ashore(idea.get("at", "")) or Vector2(game.walker.tile - _tile).length() < 3.5:
		return false
	_hop_up()
	game.sound.play("chirp")
	game.walker.go([_goal_tile() if not _path.is_empty() else _tile] as Array[Vector2i], true, func() -> void:
		if game.shore and is_ashore(idea.get("at", "")):  # So that neither of us hides it.
			game.turn_towards(body.get_parent().global_transform * _middle(_goal_tile()), 0.6))
	return true


## Touched. He says what he is thinking of, and touched again, something else. A touch on the line at the top that is
## about the satchel also opens it there, and one about somewhere to be goes there: over the ground, down to the beach, up
## again, or along the coast. Any touch elsewhere on the way means something else, as on every walk.
func ask(line := false, chosen := false) -> void:
	if _wonders and Friends.me(game.sim) == "" and not line and game.mode == game.Mode.HOME and game.shore == null:
		_wonders = false
		game.hud.hush()
		game.ask_you(game.words.nipper.you)
		return
	_think = 0.0
	if _all.is_empty():
		return
	if line and game.mode == game.Mode.SHORE and idea.get("at", "") == "crab" and (_pick == 0 or chosen):  # It may be round the corner of a cave.
		game.ashore.go_up()
		return
	if line and _go_far():
		return
	if not line and has_news():
		_hop_up()
		game.hud.hush()
		say(_small_news.pop_front(), 0.0, false, true)
		return
	if game.travel.seated and not _from_seat(idea):  # It is up in the garden or down on the beach.
		game.travel.leave()
	_asks = _asks + 1 if _asked and not line and _time - _asked_at < 15.0 else 0
	if _asks % 3 == 2:  # In between his ideas.
		var talk := _small_talk()
		if talk != "":
			_asked_at = _time
			_hop_up()
			game.hud.hush()
			say(talk, 0.0, false, true)
			return
	if _asked and _time - _asked_at < 15.0:  # Much later, it means "where was that again?".
		_pick = (_pick + 1) % _all.size()
		idea = _all[_pick]
		_since = 0.0
	_move_in = 0.0
	_rethink()
	_asked = true
	_asked_at = _time
	game.arrivals.know(idea)
	_told = 1
	var knew := _was_told(_name_of(idea))
	knows(_name_of(idea))
	_hop_up()
	game.hud.hush()
	var opened := false
	if line and game.mode == game.Mode.HOME and not game.hands.busy() and game.hud.satchel_shown():
		if idea.id == "choose":  # Straight to what there is to choose from.
			game.hopes.open_page(true)
			return
		elif idea.id == "book":
			game.satchel.open_shelf("book")
			return
		elif idea.at == "satchel" or idea.id == "give":
			game.satchel.open("", idea.get("show", ""))
			opened = true
		elif idea.at == "line":
			game.residents.talk_next()
			return
		elif idea.at == "build":
			game.build.open()
			opened = true
			if idea.id == "room" and game.build.on:
				game.build.show_tab(1)
		elif idea.id in ["see", "see_again", "travel"] and not game.travel.seated and not game.is_coming_in():  # The eyes may be out of sight.
			if idea.has("to") and not game.crab_is_moving():
				game.travel.go_and_show(idea.to)
			else:
				game.travel.go()
			opened = true
	var goes := line and _walk_there()
	life.show_place()
	if goes and knew or opened and knew:  # What the touch did can be seen.
		game.sound.play("chirp")
		return
	var lines: Dictionary = game.words.guide[idea.id]
	var beside := line and not goes and is_ashore(idea.at)  # They are there already, so it is time to say how.
	var words: String = lines.stuck if (beside or _fill(lines.say, idea) == _last) and lines.has("stuck") else Sayings.next(game.sim, "guide " + idea.id, lines.say)
	if not line:
		words = _from_here(words)
	say(game.pastimes.suggest(words) if idea.id in ["rest", "wait"] else words + _where_from(), 0.0, false, not line)
	if not goes:
		show_it()


# --- Going there ------------------------------------------------------------------------------------------------------


const AT_HOME := ["thing", "kin", "tile", "hook", "cup", "doorstep"]  ## What can be walked up to in the garden.
const WAYS_ON := ["path", "spot:way_in", "spot:way_on", "spot:burrow_door"]  ## Ways to a place further in. Going there is going through.
const PEOPLE := ["bartle", "nell", "ines", "olive"]


## What a touch on the line does, for the small words under it.
func _cue() -> String:
	var said: Dictionary = game.words.mind.touch
	var at: String = idea.get("at", "")
	if game.shore:
		return said.up if at == "crab" else (said.talk if at in PEOPLE else (said.there if is_ashore(at) else ""))
	if game.mode != game.Mode.HOME:
		return ""
	return said.there if at == "beach" or at in AT_HOME else (said.open if at == "satchel" else "")


## Down to the beach, or to somebody who is waiting for something, wherever that is. Returns whether it went.
func _go_far() -> bool:
	if game.hands.busy() or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.PROW]:
		return false
	if game.shore == null and idea.get("at", "") == "beach" and not game.is_coming_in():
		game.sim.mark_seen("went")
		game.ashore.go_down()
		return true
	return idea.get("id", "") == "hope_favour" and _go_to_somebody()


## What they asked for is ready, so it is time to see them. Before that there is nowhere to go for it.
func _go_to_somebody() -> bool:
	var id := Hopes.id_of(game.sim.state.hope)
	var f := Hopes.favour(game.sim, id)
	if f.is_empty() or f.place == "" or not (Favours.all()[id].has("to") or Favours.is_met(game.sim, id)):
		return false
	var stop: String = game.content.landing_of(f.place)
	var said: Dictionary = game.words.mind
	if stop == game.sim.state.crab.place and not game.crab_is_moving():
		if game.shore == null:
			game.ashore.go_down()
		elif game.shore.people.has(f.who):
			game.ashore.go_and_talk(f.who)
		else:
			return false
	elif game.shore:  # Up first. The crab goes when it is asked again, so nobody is taken off a beach by one touch.
		game.ashore.go_up()
		later(said.at.format({"place": game.content.place_in(f.place)}))
	elif game.crab_is_moving():
		say(said.going)
	else:
		game.travel.go_and_show(stop)
	return true


## Sets off on foot to what the idea is about, and turns the view to it there. Returns whether there is any way to go.
func _walk_there() -> bool:
	var at: String = idea.get("at", "")
	if game.hands.busy() or game.mode != (game.Mode.SHORE if game.shore else game.Mode.HOME) or not (is_ashore(at) if game.shore else at in AT_HOME):
		return false
	if game.shore and at in PEOPLE and game.shore.people.has(at) and game.shore.people[at].visible:
		game.sim.mark_seen("went")
		game.ashore.go_and_talk(at)
		return true
	var to := _walk_goal()
	var off: Vector2i = to - game.walker.tile
	if maxi(absi(off.x), absi(off.y)) <= 1 and not (game.shore and at != "path" and game.walker.is_hiding(to)):  # Next to it already. In front of it, they step aside.
		return false
	game.sim.mark_seen("went")
	game.sound.play("step")
	var key := _key(idea)
	var ground: Object = game.shore
	game.walker.go([to] as Array[Vector2i], at not in WAYS_ON and not at.begins_with("spot:prints"), func() -> void:
		if game.shore == ground and _key(idea) == key and not game.hud.is_open():
			show_it())
	return true


func _walk_goal() -> Vector2i:
	match idea.at:
		"cup":
			var cup: Vector3 = game.pastimes.named("cup").idea().get("at", Vector3.INF)
			return _nearest_open(game.home.to_local(cup)) if cup != Vector3.INF else game.walker.tile
		"hook", "doorstep":
			return game.ashore.hook_tile() if idea.at == "hook" else _nearest_open(game.home.tile_middle(_goal_tile()))
		"path", "spot:way_in", "spot:way_on", "spot:burrow_door":  # On past the end of this place, to where the next one begins.
			return game.ashore.through_from(_goal_tile())
	if idea.at.begins_with("spot:prints"):  # Beside them, or whoever came to see them would stand on them.
		return game.pastimes.named("prints").stands_at()
	return _goal_tile()


## The place in the garden nearest to something that hangs over its edge.
func _nearest_open(to: Vector3) -> Vector2i:
	var best: Vector2i = game.walker.tile
	var near := INF
	for x in range(-3, 10):
		for y in range(-13, 7):
			var t := Vector2i(x, y)
			if game.open_at_home(t):
				var gap := Vector2(_middle(t).x - to.x, _middle(t).z - to.z).length()
				if gap < near:
					near = gap
					best = t
	return best


## Where to get what he is on about: the nearest wood, stone or grass, or where a seedling turns up.
func _where_from() -> String:
	var sim: Sim = game.sim
	var kind := Guide.short_for(sim, idea.id)
	if idea.id == "bare":  # Nothing left here, and an animal is still waiting for something.
		for id: String in Guide.MET_AT:
			kind = Guide.short_for(sim, id) if kind == "" else kind
		if kind != "" and sim.where_is(kind, game.clock.now()).how == "later":
			kind = ""
	if kind != "":
		return " " + game.where_from(kind)
	if Guide.MET_AT.has(idea.id):
		for plant: String in Guide.wanted_plants(sim, idea.id):
			var places: Array = sim.plant_places(plant)
			if not places.is_empty():
				return " " + (game.words.home.plant_where as String).format({"thing": sim.content.name_of(plant), "places": Content.listed(places.map(func(p: String) -> String: return sim.content.place_in(p)))})
	return ""


## Turns the view so that what he is talking about can be seen, unless it already can.
func show_it() -> void:
	if _in_view():
		return
	var to := Vector3.INF
	match idea.get("at", ""):
		"beach":
			if not game.is_coming_in():
				to = game.ashore.beach_middle()
		"crab":
			game.ashore.look_for_crab()
		"hook":
			to = game.ashore.shores.river_mouth.transform * Shore.HOOK
		"cup":
			to = game.pastimes.named("cup").idea().get("at", Vector3.INF)
		"doorstep":
			to = game.home.to_global(game.stories.step_at())
		"thing", "line":  # Round to the nearest side it can be seen from.
			if _look_round_to(_goal_tile()):
				return
		_:
			to = body.get_parent().global_transform * _middle(_goal_tile())
	if to != Vector3.INF:
		game.turn_towards(to, 0.0 if idea.at in ["beach", "crab", "hook", "cup", "doorstep"] else 0.6)


## Turns the view to something in the garden that isn't his idea.
func point_out(uid: int) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	if game.shore or thing.is_empty():
		return
	if game.travel.seated:
		game.travel.leave()
	var tile := Sim.tile_of(thing)
	if not _is_hidden(tile, game.home.to_local(game.view.global_position)) or not _look_round_to(tile):
		game.turn_towards(game.home.to_global(_middle(tile)), 0.6)


## Turns the view only if something in the garden can't be seen from here.
func point_out_if_hidden(uid: int) -> void:
	if _is_hidden(Sim.tile_of(game.sim.by_uid(uid)), game.home.to_local(game.view.global_position)):
		point_out(uid)


## Turns to the nearest side this tile can be seen from, if there is one.
func _look_round_to(tile: Vector2i) -> bool:
	var eye: Vector3 = game.home.to_local(game.view.global_position) - game.person.position
	for i in range(1, 9):
		for way: float in [i * 0.3, i * -0.3]:
			if not _is_hidden(tile, game.person.position + eye.rotated(Vector3.UP, way)):
				game.view.swing(game.view.turn + way, 0.9)
				return true
	return false


# --- Where he stands --------------------------------------------------------------------------------------------------


func _stand(dt: float) -> void:
	var parent: Node3D = game.home
	if game.mode == game.Mode.MOVING:
		parent = game.person
	elif game.shore:
		parent = game.shore
	if body.get_parent() != parent:
		_hop_from = body.global_position
		_hop = 0.0
		life.stop()
		body.reparent(parent)
		body.scale = Vector3.ONE
		_path.clear()
		if parent != game.person:
			_tile = _beside(game.walker.tile, 2)
	var rest := Vector3.ZERO
	if parent == game.person:
		rest = life.on_hat()
	elif game.travel.seated:
		rest = Travel.SEAT + Vector3(0.95, 0.02, -0.15)
	else:
		if _hop >= 1.0:
			_walk(dt)
		if _hop >= 1.0:
			return
		rest = _middle(_tile)
	if _hop < 1.0:
		_hop = minf(1.0, _hop + dt / 0.45)
		var to: Vector3 = parent.global_transform * rest
		body.global_position = _hop_from.lerp(to, smoothstep(0.0, 1.0, _hop)) + Vector3(0, sin(_hop * PI) * _hop_high, 0)
		body.flying = _hop < 1.0
		if _hop >= 1.0:
			_hop_high = 0.7
			body.land()
	else:
		if body.position.distance_to(rest) > 0.8:  # Just sat down: hop over.
			_hop_from = body.global_position
			_hop = 0.0
			return
		body.position = rest
		_tile = game.walker.tile


## Whether this one thing is what the line at the top asks for: "shell" or "tide". Then its star comes more often and
## larger, and nothing else on the beach has one, so nobody has to guess which is meant.
func asks_for(at: String) -> bool:
	return game.ideas_on and game.shore != null and idea.get("at", "") == at


## The star of such a thing.
func shine(star: Node3D) -> void:
	var t := fposmod(game.time(), 1.8) / 1.2
	star.visible = game.less_motion() or t < 1.0
	star.scale = Vector3.ONE * (1.0 if game.less_motion() else maxf(0.01, sin(minf(t, 1.0) * PI)) * 1.3)


## A free tile near one, not the player's own. Ashore, not on the player's side of it either, or he would hide it from them.
func _beside(tile: Vector2i, within := 3) -> Vector2i:
	var to_player := Vector2(game.walker.tile - tile).normalized() if game.shore else Vector2.ZERO
	var prints: Pastime = game.pastimes.named("prints")
	var to_eye := Vector2.ZERO  # Nor does he stand between it and whoever is looking.
	if game.shore:
		var way: Vector3 = game.shore.global_basis.inverse() * game.view.global_basis.z
		to_eye = Vector2(way.x, way.z).normalized()
	for r in range(1, within + 3 if tile != game.walker.tile else 14):  # Never in the player's own place, however far off the next free one is.
		var best := Vector2i(999, 0)
		var near := INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := tile + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _open(t):
					var side := Vector2(x, y).normalized()
					var gap := Vector2(t - _tile).length() + 12.0 * maxf(0.0, maxf(side.dot(to_player), side.dot(to_eye)) - 0.3) + 12.0 * float(prints.is_on_them(t))
					if gap < near:
						near = gap
						best = t
		if near < INF:
			return best
	return _tile if _crablets().has(tile) else tile  # In a garden this full he stays where he is, and not on top of them.


## Which thing lying on the beach that this idea means is nearest to the player, or -1.
func _nearest(of: Dictionary) -> int:
	var area: Shore = game.ashore.part()
	var spots: Array = game.sim.state.places[area.place].spots
	var best := -1
	var near := INF
	for i in spots.size():
		var gap := Vector2(area.pickup_tile(i) - game.walker.tile).length()
		if not spots[i].taken and gap < near and spots[i].kind.begins_with(of.get("kind", "")):
			near = gap
			best = i
	return best


func _nearest_spot(of: Dictionary) -> String:
	var i := _nearest(of)
	return game.sim.state.places[game.ashore.part().place].spots[i].kind if i >= 0 else "driftwood"


## What is being put together or planted now, if anything.
func _making() -> Dictionary:
	for job: Dictionary in game.chores.jobs:
		if job.has("pieces"):
			return game.sim.by_uid(job.uid)
	return {}


## Beside or behind something being made, where he can watch without hiding it from the player.
func _watching(thing: Dictionary) -> Vector2i:
	var middle: Vector3 = game.home.things[int(thing.uid)].position
	var eye: Vector3 = game.home.to_local(game.view.global_position) - middle
	var front := Vector2(eye.x, eye.z).normalized()
	var best := _tile
	var least := INF
	for x in range(-4, 5):
		for y in range(-4, 5):
			var t := Sim.tile_of(thing) + Vector2i(x, y)
			if not _open(t):
				continue
			var off := _middle(t) - middle
			var gap := Vector2(off.x, off.z)
			if gap.length() < 1.4:
				continue
			var cost := maxf(0.0, gap.normalized().dot(front)) * 3.0 + absf(gap.length() - 2.0) + 0.2 * Vector2(t - _tile).length()
			if cost < least:
				least = cost
				best = t
	return best


func _goal_tile() -> Vector2i:
	var here: Vector2i = game.walker.tile
	if game.quiet.hushes():
		return here
	var at: String = idea.get("at", "")
	if is_ashore(at) == (game.shore == null):  # The idea is from a moment ago, on the other side of the claw.
		return here
	match at:
		"thing":
			var thing: Dictionary = game.sim.by_uid(int(idea.uid))
			if not thing.is_empty():
				return Sim.tile_of(thing)
		"line":
			if game.home.crablets():
				return game.home.parade_tile
		"tile":
			return idea.tile
		"kin":
			return game.kin.tile()
		"beach":
			return Vector2i(5, 5)
		"face":
			return Vector2i(3, 5)
		"pickup":
			var i := _nearest(idea)
			return game.ashore.part().pickup_tile(i) if i >= 0 else here
		"bartle", "path", "nell", "ines", "olive":
			return game.shore.spot(at) if Shore.SPOTS[game.shore.place].has(at) else here
		"secret":
			return game.ashore.part().spot(at)
		"hook":
			return game.ashore.hook_tile()
		"doorstep":
			return Vector2i(0, -10)
		"berg":
			return Vector2i(-2, 13) if game.shore.berg else here
		"tide":
			return game.tides.tile() if game.tides.tile().x >= 0 else here
		"shell":
			return game.crabs.waiting_tile() if game.crabs.waiting_tile().x > -90 else here
	if at.begins_with("spot:") and Shore.SPOTS[game.ashore.part().place].has(at.trim_prefix("spot:")):
		return game.ashore.part().spot(at.trim_prefix("spot:"))
	return here


## Whether an idea is about something on foot, off the crab.
static func is_ashore(at: String) -> bool:
	return at in ["pickup", "tile", "bartle", "nell", "ines", "olive", "secret", "path", "shell", "berg", "tide"] or at.begins_with("spot:")


func _walk(dt: float) -> void:
	_move_in -= dt
	_rest -= dt
	# He scuttles off the path of whoever is coming, rather than being walked through.
	if _path.is_empty() and game.walker.is_walking() and game.walker.way_ahead().has(_tile):
		var ahead: Dictionary = game.walker.way_ahead()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if _open(_tile + d) and not _is_walled(d) and not ahead.has(_tile + d) and absf(_middle(_tile + d).y - _middle(_tile).y) < 0.3:
				_path = [_tile + d] as Array[Vector2i]
				break
	if _path.is_empty() and _move_in <= 0.0 and not life.is_away() and not game.hands.busy() and not game.crabs.busy() and not game.close.has_view():
		_move_in = 0.7
		var making := {} if game.shore else _making()
		if not making.is_empty():
			if making.uid != _watched:
				_watched = making.uid
				var spot := _watching(making)
				if spot != _tile:
					_path = game.walker.find_path(_tile, {spot: true}, _busy_tiles())
			if _path.is_empty():
				return
		var goal := _tile if not _path.is_empty() else _goal_tile()
		if House.is_up(goal):  # He leaves the stairs to whoever lives here, as the small crabs do.
			goal = House.down(goal)
		# He waits by the thing, or stays within a few steps of the player if it is nothing in particular.
		var far := Vector2(goal - _tile).length()
		var pointing: bool = is_ashore(idea.get("at", "")) or idea.get("at", "") in ["thing", "kin", "beach", "face", "hook", "doorstep"]
		if _path.is_empty() and (far > (1.5 if pointing else 3.2) or _tile == game.walker.tile or not _open(_tile)):
			var to := _beside(goal)
			if to != _tile:
				_path = game.walker.find_path(_tile, {to: true}, _busy_tiles())
				if _path.is_empty() and _tile != game.walker.tile and not game.walker.find_path(_tile, {to: true}).is_empty():
					return  # Somebody is in the doorway. He waits, rather than going through the wall.
				if _path.is_empty():  # Things all round him, so he goes over them.
					_spring(to)
					return
	if not _path.is_empty() and _path[0] != _tile and (not _open(_path[0]) or _is_walled(_path[0] - _tile)):  # Something was put down or drawn on his way, or somebody stands there.
		if life.leads():
			life.stop()
		_path = [_tile] as Array[Vector2i]
	if _path.is_empty() or _rest > 0.0 and _path.size() < 6:
		return
	if not life.leads():
		life.up()
	var aim := _middle(_path[0])
	if absf(aim.y - _middle(_tile).y) > LEDGE:
		_tile = _path.pop_front()
		_hop_from = body.global_position
		_hop_high = 0.35
		_hop = 0.0
		return
	var flat := Vector3(aim.x - body.position.x, 0, aim.z - body.position.z)
	var stride := dt * SPEED * (1.6 if _path.size() > 5 else 1.0)
	body.position.y = lerpf(body.position.y, aim.y, 1.0 - exp(-dt * 12.0))
	if flat.length() <= stride:
		body.position = Vector3(aim.x, body.position.y, aim.z)
		_tile = _path.pop_front()
		if life.chance(0.3):
			_rest = life.between(0.10, 0.26)
	else:
		body.position += flat.normalized() * stride
		life.go_sideways(flat, dt)


## Out of the picture, to somewhere he can still see it from. `eye` is where the camera is.
func stand_back(middle: Vector3, eye: Vector3, at_once := false) -> void:
	var front := Vector2(eye.x - middle.x, eye.z - middle.z).normalized()
	var best := _tile
	var least := INF
	# Anywhere at home: in a full garden there may be nothing free close by.
	var where := Rect2i(_tile - Vector2i(6, 6), Vector2i(13, 13)) if game.shore else Rect2i(-2, -10, 9, 17)
	for x in range(where.position.x, where.end.x):
		for y in range(where.position.y, where.end.y):
			var t := Vector2i(x, y)
			if not _open(t) or game.crabs.tiles().has(t):
				continue
			var off := Vector2(_middle(t).x - middle.x, _middle(t).z - middle.z)
			var cost := absf(off.length() - 2.6) + maxf(0.0, off.normalized().dot(front) + 0.2) * 4.0 + 0.1 * Vector2(t - _tile).length()
			if cost < least:
				least = cost
				best = t
	life.up()
	if at_once:
		_path.clear()
		_place(best)
	elif best != _tile:
		_path = game.walker.find_path(_tile, {best: true}, _busy_tiles())
		if _path.is_empty():
			_spring(best)


## In one hop to a tile there is no way to on foot.
func _spring(to: Vector2i) -> void:
	_hop_from = body.global_position
	_hop_high = 0.7 + 0.1 * _middle(to).distance_to(_middle(_tile))
	_hop = 0.0
	_tile = to


func _hop_up() -> void:
	life.up()
	if _hop >= 1.0 and _path.is_empty():
		body.hop()


# --- For others to ask ------------------------------------------------------------------------------------------------


## A finger that came down at `from` has moved: true while it strokes or tickles him, and is not for the view.
func rub(from: Vector2, at: Vector2, by: Vector2) -> bool:
	return body.visible and body.get_parent() != game.person and life.rub(from, at, by)


## Something loud and sudden, such as the giant crab sneezing, at this place in the world.
func startle(from: Vector3) -> void:
	life.startle(from)
