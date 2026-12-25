class_name Cloth
extends Control
## What the satchel holds, laid out on the tray. Slide sideways to look along it, pull a thing up to lift it out.

const DYE := Color("1f4a55")
const DYE_DARK := Color("173a45")
const THREAD := Color("e7c98c")
const CREAM := Color("fff4dc")
const SOFT := Color("b4d3ce")
const PICTURE := 74.0

var open := false
var out := 0.0  ## 0 is rolled up, 1 is laid out.
var slide := 0.0
var glide := 0.0  ## How fast it is still sliding after a flick, so the far end of a full satchel is one or two flicks away.
var things := []  ## Dictionaries: kind, id, picture, under, name and, for what can't be made yet, short.
var piles := []  ## [picture, count] for each material.
var stuff := {}  ## Pictures of wood, stone and so on, for what things cost.
var purse_of := {}  ## How much there is of each.
var note := ""  ## What it says when nothing lies on it.
var held := -1
var chosen := -1  ## What was touched last, which the button is about.
var act := {}  ## The one button over the rim, in the middle: says, and short if it can't be done yet. Empty if there is nothing to do.
var act_held := false
var more := {}  ## Small buttons beside it: "see" and "many", with what each says.
var more_held := ""
var pages := []  ## The same, for the books and Settings. They keep their place along the top while everything else slides.
var page_held := -1
var page_slide := 0.0  ## How far the pages are slid along, when there are more of them than fit.
var _bold: Font
var _small: Font
var _nudge := 0.0
var _nudged := -1


## Room for one thing along the cloth. It grows with the words.
static func each() -> float:
	return 88.0 * Paper.text


## Height of a cloth without its row of pages.
func tall() -> float:
	return purse() + PICTURE + 24.0 + 37.0 * Paper.text


## Height of the row of pages. A cloth laid out for a job has none.
func row() -> float:
	return Tray.LIP + 48.0 + 16.0 * Paper.text if not pages.is_empty() else Tray.LIP


## Height of the counts of wood, stone and grass.
func purse() -> float:
	return 14.0 + 16.0 * Paper.text


func height() -> float:
	return tall() + row()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_bold = Paper.font("Alegreya", 700)
	_small = Paper.font("Nunito", 750)


func widest() -> float:
	return maxf(0.0, things.size() * each() + 20.0 - size.x)


func at_point(p: Vector2) -> int:
	var q := p - position
	if q.y < row() + purse() + 6.0:
		return -1
	var i := floori((q.x + slide - 10.0) / each())
	return i if i >= 0 and i < things.size() else -1


## Middle of one thing on the cloth, on the screen.
func middle_of(i: int) -> Vector2:
	return position + Vector2(10.0 + (i + 0.5) * each() - slide, row() + purse() + 6.0 + PICTURE * 0.5)


## Which of the counts of wood, stone and grass is under a touch, or -1.
func pile_at(p: Vector2) -> int:
	var q := p - position
	var i := floori((q.x - Tray.PAD) / pile_room())
	return i if q.y >= row() - 4.0 and q.y < row() + purse() + 6.0 and i >= 0 and i < piles.size() else -1


## The room one count has. They move together once other materials have been found.
func pile_room() -> float:
	return minf(38.0 + 24.0 * Paper.text, (size.x - Tray.PAD * 2.0) / maxi(1, piles.size()))


## The room one page has. They share the width until they would be too narrow to read, and slide from there on. The five of
## the satchel fit the narrowest phone with the largest words.
func page_room() -> float:
	return maxf((size.x - 12.0) / maxi(1, pages.size()), maxf(46.0, (50.0 if pages.size() <= 5 else 56.0) * Paper.text))


func widest_pages() -> float:
	return maxf(0.0, page_room() * pages.size() + 12.0 - size.x)


func page_at(p: Vector2) -> int:
	var q := p - position
	if pages.is_empty() or q.y < -4.0 or q.y >= row() - 4.0:  # The counts begin there. See pile_at().
		return -1
	return clampi(floori((q.x - 6.0 + page_slide) / page_room()), 0, pages.size() - 1)


func middle_of_page(i: int) -> Vector2:
	return position + Vector2(6.0 + page_room() * (i + 0.5) - page_slide, 4.0 + row() * 0.5)


## The button that does something with what has been chosen. It stands in the row of the one that closes the tray, away from
## it, and in the middle if the small ones leave it there.
func act_box() -> Rect2:
	if act.is_empty():
		return Rect2()
	var edge := Tray.PAD + Tray.CLOSER * 2.0 + 10.0
	var from := more_box("see").end.x + 8.0 if more.has("see") and not Tray.left else edge
	var to := size.x - edge
	if Tray.left and more.has("see"):
		to = more_box("see").position.x - 8.0
	if more.has("many"):
		if Tray.left:
			from = more_box("many").end.x + 8.0
		else:
			to = more_box("many").position.x - 8.0
	var wide := clampf(_bold.get_string_size(act.says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(19)).x + 48.0, minf(118.0, to - from), to - from)
	return Rect2(clampf((size.x - wide) * 0.5, from, to - wide), -10.0 - Tray.CLOSER * 2.0, wide, Tray.CLOSER * 2.0)


## The small ones beside it: how many, next to the one that closes, and to see a thing at home first, on the other side.
func more_box(what: String) -> Rect2:
	if not more.has(what):
		return Rect2()
	var wide := maxf(Tray.CLOSER * 2.0, _bold.get_string_size(more[what], HORIZONTAL_ALIGNMENT_LEFT, -1, more_points()).x + 18.0)
	var in_by := Tray.PAD if what == "see" else Tray.PAD + Tray.CLOSER * 2.0 + 10.0
	return Rect2(in_by if (what == "see") != Tray.left else size.x - in_by - wide, -10.0 - Tray.CLOSER * 2.0, wide, Tray.CLOSER * 2.0)


func more_points() -> int:
	return mini(Paper.pt(16), 21)


func more_at(p: Vector2) -> String:
	for what: String in more:
		if more_box(what).grow(4.0).has_point(p - position):
			return what
	return ""


func act_has(p: Vector2) -> bool:
	return not act.is_empty() and act_box().grow(6.0).has_point(p - position)


## Slides the pages so that one of them can be seen.
func show_page(i: int) -> void:
	page_slide = clampf(page_room() * (i + 0.5) - size.x * 0.5, 0.0, widest_pages())


## A small shake for something that can't be lifted out yet.
func refuse(i: int) -> void:
	_nudged = i
	_nudge = 1.0


func _process(dt: float) -> void:
	_nudge = move_toward(_nudge, 0.0, dt * 2.5)
	if absf(glide) > 10.0:
		slide = clampf(slide - glide * dt, 0.0, widest())
		glide *= exp(-dt * 2.6)
	else:
		glide = 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	Tray.lay(self, Rect2(0, 0, w, size.y))
	page_slide = clampf(page_slide, 0.0, widest_pages())
	for i in pages.size():
		_draw_page(pages[i], 6.0 + page_room() * (i + 0.5) - page_slide, page_room(), page_held == i)
	if not pages.is_empty():
		Tray.fade(self, 0.0, Tray.LIP + 4.0, row() - 2.0, w, page_slide > 1.0, page_slide < widest_pages() - 1.0)
		Tray.line(self, row() + 1.0, w)
	if not act.is_empty():
		var box := act_box()
		var ready: bool = not act.get("short", false)
		Tray.well(self, box, ready, act_held)
		var points := _fit(_bold, act.says, 19, box.size.x - 20.0)
		draw_string(_bold, Vector2(box.position.x, box.get_center().y + points * 0.33), act.says, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, CREAM if ready else Tray.LACKS)
	for what: String in more:
		var box := more_box(what)
		Tray.well(self, box, false, more_held == what)
		draw_string(_bold, Vector2(box.position.x, box.get_center().y + more_points() * 0.33), more[what], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, more_points(), CREAM)
	var px := Tray.PAD - 3.0
	var side := minf(34.0, pile_room() * 0.55)
	var y := row() + purse() * 0.5 + 3.0
	for pile: Array in piles:
		var tall := side * (Tray.size_of("fibre") if pile[0] == stuff.get("fibre") else 1.0)
		if pile[0]:
			draw_texture_rect(pile[0], Rect2(px + (side - tall) * 0.5, y - tall * 0.5, tall, tall), false)
		var points := _fit(_small, str(pile[1]), 15, pile_room() - side)
		draw_string(_small, Vector2(px + side + 1.0, y + points * 0.35), str(pile[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM)
		px += pile_room()
	for i in things.size():
		var cx := 10.0 + i * each() - slide + each() * 0.5
		if cx > -each() and cx < w + each():
			if i == chosen:
				Tray.well(self, Rect2(cx - each() * 0.5 + 2.0, row() + purse() + 1.0, each() - 4.0, tall() - purse() - 4.0), true)
			_draw_thing(things[i], cx + (6.0 * sin(_nudge * 18.0) * _nudge if i == _nudged else 0.0), 10.0 if held == i else 0.0)
	if things.is_empty() and note != "":
		draw_string(_bold, Vector2(12.0, row() + purse() + PICTURE * 0.6), note, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, _fit(_bold, note, 18, w - 24.0), CREAM)
	Tray.fade(self, 0.0, row() + purse() + 2.0, size.y, w, slide > 1.0, slide < widest() - 1.0)


## The largest size, up to the one asked for, at which these words fit in one thing's room.
func _fit(font: Font, words: String, wanted: float, room := each()) -> int:
	var points := Paper.pt(wanted)
	while points > 11 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room - 4.0:
		points -= 1
	return points


func _draw_page(t: Dictionary, cx: float, room: float, down: bool) -> void:
	var s := 44.0 if down else 40.0
	var wide := minf(room - 6.0, 92.0 * Paper.text)
	if t.get("on", false):  # The pocket that is laid out below.
		Tray.well(self, Rect2(cx - wide * 0.5, Tray.LIP + 2.0, wide, row() - Tray.LIP - 5.0), true)
	if t.kind == "back":
		Glyphs.mark(self, "left", Vector2(cx, Tray.LIP + 24.0), 10.0, CREAM, Tray.TOP)
	elif t.picture:
		draw_texture_rect(t.picture, Rect2(cx - s * 0.5, Tray.LIP + 24.0 - s * 0.5, s, s), false)
	if t.get("new", false):
		daisy(self, Vector2(cx + 18.0, Tray.LIP + 10.0))
	draw_string(_bold, Vector2(cx - room * 0.5, Tray.LIP + 43.0 + 13.0 * Paper.text), t.name, HORIZONTAL_ALIGNMENT_CENTER, room, _fit(_bold, t.name, 15, room - 6.0), CREAM)


func _draw_thing(t: Dictionary, cx: float, up: float) -> void:
	var faint := 0.45 if t.get("short", "") != "" else 1.0
	var top := row() + purse() + 6.0
	draw_set_transform(Vector2(cx, top + PICTURE - 5.0), 0.0, Vector2(1.0, 0.26))  # What it stands on.
	draw_circle(Vector2.ZERO, 32.0 - up * 0.5, Color(Tray.WELL, 0.75 * faint), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	var s := PICTURE + up
	var y := top - up * 1.4
	if t.kind == "pouch":  # Two of what is in it, one behind the other.
		if t.behind:
			draw_texture_rect(t.behind, Rect2(cx - 38.0, y + 6.0, 50.0, 50.0), false, Color(0.78, 0.84, 0.86))
		if t.picture:
			draw_texture_rect(t.picture, Rect2(cx - 18.0, y + 16.0, 56.0, 56.0), false)
	elif t.picture:
		draw_texture_rect(t.picture, Rect2(cx - s * 0.5, y - up * 0.5, s, s), false, Color(1, 1, 1, faint))
	if t.get("new", false):
		daisy(self, Vector2(cx + 30.0, top + 8.0))
	var line := top + PICTURE + 13.0 * Paper.text
	draw_string(_bold, Vector2(cx - each() * 0.5, line), t.name, HORIZONTAL_ALIGNMENT_CENTER, each(), _fit(_bold, t.name, 16), Color(CREAM, lerpf(0.6, 1.0, faint)))
	line += 17.0 * Paper.text
	if t.has("cost"):
		Tray.cost(self, _small, Vector2(cx, line - 4.5 * Paper.text), each() - 5.0, t.cost, stuff, purse_of)
		return
	var lines := [t.under]
	var size := _fit(_small, t.under, 13)
	if ", " in t.under and _small.get_string_size(t.under, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > each() - 4.0:  # Three kinds of things take two lines.
		var cut: int = t.under.rfind(", ") + 1
		lines = [t.under.left(cut), t.under.substr(cut + 1)]
		size = _fit(_small, lines[0], 13)
	for i in lines.size():
		draw_string(_small, Vector2(cx - each() * 0.5, line + i * (size + 1)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, each(), size, SOFT)


## A small daisy pinned to whatever has only just been learnt.
static func daisy(on: CanvasItem, at: Vector2) -> void:
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		on.draw_circle(at + Vector2(cos(a), sin(a)) * 6.0, 4.2, CREAM)
	on.draw_circle(at, 4.4, Color("f0b03e"))
