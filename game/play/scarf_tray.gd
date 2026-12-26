class_name ScarfTray
extends RefCounted
## The scarves on the satchel's tray: which to knit on with, a new one, and which the crab wears. It opens from the knitting
## basket, and from a touch on the scarf the crab has on, wherever that is. The rules are in core/scarves.gd.

const NEW := "new"

var game: Node
var _knit: Pastime
var _uid := -1  ## The basket that was touched, or -1.
var _from_crab := false


func _init(main: Node, knitting: Pastime) -> void:
	game = main
	_knit = knitting


## `show` is the number of the scarf to begin at. Without, it is the one on the needles, or a new one if that is finished.
func open(basket := -1, show := -1) -> void:
	_uid = basket
	_from_crab = basket < 0
	var k: Dictionary = _knit.kept()
	if show < 0 and Scarves.rows(k) > 0 and not k.get("done", false):
		show = Scarves.id_of(k)
	game.satchel.open("scarves", str(show) if show >= 0 else NEW)


## Knitting is done sitting at the basket, at one's own home.
func _can_knit() -> bool:
	return game.mode == game.Mode.HOME and game.shore == null and not _knit.basket().is_empty()


func fill(cloth: Cloth) -> void:
	var k: Dictionary = _knit.kept()
	var says: Dictionary = game.words.scarves
	cloth.piles = []
	if _can_knit() and not _from_crab:
		cloth.things.append({"kind": "scarf", "id": NEW, "picture": game.hud.thumbs.get("knitting_basket"), "under": "", "name": says.new})
	for piece: Dictionary in Scarves.all(k):
		var under: String = says.done if piece.get("done", false) else says.of if Scarves.goal(piece) > 0 else says.some
		if Scarves.is_worn(k, piece):
			under = says.worn
		cloth.things.append({"kind": "scarf", "id": str(Scarves.id_of(piece)), "picture": ScarfSide.folded(piece), "name": _name_of(piece),
			"under": under.format({"crab": game.crab_name(), "rows": Scarves.rows(piece), "goal": Scarves.goal(piece)})})


## By its colours, since that is how people know their scarves.
func _name_of(piece: Dictionary) -> String:
	var says: Dictionary = game.words.scarves
	var wools := Scarves.wools(piece).map(func(w: String) -> String: return says.wools.get(w, "wool"))
	return Sayings.capital((says.two as String).format({"a": wools[0], "b": wools[1]})) if wools.size() > 1 else (says.one as String).format({"a": wools[0]})


func _piece(thing: Dictionary) -> Dictionary:
	return Scarves.by_id(_knit.kept(), int(thing.id)) if thing.id != NEW else {}


## The buttons over the tray. From the basket the knitting comes first, and from the crab what it wears.
func offer(thing: Dictionary, cloth: Cloth) -> void:
	var says: Dictionary = game.words.scarves
	if thing.id == NEW:
		cloth.act = {"says": says.begin}
		return
	var piece := _piece(thing)
	if piece.is_empty():
		return
	var done: bool = piece.get("done", false)
	var puts: String = says.off if Scarves.is_worn(_knit.kept(), piece) else says.wear
	if done or _from_crab or not _can_knit():
		cloth.act = {"says": puts, "does": "wear"}
		if _can_knit():
			cloth.more.knit = says.longer if done else says.knit
	else:
		cloth.act = {"says": says.knit, "does": "knit"}
		cloth.more.wear = puts
	if not _from_crab:
		cloth.more.unravel = says.unravel


func tell(thing: Dictionary) -> void:
	var piece := _piece(thing)
	game.hud.say(game.words.scarves.new_says if piece.is_empty() else _knit.tell(piece), 5.0)


func press(thing: Dictionary, what: String) -> void:
	var k: Dictionary = _knit.kept()
	var says: Dictionary = game.words.scarves
	if thing.id == NEW:
		if not Scarves.has_room(k):
			game.hud.say(says.full, 5.0)
			return
		_close()
		_knit.ask_length(func(goal: int) -> void:
			Scarves.begin_new(k, goal)
			_sit(), 0)
		return
	var piece := _piece(thing)
	if piece.is_empty():
		return
	var id := Scarves.id_of(piece)
	if what == "act":
		what = game.hud.cloth.act.get("does", "wear")
	match what:
		"wear":
			_close()
			if Scarves.is_worn(k, piece):
				_knit.take_off()
			else:
				if game.travel.seated:
					game.travel.leave()
				_knit.dress(id)
		"knit":
			_close()
			if piece.get("done", false):
				_knit.ask_length(func(goal: int) -> void:
					Scarves.take_up(k, id)
					k.goal = goal
					k.done = false
					_sit(), Scarves.rows(piece))
			else:
				Scarves.take_up(k, id)
				_sit()
		"unravel":
			_close()
			game.hud.open_choice(says.sure, [[says.unravel, func() -> void:
				game.hud.close()
				Scarves.unravel(k, id)
				_knit._put_on()
				_knit.sound("cloth", 0.5, 0.9)
				game.sim.dirty = true
				if not Scarves.all(k).is_empty():
					open(_uid)], [says.keep_it, game.hud.close]])


func _close() -> void:
	game.hud.cloth.open = false
	game.hud.hush()


func _sit() -> void:
	game.sim.dirty = true
	if game.travel.seated:
		game.travel.leave()
	var basket: Dictionary = game.sim.by_uid(_uid)
	if basket.is_empty():
		basket = _knit.basket()
	if not basket.is_empty():
		_knit.sit_down(basket)
