class_name SettingsFold
extends VBoxContainer
## Settings, on a cloth that folds out from the cog at the top right. The light comes first, because it is the one people
## come back for, then what can be switched, then the pages. The world stays in view, so a change of light is seen at once.
## The buttons for the light and the switches only take touches. The cloth draws all their signs, and then all their words,
## which costs a few drawings in place of a hundred.

const WIDE := 312.0
const PAD := 16.0

var out := 0.0
var still := false
var _wants := 0.0
var _chosen := ""
var _touched := {}  ## How far a time of day is pressed in.
var _lights: Array[Button] = []
var _rows: Array[Button] = []
var _gaps: Array[Control] = []
var _caption := Label.new()
var _bold := Paper.font("Alegreya", 700)


func _init() -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = MOUSE_FILTER_STOP  # A touch between two rows must not close it.


## Takes touches and says what it is to tests and to whatever reads the screen aloud, but is never drawn itself.
func _bare(says: String, high: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = says
	b.clip_text = true
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.modulate.a = 0.0
	b.pressed.connect(action)
	b.button_down.connect(queue_redraw)
	b.button_up.connect(queue_redraw)
	return b


## The four times of day, side by side. `choose` is given one of SkyDial.LIGHTS.
func add_lights(choose: Callable, caption: Label) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for light: String in SkyDial.LIGHTS:
		var b := _bare(light, SkyDial.SIZE + 10.0, func() -> void:
			_touched[light] = 1.0
			choose.call(light))
		_lights.append(b)
		row.add_child(b)
	add_child(row)
	_caption = caption
	add_child(caption)


func show_light(light: String, says: String, wants := 0.0) -> void:
	_chosen = light
	_wants = wants
	_caption.text = says
	queue_redraw()


## One switch. `says` is such as "Sound: on", and is drawn with a sign on the left and the answer on the right.
func add_switch(what: String, says: String, action: Callable) -> void:
	var b := _bare(says, 44.0, action)
	b.set_meta("sign", what)
	_rows.append(b)
	add_child(b)


func add_gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 13.0
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	_gaps.append(gap)
	add_child(gap)


func _process(dt: float) -> void:
	var was := out
	out = 1.0 if still else move_toward(out, 1.0, dt * 4.5)
	for light: String in _touched.keys():
		_touched[light] -= dt * 3.5
		if _touched[light] <= 0.0:
			_touched.erase(light)
		queue_redraw()
	if _wants > 0.0:
		queue_redraw()
	if out == was and out == 1.0 and is_equal_approx(get_meta("high", 0.0), size.y):
		return
	set_meta("high", size.y)
	queue_redraw()
	for part: Control in get_children():
		if not part.has_meta("sign"):
			part.modulate.a = _clear(part)


## Each part comes as the roll goes past it.
func _clear(part: Control) -> float:
	return clampf(((size.y + PAD * 2.0) * smoothstep(0.0, 1.0, out) - PAD - part.position.y - part.size.y) / 24.0 + 1.0, 0.0, 1.0)


func _draw() -> void:
	Glyphs.strip(self, Rect2(-PAD, -PAD, size.x + PAD * 2.0, size.y + PAD * 2.0), smoothstep(0.0, 1.0, out))
	for gap in _gaps:
		draw_rect(Rect2(0, gap.position.y + 6.0, size.x, 1.2), Color(Cloth.THREAD, 0.5 * _clear(gap)))
	for b in _rows:
		if b.is_pressed():
			draw_rect(Rect2(-6, b.position.y + 1.0, size.x + 12.0, b.size.y - 2.0), Color(Cloth.THREAD, 0.20))
	for b in _lights:
		var at := b.position + (b.get_parent() as Control).position + b.size * 0.5
		var scale := 1.0 - 0.14 * sin(_touched.get(b.text, 0.0) * PI) + 0.07 * _wants * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
		Glyphs.put(self, b.text, at, scale, Color(1, 1, 1, _clear(b.get_parent())))
		if b.text == _chosen:
			Glyphs.put(self, "chosen", at, scale, Color(1, 1, 1, _clear(b.get_parent())))
	for b in _rows:
		var off: bool = b.text.get_slice(": ", 1) in ["off", "less"]
		Glyphs.mark(self, b.get_meta("sign"), Vector2(14, b.position.y + b.size.y * 0.5), 11.0, Color(Cloth.SOFT if off else Cloth.CREAM, _clear(b)), Cloth.DYE)
	var points := Paper.pt(19)
	for b in _rows:
		var y := b.position.y + b.size.y * 0.5 + points * 0.32
		var answer := b.text.get_slice(": ", 1)
		draw_string(_bold, Vector2(38, y), b.text.get_slice(": ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(Cloth.CREAM, _clear(b)))
		draw_string(_bold, Vector2(0, y), answer, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4.0, points, Color(Cloth.SOFT if answer in ["off", "less"] else Cloth.THREAD, _clear(b)))
