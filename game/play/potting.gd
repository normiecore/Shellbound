class_name Potting
extends Control
## The potter's wheel seen close: a thumb on the clay shapes it, a row of colours glazes it, and one button keeps it. It
## lies over the whole screen while somebody sits at the wheel. What it looks like in the garden is look/models/pottery.gd,
## and the rules are in core/pottery.gd.
##
## Three small pots over the colours say what a touch is for: the whole pot, or one of its two stripes. With the whole pot
## chosen a slide shapes the clay. With a stripe chosen it moves the stripe. A colour goes on whichever is chosen.

signal changed  ## The clay is not as it was saved.
signal done
signal kept
signal turned_into  ## The clay is for something else now.
signal felt(speed: float)  ## A finger is moving the clay, for sound and wobble. Metres a second.

const CREAM := Color("fff4dc")
const THREAD := Color("e7c98c")
const DYE := Color("1f4a55")
const NIGHT := Color("0d2230")
const NAMES := {"pot": "A pot", "bowl": "A bowl", "nest": "A nest"}
const SLIP := 12.0  ## Points a finger may slide and still be a touch.
const DROP := 54.0  ## Room for one colour.
const PICK := 58.0  ## Room for one of the three pots.

var rings := []
var glaze := ""
var bands := []
var colours := []
var flowers := {}  ## The pictures of what is picked, as in the satchel.
var chosen := 0  ## 0 is the whole pot, 1 and 2 are the stripes.
var help := ""
var makes := "pot"  ## What the clay is for, one of Pottery.MAKES.
var shapes := {}  ## The clay as it was left for each of the others, so that a look at a bowl costs nobody their pot.
var could := []  ## What it could be for. With fewer than two there is nothing to choose, and nothing is shown.
var place := Callable()  ## Height on the wheel to a point on the screen.
var scale_to := 0.001  ## Metres of clay in a point of screen, at the wheel.
var closing := false
var before := ""  ## The glaze it had, while a new one runs down it.
var poured := 1.0
var _turning := 1.0  ## How far the clay has come on its way to another shape.
var _was_rings := []
var _to_rings := []
var _down := false
var _on := ""  ## What the finger came down on: clay, colours, away, keep, pick.
var _from := Vector2.ZERO
var _slid := 0.0
var _grip := 0.0  ## The ring under the finger.
var _side := 0.0  ## Which side of the pot it is on.
var _slide := 0.0  ## How far the colours are slid along.
var _shown := 0.0
var _safe := Vector2.ZERO
var _press := 0.0
var _font := Paper.font("Alegreya", 700)


func _init(clay: Dictionary, with: Array, safe: Vector2) -> void:
	rings = clay.rings
	glaze = clay.glaze
	bands = clay.bands
	colours = with
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if with.find(glaze) * DROP > 300.0:
		_slide = with.find(glaze) * DROP - 150.0


func clay() -> Dictionary:
	return Pottery.tidy({"rings": rings if _turning >= 1.0 else _to_rings, "glaze": glaze, "bands": bands})


# --- Where things are ---------------------------------------------------------------------------------------------


func colours_box() -> Rect2:
	return Rect2(0, size.y - _safe.y - 66.0, size.x, 66.0)


func picks_box() -> Rect2:
	return Rect2(10, colours_box().position.y - 66.0, PICK * 3.0, 62.0)


func pick_middle(i: int) -> Vector2:
	return picks_box().position + Vector2(PICK * (i + 0.5), 31.0)


func keep_box() -> Rect2:
	var wide := maxf(130.0, _font.get_string_size("Keep it", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(22)).x + 44.0)
	return Rect2(size.x - wide - 14.0, picks_box().position.y + 4.0, wide, 54.0)


## What it is for, as a row of words over the pots.
func makes_box() -> Rect2:
	return Rect2(10, picks_box().position.y - 52.0, minf(size.x - 20.0, 318.0), 44.0) if could.size() > 1 else Rect2(picks_box().position, Vector2.ZERO)


func make_box(i: int) -> Rect2:
	var all := makes_box()
	return Rect2(all.position + Vector2(all.size.x / could.size() * i, 0), Vector2(all.size.x / could.size(), all.size.y)).grow_individual(-3, 0, -3, 0)


func tray_top() -> float:
	return makes_box().position.y - Tray.LIP - 6.0


## The button that puts the clay down as it is, over the corner as on every tray.
func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## Turns the clay into something else, which can be seen at once: it is drawn into that shape. What was made of it before
## comes back when that is chosen again. A lump nobody has touched yet takes the shape of whatever is chosen, "A pot" too.
func make(what: String) -> void:
	if what not in could:
		return
	var now: Array = clay().rings
	var raw: bool = now == Pottery.tidy({}).rings
	if what == makes and not raw:
		return
	if not raw:
		shapes[makes] = now
	makes = what
	_was_rings = rings
	_to_rings = shapes.get(what, Pottery.form(what))
	shapes.erase(what)
	_turning = 0.0
	turned_into.emit()
	changed.emit()


func colour_middle(i: int) -> Vector2:
	return Vector2(12.0 + DROP * (i + 0.5) - _slide, colours_box().position.y + 31.0)


func _widest() -> float:
	return maxf(0.0, colours.size() * DROP + 24.0 - size.x)


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		elif event.canceled:  # The phone has taken the finger away.
			_down = false
			_press = 0.0
		elif _down:
			_end(event.position)
	elif event is InputEventMouseMotion and _down:
		_move(event.position, event.relative)


func _begin(at: Vector2) -> void:
	_down = true
	_from = at
	_slid = 0.0
	_side = 0.0
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		_on = "close"
	elif colours_box().has_point(at):
		_on = "colours"
	elif picks_box().has_point(at):
		_on = "pick"
	elif makes_box().has_point(at):
		_on = "makes"
	elif keep_box().grow(6).has_point(at):
		_on = "keep"
		_press = 1.0
	elif at.y > tray_top():
		_on = "tray"
	else:
		var foot: Vector2 = place.call(0.0)
		var tall := Pottery.height(rings)
		var y := (foot.y - at.y) * scale_to
		_grip = Pottery.ring_at(rings, clampf(y, 0.0, tall))
		var wide := Pottery.wide_at(Pottery.outline(rings, 24), clampf(y, 0.0, tall)) / scale_to
		var off := at.x - foot.x
		_side = signf(off) if absf(off) > 16.0 else 0.0
		_on = "clay" if absf(off) < wide + 46.0 and y > -44.0 * scale_to and y < tall + 50.0 * scale_to else "away"


func _move(at: Vector2, by: Vector2) -> void:
	_slid = maxf(_slid, at.distance_to(_from))
	if _slid < SLIP * 0.5:
		return
	if _from.y > tray_top() and at.y - _from.y > Tray.PULLED and at.y - _from.y > absf(at.x - _from.x) * 1.2:
		_down = false
		_press = 0.0
		done.emit()
		return
	match _on:
		"colours": _slide = clampf(_slide - by.x, 0.0, _widest())
		"clay", "away":  # A slide that begins beside the clay is still meant for it.
			_on = "clay"
			if chosen > 0:
				_move_stripe(-by.y * scale_to / Pottery.height(rings))
			else:
				_shape(by)


func _shape(by: Vector2) -> void:
	_arrive()
	if _side == 0.0 and absf(by.x) > 0.5:  # From the middle, either way is out.
		_side = signf(by.x)
	# Mostly sideways is meant to be all sideways, and the same for up.
	if absf(by.x) > absf(by.y) * 1.6:
		by.y *= 0.25
	elif absf(by.y) > absf(by.x) * 1.6:
		by.x *= 0.25
	rings = Pottery.push(rings, _grip, -by.y * scale_to, by.x * _side * scale_to)
	if makes != "pot":
		rings = Pottery.low(rings)
	help = ""
	felt.emit(by.length() * scale_to)
	changed.emit()


## The clay has the shape it was on its way to.
func _arrive() -> void:
	if _turning < 1.0:
		_turning = 1.0
		rings = _to_rings


func _move_stripe(up: float) -> void:
	bands[chosen - 1][0] = clampf(bands[chosen - 1][0] + up, Pottery.BAND_AT[0], Pottery.BAND_AT[1])
	help = ""
	changed.emit()


func _end(at: Vector2) -> void:
	_down = false
	_press = 0.0
	if _slid >= SLIP:
		return
	match _on:
		"colours":
			var i := floori((at.x + _slide - 12.0) / DROP)
			if i >= 0 and i < colours.size():
				_paint(colours[i])
		"pick": _choose(clampi(floori((at.x - picks_box().position.x) / PICK), 0, 2))
		"makes": make(could[clampi(floori((at.x - makes_box().position.x) / makes_box().size.x * could.size()), 0, could.size() - 1)])
		"keep": kept.emit()
		"away", "close": done.emit()
		"clay":
			if chosen > 0:  # A touch puts the stripe there.
				_move_stripe((place.call(0.0).y - at.y) * scale_to / Pottery.height(rings) - bands[chosen - 1][0])


func _paint(colour: String) -> void:
	if chosen > 0:
		bands[chosen - 1][1] = colour
	elif colour != glaze:
		before = glaze
		glaze = colour
		poured = 0.0
	changed.emit()


## A stripe that isn't there yet comes with the first touch, in a colour that shows. One more touch takes it off.
func _choose(i: int) -> void:
	if i == 0:
		chosen = 0
	elif i > bands.size():
		var shows: Array = [Pottery.WHITE, "", "pigface"].filter(func(c: String) -> bool: return c != glaze and bands.all(func(b: Array) -> bool: return b[1] != c))
		var free: Array = [0.66, 0.42].filter(func(at: float) -> bool: return bands.all(func(b: Array) -> bool: return absf(b[0] - at) > 0.12))
		bands.append([free[0], shows[0]])
		chosen = bands.size()
	elif i == chosen:
		bands.remove_at(i - 1)
		chosen = 0
	else:
		chosen = i
	changed.emit()


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	if _turning < 1.0:
		_turning = minf(1.0, _turning + dt / 0.55)
		rings = _to_rings if _turning >= 1.0 else Pottery.between(_was_rings, _to_rings, smoothstep(0.0, 1.0, _turning))
		changed.emit()
	if poured < 1.0:
		poured = minf(1.0, poured + dt / 0.40)
		changed.emit()
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	Glyphs.closer(self, closer(), "down")
	for i in 3:
		_draw_pick(i)
	for i in could.size() if could.size() > 1 else 0:
		var box := make_box(i)
		var on: bool = could[i] == makes
		Tray.well(self, box, on)
		var points := Paper.pt(19)
		while points > 11 and _font.get_string_size(NAMES[could[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 14.0:
			points -= 1
		draw_string(_font, Vector2(box.position.x, box.get_center().y + points * 0.32), NAMES[could[i]], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, CREAM)
	for i in colours.size():
		var at := colour_middle(i)
		if at.x < -DROP or at.x > size.x + DROP:
			continue
		var on: bool = colours[i] == (glaze if chosen == 0 else bands[chosen - 1][1])
		var c := Pottery.colour(colours[i])
		draw_circle(at + Vector2(0, 2), 21.0, Color(0, 0, 0, 0.30), true, -1.0, true)
		if on:
			draw_circle(at, 25.0, CREAM, true, -1.0, true)
			draw_circle(at, 22.0, NIGHT, true, -1.0, true)
		draw_circle(at, 19.0, c.darkened(0.22), true, -1.0, true)
		draw_circle(at - Vector2(0, 1.2), 17.5, c, true, -1.0, true)
		draw_circle(at + Vector2(-5.5, -7.0), 3.6, Color(1, 1, 1, 0.55), true, -1.0, true)
		if flowers.get("gift:" + colours[i]):  # The flower it comes from: two colours can look the same to somebody.
			draw_circle(at - Vector2(0, 0.8), 12.0, Pottery.behind_flower(colours[i]), true, -1.0, true)
			draw_texture_rect(flowers["gift:" + colours[i]], Rect2(at - Vector2(13.0, 14.0), Vector2(26, 26)), false)
	var keep := keep_box()
	Tray.well(self, keep, true, _press > 0.0)
	var letters := Paper.pt(22)
	draw_string(_font, Vector2(keep.position.x, keep.get_center().y + letters * 0.32), "Keep it", HORIZONTAL_ALIGNMENT_CENTER, keep.size.x, letters, CREAM)
	if help != "":
		var points := Paper.pt(20)
		var wide := size.x - 50.0 - Tray.CLOSER * 2.0
		var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
		var from := Vector2(30.0 + Tray.CLOSER * 2.0 if Tray.left else 20.0, tray_top() - 14.0 - high + _font.get_ascent(points))
		draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 6, Color(NIGHT, 0.7))
		draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, CREAM)


## The pot as it is now, small: all of it, or only one stripe of it.
func _draw_pick(i: int) -> void:
	var at := pick_middle(i)
	if chosen == i:
		draw_circle(at, 28.0, THREAD, true, -1.0, true)
		draw_circle(at, 25.5, DYE, true, -1.0, true)
	else:
		draw_circle(at, 26.0, Color(DYE, 0.75), true, -1.0, true)
	var line := Pottery.outline(rings, 20)
	var by := minf(34.0 / Pottery.height(rings), 17.0 / Pottery.widest(rings))
	var foot := at + Vector2(0, Pottery.height(rings) * by * 0.5)
	var there := i == 0 or i <= bands.size()
	var body := Color(CREAM, 0.30 if there else 0.16)
	if i == 0:
		body = Pottery.colour(glaze)
	draw_colored_polygon(_slice(line, foot, by, 0.0, 1.0), body)
	if i > 0:
		var where: float = bands[i - 1][0] if there else [0.66, 0.42][i - 1]
		draw_colored_polygon(_slice(line, foot, by, where - 0.09, where + 0.09), Pottery.colour(bands[i - 1][1]) if there else Color(CREAM, 0.45))


func _slice(line: PackedVector2Array, foot: Vector2, by: float, low: float, high: float) -> PackedVector2Array:
	var tall := line[-1].y
	var right := PackedVector2Array()
	var left := PackedVector2Array()
	for k in 13:
		var y := clampf(lerpf(low, high, k / 12.0), 0.0, 1.0) * tall
		var x := Pottery.wide_at(line, y)
		right.append(foot + Vector2(x, -y) * by)
		left.append(foot + Vector2(-x, -y) * by)
	left.reverse()
	return right + left
