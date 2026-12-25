class_name GuideNote
extends Control
## What is round the line at the top left: a glazed button with a sign for the kind of idea, dots for how far along it is,
## and the tray with a few other ideas. The foot of the tray tucks the line away
## behind the button, and a touch on that brings it back. A touch on the line or its sign goes there (play/nipper.gd), and one on the small arrow at its end brings the tray up, where an idea that names a plant, a thing or an animal has a "?" that tells about it.
## The line itself is a Label of the Hud's.

const R := 20.0
const LEFT := 12.0
const MOST := 4  ## Ideas on the cloth. More would be a list of chores.
const PIPS := 8  ## Up to this many are shown as dots, and beyond that in figures.
const ROW := 48.0  ## The least height of an idea, for a thumb.
const ASK_R := 12.5  ## The "?" itself. What can be touched is larger.
const TIDY := "tidy"  ## What at() says for the foot of the cloth.
const ALL := "all"  ## And for the line over it, which leads to the page with everything on it.

const MORE := "more"  ## And for the arrow at the end of the line.
const MORE_R := 11.5

const ASK := "ask "  ## What at() says for the "?" of an idea, before its key.

var tucked := false
var open := false
var out := 0.0  ## How far the cloth is unrolled.
var rows := []  ## {key, text, names, kind, have, need}, the first being the one at the top. They keep still while the cloth is open.
var words := {}  ## words.json, "note".
var shown := {}  ## The one at the top now, the same way.
var there := 0.0  ## How clearly any of it shows.
var goal: Label
var cue := ""  ## What a touch on the line does, in small words under it, until somebody has done that once.
var ink := Cloth.CREAM
var edge := Color("0d2230")
var top := 8.0  ## Kept clear of the notch.
var foot := 10.0  ## And of the home bar.
var tall := 844.0  ## The height of the screen.
var held := ""  ## What the finger went down on.
var _tuck := 0.0
var _lands := 0.0  ## Something has just gone into the sign.
var _said: Font
var _small: Font
var _line: Font
var _heavy: Font
var _boxes := []
var _texts: Array[TextParagraph] = []  ## The words of each idea on the cloth, with the names in them heavier.
var _tidy := Rect2()
var _all := Rect2()  ## Nothing while there is no such page.
var _has_all := false
var _box := Rect2()
var _drawn := []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_said = Paper.font("Alegreya", 700)
	_line = _said
	_heavy = Paper.font("Alegreya", 900)
	_small = Paper.font("Nunito", 750)


func middle() -> Vector2:
	return Vector2(LEFT + R, top + 8.0 + R)


## Where the words at the top begin, and how wide they may be on a screen this wide.
func words_from() -> float:
	return LEFT + R * 2.0 + 10.0


func room(wide: float) -> float:
	return wide - words_from() - 90.0


func step(dt: float, wide: float, still: bool) -> void:
	size = Vector2(wide, 0)
	if shown.is_empty():
		open = false
	out = float(open) if still else move_toward(out, float(open), dt * 5.0)
	_tuck = move_toward(_tuck, float(tucked), dt * 6.0)
	_lands = move_toward(_lands, 0.0, dt * 2.2)
	visible = there > 0.01
	if not visible:
		open = false
		out = 0.0
		return
	if out > 0.0:
		_measure(wide)
	var now := [out, _tuck, there, shown, held, goal.position, goal.size, ink, edge, wide, Paper.text, rows.size(), cue, _lands]
	if now != _drawn:
		_drawn = now.duplicate(true)
		queue_redraw()


## Words at the top fade as they are tucked away or as the cloth comes down over them.
func line_shows() -> float:
	return (1.0 - _tuck) * (1.0 - clampf(out * 3.0, 0.0, 1.0))


## The sign swells a little: what has just arrived is here now.
func land() -> void:
	_lands = 1.0


func unroll(ideas: Array, more := false) -> void:
	_has_all = more
	rows = ideas.slice(0, MOST)
	open = not rows.is_empty()


## What a touch is on: "" for nothing, "button", "line", TIDY, "cloth" or the key of an idea.
func at(p: Vector2) -> String:
	if there < 0.4:
		return ""
	if open:
		for i in _boxes.size():
			if _boxes[i].has_point(p):
				return ASK + rows[i].key if _ask_box(i).has_point(p) else rows[i].key
		if _has_all and _all.has_point(p):
			return ALL
		return TIDY if _tidy.has_point(p) else ("cloth" if _box.has_point(p) else "")
	if p.distance_to(middle()) < R + 8.0:
		return "button"
	if not tucked and Rect2(_more_at() - Vector2(18, 22), Vector2(44, 44)).has_point(p):
		return MORE
	return "line" if not tucked and _line_box().grow_individual(4, 8, 14, 10).has_point(p) else ""


## Room for a thumb at the end of an idea with a name in it, and nothing for any other.
func _ask_box(i: int) -> Rect2:
	var box: Rect2 = _boxes[i]
	return Rect2(box.end.x - 52.0, box.position.y, 52.0, box.size.y) if not rows[i].get("names", []).is_empty() else Rect2()


## The id of what a "?" is about, from what at() said.
func name_in(what: String) -> String:
	for row: Dictionary in rows:
		if ASK + row.key == what and not row.names.is_empty():
			return row.names[0].id
	return ""


## Where the rim of the tray is now.
func rim() -> float:
	return _box.position.y + _box.size.y * (1.0 - smoothstep(0.0, 1.0, out))


func covers() -> Rect2:
	var button := Rect2(middle() - Vector2.ONE * R, Vector2.ONE * R * 2.0)
	return button if tucked or open else button.merge(_line_box())


## The words themselves, and not all the room they were given.
func _line_box() -> Rect2:
	var widest := 0.0
	var points := goal.get_theme_font_size("font_size")
	if goal.get_line_count() > 1:
		widest = goal.size.x
	else:
		widest = _line.get_string_size(goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var high := goal.get_line_count() * goal.get_line_height()
	var under := 14.0 if int(shown.get("need", 0)) > 0 else (_small.get_height(Paper.pt(13)) + 3.0 if cue != "" else 0.0)
	return Rect2(goal.position, Vector2(minf(widest, goal.size.x) + 30.0, high + under))


## The middle of the arrow at the end of the line.
func _more_at() -> Vector2:
	return Vector2(_line_box().end.x - 13.0, goal.position.y + (goal.get_line_count() - 0.5) * goal.get_line_height() + 1.0)


func _measure(wide: float) -> void:
	_box = Rect2(0, 0, wide, 10)
	_boxes.clear()
	_texts.clear()
	var y := Tray.LIP + 2.0
	for i in rows.size():
		_texts.append(NameMarks.paragraph(rows[i].text, rows[i].get("names", []), _said, _heavy, Paper.pt(18), _text_room(i)))
		var high := maxf(ROW, _high(i) + 12.0)
		_boxes.append(Rect2(Tray.PAD, y, wide - Tray.PAD * 2.0, high))
		y += high
	var half := (wide - Tray.PAD * 2.0 - 8.0) * 0.5
	var low := maxf(46.0, Paper.pt(18) + 24.0)
	_all = Rect2(Tray.PAD, y + 6.0, half if _has_all else 0.0, low)
	_tidy = Rect2(_all.end.x + (8.0 if _has_all else 0.0), y + 6.0, half if _has_all else wide - Tray.PAD * 2.0, low)
	_box.size.y = _tidy.end.y + maxf(10.0, foot)
	_box.position.y = tall - _box.size.y  # The tray comes up from the foot of the screen.
	_all.position.y += _box.position.y
	_tidy.position.y += _box.position.y
	for i in _boxes.size():
		_boxes[i].position.y += _box.position.y


## An idea with a "?" at its end has less.
func _text_room(i := 0) -> float:
	return size.x - Tray.PAD * 2.0 - 58.0 - (44.0 if i < rows.size() and not rows[i].get("names", []).is_empty() else 0.0)


func _high(i: int) -> float:
	return _over_high(i) + _texts[i].get_size().y + (12.0 if int(rows[i].need) > 0 else 0.0)


func _draw() -> void:
	if shown.is_empty():
		return
	if out < 1.0:
		_draw_line()
	if out > 0.0:
		_draw_cloth()


func _draw_line() -> void:
	var clear := there * (1.0 - clampf(out * 3.0, 0.0, 1.0))
	Glyphs.button(self, shown.kind, middle(), R - 2.0 * float(held == "button") + 4.0 * sin(_lands * PI), clear)
	if _tuck > 0.0:
		_mark("right", middle() + Vector2(R + 11.0, 0), 6.0, clear * _tuck)
	var words_clear := clear * (1.0 - _tuck) * goal.modulate.a
	if words_clear <= 0.0:
		return
	var r := MORE_R - 1.5 * float(held == MORE)
	Glyphs.put(self, "dot", _more_at(), r / 20.0, Color(Cloth.CREAM, words_clear))
	Glyphs.put(self, "dot", _more_at(), (r - 1.6) / 20.0, Color(Tray.LIT, words_clear))
	Glyphs.mark(self, "down", _more_at(), r * 0.5, Color(Cloth.CREAM, words_clear), Tray.LIT)
	if cue != "" and int(shown.get("need", 0)) <= 0:
		var at := goal.position + Vector2(1, goal.get_line_count() * goal.get_line_height() + _small.get_ascent(Paper.pt(13)) + 1.0)
		draw_string_outline(_small, at, cue, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(13), 5, Color(edge, 0.6 * words_clear))
		draw_string(_small, at, cue, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(13), Color(ink, words_clear))
	_draw_pips(shown, goal.position + Vector2(1, goal.get_line_count() * goal.get_line_height() + 3.0), words_clear, ink, edge)


## The small words over an idea: who brought it up, if somebody did. What kind it is, its sign says already.
func _over(i: int) -> String:
	var from: String = rows[i].get("from", "")
	return from if _small.get_string_size(from, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(13)).x <= _text_room(i) else ""


func _over_high(i: int) -> float:
	return _small.get_height(Paper.pt(13)) if _over(i) != "" else 0.0


## A small mark that can be read on sky, sand or water.
func _mark(what: String, p: Vector2, r: float, clear: float) -> void:
	for off: Vector2 in [Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, -1.4), Vector2(0, 1.4)]:
		Glyphs.mark(self, what, p + off, r, Color(edge, 0.45 * clear), edge)
	Glyphs.mark(self, what, p, r, Color(ink, clear), edge)


func _draw_pips(of: Dictionary, p: Vector2, clear: float, full: Color, empty: Color) -> void:
	var need := int(of.need)
	if need <= 0:
		return
	if need > PIPS:
		draw_string_outline(_small, p + Vector2(0, 10), "%d of %d" % [of.have, need], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(13), 5, Color(empty, 0.6 * clear))
		draw_string(_small, p + Vector2(0, 10), "%d of %d" % [of.have, need], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(13), Color(full, clear))
		return
	for i in need:
		var c := p + Vector2(5.0 + i * 14.0, 5.0)
		Glyphs.put(self, "dot", c, 0.28, Color(empty, 0.55 * clear))
		Glyphs.put(self, "dot" if i < int(of.have) else "ring", c, 0.20, Color(full, clear))


## All the signs first, then all the words of each size, so that each lot is drawn in one go. It slides up as a whole.
func _draw_cloth() -> void:
	var clear := there
	draw_set_transform(Vector2(0, _box.size.y * (1.0 - smoothstep(0.0, 1.0, out))))
	Tray.lay(self, _box)
	for i in rows.size():
		if held == rows[i].key:
			Tray.well(self, _boxes[i].grow_individual(4, -1, 4, -1), false, true, clear)
		if i > 0:
			draw_rect(Rect2(_boxes[i].position + Vector2(54, 0), Vector2(_boxes[i].size.x - 54.0, 1.0)), Color(Cloth.CREAM, 0.13 * clear))
	if _has_all:
		Tray.well(self, _all, false, held == ALL, clear)
		Glyphs.button(self, "mind", Vector2(_all.position.x + 25.0, _all.get_center().y), 15.0, clear)
	Tray.well(self, _tidy, false, held == TIDY, clear)
	Glyphs.mark(self, "left", Vector2(_tidy.position.x + 24.0, _tidy.get_center().y), 7.5, Color(Cloth.CREAM, clear), Tray.WELL)
	var x := Tray.PAD + 54.0
	for i in rows.size():
		Glyphs.button(self, rows[i].kind, Vector2(Tray.PAD + 24.0, _boxes[i].get_center().y), R - 1.0, clear)
		if int(rows[i].need) > 0:
			_draw_pips(rows[i], Vector2(x + 1.0, _boxes[i].get_center().y + _high(i) * 0.5 - 10.0), clear, Cloth.CREAM, Cloth.DYE_DARK)
	for i in rows.size():
		if _over(i) != "":
			draw_string(_small, Vector2(x, _boxes[i].get_center().y - _high(i) * 0.5 + _small.get_ascent(Paper.pt(13))), _over(i), HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(13), Color(Cloth.THREAD, clear))
	for i in rows.size():
		var at := Vector2(x, _boxes[i].get_center().y - _high(i) * 0.5 + _over_high(i))
		_texts[i].draw(get_canvas_item(), at, Color(Cloth.CREAM, clear))
		NameMarks.underline_in(self, _texts[i], rows[i].text, rows[i].get("names", []), at, Color(Cloth.THREAD, clear))
		var ask := _ask_box(i)
		if ask.has_area():
			var r := ASK_R - 1.5 * float(held == ASK + rows[i].key)
			var c := Vector2(ask.end.x - 20.0, _boxes[i].get_center().y)
			Glyphs.put(self, "dot", c, r / 20.0, Color(Cloth.CREAM, clear))
			Glyphs.put(self, "dot", c, (r - 1.6) / 20.0, Color(Tray.LIT, clear))
			Glyphs.mark(self, "ask", c, r * 0.62, Color(Cloth.CREAM, clear), Tray.LIT)
	if _has_all:
		_foot_words(words.get(ALL, ""), _all, 46.0, clear)
	_foot_words(words.get(TIDY, ""), _tidy, 42.0, clear)
	draw_set_transform(Vector2.ZERO)


func _foot_words(says: String, box: Rect2, from: float, clear: float) -> void:
	var points := Paper.pt(17)
	while points > 11 and _said.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - from - 8.0:
		points -= 1
	draw_string(_said, Vector2(box.position.x + from, box.get_center().y + points * 0.33), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(Cloth.CREAM, clear))
