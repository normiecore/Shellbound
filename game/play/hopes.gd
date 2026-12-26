class_name HopePlay
extends Node
## The page of everything there is to do, what its answers do, and a word from Nipper when something that was kept at the
## top of the screen has come true. The rules are in core/tasks.gd and core/hopes.gd.

var game: Node
var page: HopePage
var _meant := {}  ## What they chose to go to a beach for, until they are on one.
var _kept_below := false


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.sim.happened.connect(func(kind: String, hope: String) -> void:
		if kind == "hope" and game.words.hopes["true"].has(Hopes.kind_of(hope)):
			game.nipper.later(game.words.hopes["true"][Hopes.kind_of(hope)]))


## Whether there is a page to open yet: somebody has mentioned something, and it is one's own home.
func is_ready() -> bool:
	return not _on_it().is_empty()


## The same, with whether something on it has never been looked at: {ready, new}. For whoever shows both, because working it
## all out takes a moment in a home that has much on its mind.
func about() -> Dictionary:
	var all := _on_it()
	return {"ready": not all.is_empty(), "new": all.any(func(t: Dictionary) -> bool: return not t.done and Tasks.is_new(game.sim, t))}


func _on_it() -> Array:
	return Tasks.all(game.sim, game.words) if game.sim.seen("made") and not game.together.away.on() and not game.is_coming_in() else []


## With `offers`, or while Nipper asks for a choice, it opens at the two to choose from, which are at its foot.
func open_page(offers := false) -> void:
	offers = offers or game.nipper.idea.get("id", "") == "choose"
	game.sim.mark_seen("hopes")
	game.arrivals.know_all(true)
	game.hud.close()
	game.hud.note.open = false  # Or the tray it was opened from lies over whatever is shown from it.
	game.sound.effect("page", 1.0, 0.8)
	page = HopePage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	if offers:
		page.go_to_offers()


# --- What can be done about one from the page -------------------------------------------------------------------------


## {answer, go, says}: what the answer under its steps is called and does, or a line to read where there is none.
func way_to(task: Dictionary) -> Dictionary:
	var sim: Sim = game.sim
	if task.pin != "":
		return _way(game.words.hopes.let_go, let_go) if sim.state.hope == task.pin else _way(game.words.mind.keep, keep.bind(task.pin))
	if task.get("id", "").begins_with("news_") and task.note == "" and game.neighbours.manner(task.id.trim_prefix("news_")) == "talks":
		return _way("", Callable(), game.words.mind.named.later)  # They were asked to keep it for another day.
	var place: String = task.get("to", task.place)
	var named: String = game.content.place_in(place) if game.content.places.has(place) else ""
	var stop := Tasks.landing(game.content, task)
	if stop != "" and sim.ashore and place == sim.here() or _idea_for(task) != "":
		return _way(game.words.mind.show, _show.bind(task))
	if stop == "":
		return _way()
	if sim.ashore:
		return _way("", Callable(), game.words.mind.at.format({"place": named}))
	if game.crab_is_moving():
		return _way("", Callable(), game.words.mind.going.format({"crab": game.crab_name()}))
	return _way(game.words.mind.go.format({"place": named}), _go.bind(stop, task))


func _way(answer := "", go := Callable(), says := "") -> Dictionary:
	return {"answer": answer, "go": go, "says": says}


## It shows at once. If it can't be done where they are, that is said, or it would look as if nothing had come of it.
func keep(hope: String) -> void:
	Hopes.pick(game.sim, hope)
	game.crabs.close_book()
	_kept_below = false
	if game.nipper.put_first(Hopes.now(game.sim)):
		return
	_kept_below = game.sim.ashore
	game.hud.say(game.words.mind.kept_below if game.sim.ashore else game.words.mind.kept_later, 5.0)


## Whether something was kept while they were down on a beach. It is only asked once, back at home.
func kept_below() -> bool:
	var was := _kept_below
	_kept_below = false
	return was


func let_go() -> void:
	Hopes.pick(game.sim, "")
	if is_instance_valid(page):
		page.show_kinds()


## The key of the idea of Nipper's that shows the way to the next step just now, or "".
func _idea_for(task: Dictionary) -> String:
	if task.has("to"):  # He has one idea for all the places nobody has seen, and it may be about another.
		return ""
	var ids: Array = task.steps.filter(func(s: Dictionary) -> bool: return not s.done and s.idea != "").map(func(s: Dictionary) -> String: return s.idea)
	return game.nipper.key_of(ids)


func _show(task: Dictionary) -> void:
	game.crabs.close_book()
	if game.rooms.on():  # Nipper and all he can point at are in the garden.
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME:
			return
	var key := _idea_for(task)
	if key != "":
		game.nipper.choose(key)
	else:
		game.nipper.say(game.words.mind.look)


## What they came down here for, as the key of the idea that shows the way to it, or "". It is only asked once.
func came_for() -> String:
	var key := "" if _meant.is_empty() else _idea_for(_meant)
	_meant = {}
	return key


func _go(stop: String, task := {}) -> void:
	_meant = task
	game.crabs.close_book()
	if stop == game.sim.state.crab.place:
		game.ashore.go_down()
	elif not game.travel.seated:
		game.travel.go_and_show(stop)
	elif not game.travel.busy:
		game.travel._show(stop)
