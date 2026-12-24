class_name BeckonMarks
extends Control
## The small bubbles with three dots over whoever has something new to say. See play/beckon.gd.

const MIDDLE := Vector2(0, -24)  ## From where the tail ends to the middle of the bubble.
const SIZE := Vector2(40, 26)
const PAUSE := 3.6  ## Seconds from one ripple of the dots to the next.

var still := false
var dark := 0.0
var _at := []
var _there := 0.0
var _time := 0.0
var _clear := false
var _rippled := false
var _drawn := []  ## What it looked like when it was last drawn.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func show_at(at: Array, dt: float) -> void:
	_time += dt
	if not at.is_empty():
		_at = at
	_there = move_toward(_there, float(not at.is_empty()), dt * 4.0)
	modulate.a = _there
	if _there <= 0.0 and _clear:
		return
	_clear = _there <= 0.0
	var ripples := not still and fposmod(_time, PAUSE) < 0.8  # One dot after another, and then a rest.
	if _clear or ripples or _rippled or [_at, dark, still] != _drawn:
		_rippled = ripples
		_drawn = [_at.duplicate(), dark, still]
		queue_redraw()


func _draw() -> void:
	if _there <= 0.0:
		return
	var paper := Bubble.PAPER.lerp(Bubble.NIGHT_PAPER, dark)
	for at: Vector2 in _at:
		for layer: Array in [[3.0, Color(0.02, 0.08, 0.12, 0.16), 2.0], [1.6, Bubble.RIM, 0.0], [0.0, paper, 0.0]]:
			var grown: float = layer[0]
			var s := StyleBoxFlat.new()
			s.bg_color = layer[1]
			s.set_corner_radius_all(13 + int(grown))
			var off := Vector2(0, layer[2])
			draw_style_box(s, Rect2(at + MIDDLE - SIZE * 0.5 + off, SIZE).grow(grown))
			draw_colored_polygon(PackedVector2Array([at + off + Vector2(-6 - grown, -12), at + off + Vector2(6 + grown, -12), at + off + Vector2(0, -2 + grown)]), layer[1])
		for i in 3:
			var t := fposmod(_time, PAUSE) - i * 0.14
			var up := 3.5 * sin(t / 0.42 * PI) if t > 0.0 and t < 0.42 and not still else 0.0
			draw_circle(at + MIDDLE + Vector2((i - 1) * 9.5, -up), 2.8, Bubble.INK, true, -1.0, true)
