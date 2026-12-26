class_name MealSign
extends Control
## The bowl over the satchel while a meal is still doing somebody good. Its steam thins as that wears off, and then
## it is gone. No number and no clock: nobody has to hurry, and nothing happens when it ends. A touch says what it does.

const SIZE := 48.0
const R := 22.0  ## Of the glazed dish it stands on, the same as under every other thing on the screen that can be touched.
const WISPS := 3

var picture: Texture2D
var left := 0.0  ## How much of the meal is left, 1 to 0.
var still := false  ## The player wants less movement, so the steam stands.
var _time := 0.0
var _pop := 0.0


func _init() -> void:
	size = Vector2.ONE * SIZE
	pivot_offset = Vector2(SIZE * 0.5, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	modulate.a = 0.0


## `shows` is how much of the satchel under it can be seen.
func step(dt: float, shows: float, satchel: Rect2) -> void:
	modulate.a = minf(shows, move_toward(modulate.a, float(left > 0.0), dt * 3.0))
	visible = modulate.a > 0.0
	if not visible:
		return
	_pop = move_toward(_pop, 0.0, dt * 3.0)
	scale = Vector2.ONE * (1.0 + 0.18 * sin(_pop * PI))
	position = (satchel.position + Vector2((satchel.size.x - SIZE) * 0.5, 2.0 - SIZE)).round()
	if not still:
		_time += dt
	queue_redraw()


## It has just helped, or has just been eaten.
func pop() -> void:
	_pop = 1.0


func has(at: Vector2) -> bool:
	return modulate.a > 0.4 and Rect2(position, size).has_point(at)


func _draw() -> void:
	var middle := Vector2.ONE * SIZE * 0.5
	Glyphs.disc(self, middle, R)
	if picture:  # It is painted the first time it is asked for, which takes a moment.
		draw_texture_rect(picture, Rect2(middle - Vector2(19.0, 17.0), Vector2.ONE * 38.0), false)
	var wisps := clampi(ceili(left * WISPS), 1, WISPS)
	for i in wisps:
		var x := middle.x + (i - (wisps - 1) * 0.5) * 8.0
		var line := PackedVector2Array()
		for k in 9:
			var up := k / 8.0
			line.append(Vector2(x + 2.4 * sin(up * 5.0 + _time * 1.6 + i * 1.9), middle.y - 5.0 - up * 25.0))
		for k in 8:
			var strong := sin((k + 0.5) / 8.0 * PI)
			draw_line(line[k], line[k + 1], Color(Hud.NIGHT, 0.25 * strong), 4.4, true)
			draw_line(line[k], line[k + 1], Color(Hud.CREAM, strong), 2.4, true)
