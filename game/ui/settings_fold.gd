class_name SettingsFold
extends VBoxContainer
## Settings, on a cloth that folds out from the cog at the top right. The light comes first, because it is the one people
## come back for, then what can be switched, then the pages. The world stays in view, so a change of light is seen at once.

const WIDE := 312.0
const PAD := 16.0

var out := 0.0
var still := false
var _lights: Array[SkyDial] = []
var _caption := Label.new()


## One switch. Its text is "Sound: on", and it is drawn with a sign on the left and the answer on the right.
class Row extends Button:
	var what := ""

	func _init(about: String, says: String, action: Callable) -> void:
		what = about
		text = says
		focus_mode = FOCUS_NONE
		custom_minimum_size = Vector2(0, 44)
		size_flags_horizontal = SIZE_EXPAND_FILL
		clip_text = true
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)  # Kept as its text for whatever reads the screen aloud.
		pressed.connect(action)

	func _draw() -> void:
		var bold := Paper.font("Alegreya", 700)
		var points := Paper.pt(19)
		var y := size.y * 0.5 + points * 0.32
		if button_pressed or is_pressed():
			draw_rect(Rect2(-6, 1, size.x + 12, size.y - 2), Color(Cloth.THREAD, 0.20))
		var answer := text.get_slice(": ", 1)
		Glyphs.mark(self, what, Vector2(14, size.y * 0.5), 11.0, Cloth.SOFT if answer in ["off", "less"] else Cloth.CREAM, Cloth.DYE)
		draw_string(bold, Vector2(38, y), text.get_slice(": ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, points, Cloth.CREAM)
		draw_string(bold, Vector2(0, y), answer, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4.0, points, Cloth.SOFT if answer in ["off", "less"] else Cloth.THREAD)


func _init() -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = MOUSE_FILTER_STOP  # A touch between two rows must not close it.


## The four times of day, side by side. `choose` is given one of SkyDial.LIGHTS.
func add_lights(choose: Callable, caption: Label) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for light: String in SkyDial.LIGHTS:
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.text = light
		b.clip_text = true
		b.custom_minimum_size = Vector2(0, SkyDial.SIZE + 10.0)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(state, Color.TRANSPARENT)
		var dial := SkyDial.new()
		dial.hour = Look.hour_of(light)
		dial.name = "dial"
		b.add_child(dial)
		b.resized.connect(func() -> void: dial.position = (b.size - Vector2.ONE * SkyDial.SIZE) * 0.5)
		b.pressed.connect(func() -> void:
			dial.touched()
			choose.call(light))
		_lights.append(dial)
		row.add_child(b)
	add_child(row)
	_caption = caption
	add_child(caption)


func show_light(light: String, says: String, wants := 0.0) -> void:
	for i in _lights.size():
		_lights[i].chosen = SkyDial.LIGHTS[i] == light
		_lights[i].wants = wants
	_caption.text = says


func add_gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 13.0
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	gap.draw.connect(func() -> void: gap.draw_line(Vector2(0, 6.5), Vector2(gap.size.x, 6.5), Color(Cloth.THREAD, 0.5), 1.2))
	add_child(gap)


func _process(dt: float) -> void:
	var was := out
	out = 1.0 if still else move_toward(out, 1.0, dt * 4.5)
	if out == was and out == 1.0 and is_equal_approx(get_meta("high", 0.0), size.y):
		return
	set_meta("high", size.y)
	queue_redraw()
	var down := (size.y + PAD * 2.0) * smoothstep(0.0, 1.0, out)
	for part: Control in get_children():
		part.modulate.a = clampf((down - PAD - part.position.y - part.size.y) / 24.0 + 1.0, 0.0, 1.0)


func _draw() -> void:
	Glyphs.strip(self, Rect2(-PAD, -PAD, size.x + PAD * 2.0, size.y + PAD * 2.0), smoothstep(0.0, 1.0, out))
