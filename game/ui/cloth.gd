class_name Cloth
extends Control
## What the satchel holds, laid out on a woven cloth. Slide sideways to look along it, pull a thing up to lift it out.

const DYE := Color("1f4a55")
const DYE_DARK := Color("173a45")
const THREAD := Color("e7c98c")
const CREAM := Color("fff4dc")
const SOFT := Color("a9c9c4")

var open := false
var out := 0.0  ## 0 is rolled up, 1 is laid out.
var slide := 0.0
var glide := 0.0  ## How fast it is still sliding after a flick, so the far end of a full satchel is one or two flicks away.
var things := []  ## Dictionaries: kind, id, picture, under, name and, for what can't be made yet, short.
var piles := []  ## [picture, count] for each material.
var held := -1
var pages := []  ## The same, for the books and Settings. They keep their place along the top while everything else slides.
var page_held := -1
var page_slide := 0.0  ## How far the pages are slid along, when there are more of them than fit.
var _bold: Font
var _small: Font
var _nudge := 0.0
var _nudged := -1


## Room for one thing along the cloth, and the height of it all. Both grow with the words.
static func each() -> float:
	return 104.0 * Paper.text


static func tall() -> float:
	return 166.0 + 40.0 * Paper.text


## Height of the row of pages. A cloth laid out for a job has none.
func row() -> float:
	return 50.0 + 18.0 * Paper.text if not pages.is_empty() else 0.0


func height() -> float:
	return tall() + row()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_bold = Paper.font("Alegreya", 700)
	_small = Paper.font("Nunito", 750)


func widest() -> float:
	return maxf(0.0, things.size() * each() + 24.0 - size.x)


func at_point(p: Vector2) -> int:
	var q := p - position
	if q.y < 62.0 + row():
		return -1
	var i := floori((q.x + slide - 12.0) / each())
	return i if i >= 0 and i < things.size() else -1


## Middle of one thing on the cloth, on the screen.
func middle_of(i: int) -> Vector2:
	return position + Vector2(12.0 + (i + 0.5) * each() - slide, 110.0 + row())


## Which of the counts of wood, stone and grass is under a touch, or -1.
func pile_at(p: Vector2) -> int:
	var q := p - position
	var i := floori((q.x - 10.0) / pile_room())
	return i if q.y >= 8.0 + row() and q.y < 58.0 + row() and i >= 0 and i < piles.size() else -1


## The room one count has. They move together once other materials have been found.
func pile_room() -> float:
	return minf(60.0 + 24.0 * Paper.text, (size.x - 20.0) / maxi(1, piles.size()))


## The room one page has. They share the width until they would be too narrow to read, and slide from there on.
func page_room() -> float:
	return maxf(size.x / maxi(1, pages.size()), 68.0 * Paper.text)


func widest_pages() -> float:
	return maxf(0.0, page_room() * pages.size() - size.x)


func page_at(p: Vector2) -> int:
	var q := p - position
	if pages.is_empty() or q.y < -4.0 or q.y > 6.0 + row():
		return -1
	return clampi(floori((q.x + page_slide) / page_room()), 0, pages.size() - 1)


func middle_of_page(i: int) -> Vector2:
	return position + Vector2(page_room() * (i + 0.5) - page_slide, 8.0 + row() * 0.5)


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
	var h := size.y
	# A shadow on the world, then the cloth itself with a turned, uneven edge.
	var deep := Color(0.02, 0.06, 0.10, 0.42)
	draw_polygon([Vector2(0, -26), Vector2(w, -26), Vector2(w, 8), Vector2(0, 8)], [Color(deep, 0), Color(deep, 0), deep, deep])
	var edge := PackedVector2Array()
	for i in 27:
		edge.append(Vector2(w * i / 26.0, 3.0 + 2.4 * sin(i * 0.9) + 1.3 * sin(i * 2.3)))
	var body := edge.duplicate()
	body.append(Vector2(w, h))
	body.append(Vector2(0, h))
	draw_colored_polygon(body, DYE)
	for i in int(h / 3.0):  # Weave.
		draw_line(Vector2(0, 9 + i * 3.0), Vector2(w, 9 + i * 3.0), Color(DYE_DARK, 0.42 if i % 2 else 0.18), 1.0)
	for y: float in [12.0 + row(), 50.0 + row()]:
		draw_line(Vector2(0, y), Vector2(w, y), Color(THREAD, 0.75), 1.6)
	draw_polyline(edge, THREAD, 2.4, true)
	page_slide = clampf(page_slide, 0.0, widest_pages())
	for i in pages.size():
		_draw_page(pages[i], page_room() * (i + 0.5) - page_slide, page_room(), page_held == i)
	draw_set_transform(Vector2(0, row()))
	var px := 18.0
	var close := pile_room() < 60.0 + 24.0 * Paper.text
	var side := minf(42.0, pile_room() * 0.54)
	if close:
		px = 14.0
	for pile: Array in piles:
		if pile[0]:
			draw_texture_rect(pile[0], Rect2(px - 4, 30.0 - side * 0.5, side, side), false)
		draw_string(_small, Vector2(px + side - 4, 37), str(pile[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _fit(_small, str(pile[1]), 17, pile_room() - side + 2.0), CREAM)
		px += pile_room()
	for i in things.size():
		var cx := 12.0 + i * each() - slide + each() * 0.5
		if cx > -each() and cx < w + each():
			_draw_thing(things[i], cx + (6.0 * sin(_nudge * 18.0) * _nudge if i == _nudged else 0.0), 12.0 if held == i else 0.0)
	draw_set_transform(Vector2.ZERO)


## The largest size, up to the one asked for, at which these words fit in one thing's room.
func _fit(font: Font, words: String, wanted: float, room := each()) -> int:
	var points := Paper.pt(wanted)
	while points > 11 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room - 4.0:
		points -= 1
	return points


func _draw_page(t: Dictionary, cx: float, room: float, down: bool) -> void:
	var s := 52.0 if down else 46.0
	if t.get("on", false):  # The pocket that is laid out below.
		draw_colored_polygon(PackedVector2Array([Vector2(cx - room * 0.5 + 2, 7), Vector2(cx + room * 0.5 - 2, 7), Vector2(cx + room * 0.5 - 2, row() + 11), Vector2(cx - room * 0.5 + 2, row() + 11)]), Color(THREAD, 0.20))
	if t.get("new", false):
		daisy(self, Vector2(cx + 19.0, 14.0))
	if t.picture:
		draw_texture_rect(t.picture, Rect2(cx - s * 0.5, 31.0 - s * 0.5, s, s), false)
	draw_string(_bold, Vector2(cx - room * 0.5, 50.0 + 13.0 * Paper.text), t.name, HORIZONTAL_ALIGNMENT_CENTER, room, _fit(_bold, t.name, 15, room - 8.0), CREAM)


func _draw_thing(t: Dictionary, cx: float, up: float) -> void:
	var faint := 0.42 if t.get("short", "") != "" else 1.0
	draw_set_transform(Vector2(cx + 3, 141 + row()), 0.0, Vector2(1.0, 0.30))
	for r: float in [40.0, 34.0, 27.0]:
		draw_circle(Vector2.ZERO, r - up * 0.5, Color(0.02, 0.07, 0.09, 0.20 * faint))
	draw_set_transform(Vector2(0, row()))
	var s := 98.0 + up
	if t.kind == "pouch":  # Two of what is in it, one behind the other.
		if t.behind:
			draw_texture_rect(t.behind, Rect2(cx - 48.0, 58.0 - up * 1.4, 62.0, 62.0), false, Color(0.78, 0.84, 0.86))
		if t.picture:
			draw_texture_rect(t.picture, Rect2(cx - 20.0, 72.0 - up * 1.4, 70.0, 70.0), false)
	elif t.picture:
		draw_texture_rect(t.picture, Rect2(cx - s * 0.5, 102.0 - s * 0.5 - up * 1.4, s, s), false, Color(1, 1, 1, faint))
	if t.get("new", false):
		daisy(self, Vector2(cx + 36.0, 66.0))
	draw_string(_bold, Vector2(cx - each() * 0.5, 158.0 + 14.0 * Paper.text), t.name, HORIZONTAL_ALIGNMENT_CENTER, each(), _fit(_bold, t.name, 16), Color(CREAM, lerpf(0.55, 1.0, faint)))
	var lines := [t.under]
	var size := _fit(_small, t.under, 14)
	if ", " in t.under and _small.get_string_size(t.under, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > each() - 4.0:  # Three kinds of things take two lines.
		var cut: int = t.under.rfind(", ") + 1
		lines = [t.under.left(cut), t.under.substr(cut + 1)]
		size = _fit(_small, lines[0], 13)
	for i in lines.size():
		draw_string(_small, Vector2(cx - each() * 0.5, 158.0 + 33.0 * Paper.text + i * (size + 1)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, each(), size, SOFT)


## A small daisy pinned to whatever has only just been learnt.
static func daisy(on: CanvasItem, at: Vector2) -> void:
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		on.draw_circle(at + Vector2(cos(a), sin(a)) * 6.0, 4.2, CREAM)
	on.draw_circle(at, 4.4, Color("f0b03e"))
