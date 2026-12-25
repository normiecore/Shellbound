class_name GuestPage
extends CrabBook
## The guest book as it is read: everybody who has been, the last first, and the pages the player left with friends. What
## somebody wrote is on paper, as everything is that somebody says. A touch on a page opens it, to press a picture beside it.

const GAP := 12
const SIDE := 84.0

var _new := {}  ## Pages that were new when the book was opened.


func _init(from: CrabPlay, safe: Vector2) -> void:
	var sim: Sim = from.game.sim
	for page: Dictionary in GuestBook.pages(sim):
		if not page.read:
			_new[int(page.uid)] = true
	GuestBook.read_all(sim)
	super(from, "kinds", safe)


func _says(what: String, fill := {}) -> String:
	return play.game.together.guests.words(what, fill)


func _heading(here: String) -> void:
	var tabs := HBoxContainer.new()
	for t: Array in [["kinds", _says("here"), show_kinds], ["mine", _says("away"), show_mine]]:
		var b := _answer(t[1], t[2], 23 if Paper.text < 1.3 else 20)
		if t[0] == here:
			b.add_theme_color_override("font_color", CREAM)
			b.add_theme_color_override("font_hover_color", CREAM)
		else:
			b.modulate.a = 0.62
		tabs.add_child(b)
	_column.add_child(tabs)


## Those who came here.
func show_kinds() -> void:
	_clear()
	_heading("kinds")
	var list := _scroll()
	list.add_theme_constant_override("separation", GAP)
	var pages := GuestBook.pages(play.game.sim).duplicate()
	pages.reverse()
	if pages.is_empty():
		list.add_child(_words(_says("nobody"), 20))
	var crabs := _crabs(pages.filter(func(p: Dictionary) -> bool: return p.stamp == ""))
	for page: Dictionary in pages:
		list.add_child(_card(page, crabs.get(page.crab), show_one.bind(int(page.uid))))
	_column.add_child(_answer("Close", play.close_book))


## Those the player left with friends.
func show_mine() -> void:
	_clear()
	_heading("mine")
	var list := _scroll()
	list.add_theme_constant_override("separation", GAP)
	var pages := GuestBook.left(play.game.sim).duplicate()
	pages.reverse()
	if pages.is_empty():
		list.add_child(_words(_says("none_left"), 20))
	for page: Dictionary in pages:
		list.add_child(_card(page, null, Callable()))
	_column.add_child(_answer("Close", play.close_book))


## A picture of each kind of crab that came along with somebody who wrote nothing.
func _crabs(pages: Array) -> Dictionary:
	var out := {}
	for page: Dictionary in pages:
		if play.rules.kinds.has(page.crab):
			out[page.crab] = null
	if out.is_empty():
		return out
	var pictures := _paint(out.keys().map(func(kind: String) -> Array: return _job(kind, "little", 0)))
	for i in pictures.size():
		out[out.keys()[i]] = pictures[i]
	return out


## Names and what they did: "Fern, 25 December 2026. Brought a moss crab, watered a plant."
func _about(page: Dictionary) -> String:
	var things := []
	if play.rules.kinds.has(page.get("crab", "")):
		things.append(_says("with_crab", {"crab": play.rules.kinds[page.crab].name.to_lower()}).trim_suffix("."))
	for what: String in page.get("did", []):
		if what in GuestBook.DID:
			things.append(Friends.say_in("guest_book", "did_" + what))
	var text := Content.listed(things)
	return text.left(1).to_upper() + text.substr(1) + "." if text != "" else ""


func _card(page: Dictionary, crab: Texture2D, action: Callable) -> Control:
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_PASS
	var wrote: bool = GuestBook.stamp(page.stamp) != ""
	var is_mine := not page.has("uid")
	var name := Friends.name_of(page.who)
	var paper := Paper.box(Paper.PAGE if wrote else Color("dfe3d2"), 13, 2 if _new.has(int(page.get("uid", -1))) else 0)
	paper.border_color = THREAD
	if action.is_valid():
		var b := _answer("", action)
		b.set_meta("says", name)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(state, paper)
		whole.add_child(b)
	else:
		var back := Panel.new()
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_theme_stylebox_override("panel", paper)
		whole.add_child(back)
	var edge := MarginContainer.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Array in [["left", 12], ["right", 12], ["top", 10], ["bottom", 10]]:
		edge.add_theme_constant_override("margin_" + side[0], side[1])
	whole.add_child(edge)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	edge.add_child(row)
	if wrote:
		row.add_child(Stamps.one(page.stamp, SIDE, 0.22 * sin(float(page.n) * 1.7)))
	elif crab:
		row.add_child(_picture(crab, 58))
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.add_theme_constant_override("separation", 0)
	row.add_child(both)
	if GuestBook.line(page.line) != "":
		both.add_child(_words(GuestBook.line_text(page.line), 21, Bubble.INK, false))
	var date := _date(float(page.t))
	if is_mine:
		both.add_child(_words(name + "'s guest book", 16, Bubble.NAME, false))
		both.add_child(_words(date, 15, Paper.SOFT_INK, false))
	elif wrote:
		both.add_child(_words("%s, %s" % [name, date], 16, Bubble.NAME, false))
	else:
		both.add_child(_words(_says("was_here", {"name": name}), 19, Bubble.INK, false))
		both.add_child(_words(date, 15, Bubble.NAME, false))
	if _about(page) != "":
		both.add_child(_words(_about(page), 15, Paper.SOFT_INK, false))
	if is_mine:
		var has: bool = GuestBook.stamp(page.answer) != ""
		both.add_child(_words(_says("their_answer" if has else "no_answer", {"name": name, "stamp": GuestBook.stamp_name(page.answer)}), 15, Paper.SOFT_INK, false))
	if GuestBook.stamp(page.answer) != "":
		row.add_child(Stamps.one(page.answer, 46.0, 0.16))
	for l: Control in both.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return whole


## One page, with what can be pressed beside it.
func show_one(uid: int) -> void:
	_clear()
	var page := GuestBook.by_uid(play.game.sim, uid)
	if page.is_empty():
		show_kinds()
		return
	var name := Friends.name_of(page.who)
	var body := _body()
	body.add_child(_card(page, _crabs([page]).get(page.crab) if page.stamp == "" else null, Callable()))
	if page.stamp != "":
		var has: bool = GuestBook.stamp(page.answer) != ""
		body.add_child(_words(_says("answer_have" if has else "answer_ask", {"name": name, "stamp": GuestBook.stamp_name(page.answer)}), 18))
		body.add_child(play.game.together.guests.pictures(func(stamp: String) -> void:
			play.game.together.guests.answer(page, stamp)
			play.game.buzz(0.2)
			show_one(uid), page.answer))
	if Friends.is_typed(page.who):  # Seldom wanted, so with large words they leave the room to the page and its pictures.
		body.add_child(_answer("Report this name", _report.bind(page.who), 18))
	body.add_child(_answer(_says("take_out"), _ask_take_out.bind(uid), 18))
	_column.add_child(_answer("Back", show_kinds))


func _ask_take_out(uid: int) -> void:
	_clear()
	var page := GuestBook.by_uid(play.game.sim, uid)
	var body := _body()
	body.add_child(_words(_says("take_out_ask", {"name": Friends.name_of(page.who)}), 20))  # First, or a long page hides it.
	body.add_child(_card(page, null, Callable()))
	_column.add_child(_answer(_says("take_out"), func() -> void:
		GuestBook.take_out(play.game.sim, page)
		show_kinds()))
	_column.add_child(_answer("Keep it", show_one.bind(uid)))


## The question lies on the tray, so the book is put away for it.
func _report(who: String) -> void:
	var game: Node = play.game
	play.close_book()
	game.together.report([who], game.together.guests.open_page)
