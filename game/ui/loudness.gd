class_name Loudness
extends HSlider
## How loud one part of the sound is, on the tray: its sign, its name and a groove with a bead in it, all in one row. The
## whole row can be dragged and is heard at once. At the very left that part is off.

const HIGH := 50.0
const BEAD := 11.0

var glyph := ""
var says := ""
var _bold := Paper.font("Alegreya", 700)


func _init(what := "", called := "", now := 1.0) -> void:
	glyph = what
	says = called
	min_value = 0.0
	max_value = 1.0
	step = 0.05
	value = now
	scrollable = false
	focus_mode = FOCUS_NONE
	custom_minimum_size = Vector2(0, HIGH + 20.0 * (Paper.text - 1.0))
	size_flags_horizontal = SIZE_EXPAND_FILL
	for part: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(part, StyleBoxEmpty.new())
	var nothing := PlaceholderTexture2D.new()  # Nothing of its own is drawn, and the bead is right under the finger.
	nothing.size = Vector2.ONE
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(part, nothing)
	value_changed.connect(func(_v: float) -> void: queue_redraw())


## Where the groove begins and ends. The words before it need more room when they are large.
func groove() -> Vector2:
	return Vector2(52.0 + 66.0 * Paper.text, size.x - BEAD - 12.0)


func bead_at() -> Vector2:
	return Vector2(lerpf(groove().x, groove().y, value), size.y * 0.5)


## Not the usual way, which takes the whole width as the groove.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			drag_started.emit()
			_to(event.position.x)
		else:
			drag_ended.emit(true)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		accept_event()
		_to(event.position.x)


func _to(x: float) -> void:
	value = clampf(inverse_lerp(groove().x, groove().y, x), 0.0, 1.0)


func _draw() -> void:
	var off := value <= 0.0
	var ink := Cloth.SOFT if off else Cloth.CREAM
	var mid := size.y * 0.5
	Tray.well(self, Rect2(Vector2.ZERO, size), false, false)
	Glyphs.mark(self, glyph, Vector2(24, mid), 10.0, ink, Tray.WELL)
	draw_string(_bold, Vector2(44, mid + 5.0 * Paper.text), says, HORIZONTAL_ALIGNMENT_LEFT, groove().x - 52.0, Paper.pt(15), ink)
	var from := Vector2(groove().x, mid)
	var to := Vector2(groove().y, mid)
	draw_line(from, to, Color(Tray.RIM, 0.25), 5.0, true)
	if not off:
		draw_line(from, bead_at(), Tray.CLAY, 5.0, true)
	draw_circle(bead_at(), BEAD, Tray.RIM, true, -1.0, true)
	draw_circle(bead_at(), BEAD - 2.5, Tray.WELL if off else Tray.LIT, true, -1.0, true)
