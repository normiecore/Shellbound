class_name SkyDial
extends Control
## A little round window on the sky. The sun or moon stands where it is at that hour. Four of them lie in Settings, one for
## each time of day, and one stands at the top right while a postcard is framed. Only the light changes, never the plants or the crab.

const SIZE := 58.0
const LIGHTS := ["dawn", "day", "dusk", "night"]
const CREAM := Color("fff4dc")

var hour := 12.0
var own := true  ## Showing the player's own time of day.
var chosen := false  ## The one of the four that is showing now.
var wants := 0.0  ## Above 0 while Nipper is pointing it out.
var _press := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2.ONE * SIZE
	pivot_offset = size * 0.5


func touched() -> void:
	_press = 1.0


func _process(dt: float) -> void:
	_press = move_toward(_press, 0.0, dt * 3.5)
	scale = Vector2.ONE * (1.0 - 0.14 * sin(_press * PI) + 0.07 * wants * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)))
	if modulate.a > 0.0:
		queue_redraw()


func _sky(at: float) -> Array:
	var i := 0
	while at > Look.HOURS[i + 1][0]:
		i += 1
	var k := smoothstep(0.0, 1.0, (at - Look.HOURS[i][0]) / (Look.HOURS[i + 1][0] - Look.HOURS[i][0]))
	var out := []
	for n: int in [Look.TOP, Look.HORIZON, Look.SEA]:
		out.append(Color(Look.PALETTES[Look.HOURS[i][1]][n]).lerp(Color(Look.PALETTES[Look.HOURS[i + 1][1]][n]), k))
	return out


func _draw() -> void:
	var c := size * 0.5
	var r := SIZE * 0.5 - 3.0
	draw_circle(c + Vector2(0, 2.5), r + 2.5, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	var sky := _sky(hour)
	var night := hour > 19.9 or hour < 5.0
	# The sky in slices from top to bottom, then the sea, all drawn in one go.
	var sea_at := 0.42
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	var order := PackedInt32Array()
	for i in 24:
		var from := lerpf(-1.0, 1.0, i / 24.0)
		var to := lerpf(-1.0, 1.0, (i + 1) / 24.0) + 0.01
		var tone: Color = sky[2] if from >= sea_at else (sky[0] as Color).lerp(sky[1], smoothstep(-1.0, sea_at, from))
		var a := sqrt(maxf(0.0, 1.0 - from * from)) * r
		var b := sqrt(maxf(0.0, 1.0 - minf(to, 1.0) * minf(to, 1.0))) * r
		points.append_array([c + Vector2(-a, from * r), c + Vector2(a, from * r), c + Vector2(b + 0.1, to * r), c + Vector2(-b - 0.1, to * r)])
		tones.append_array([tone, tone, tone, tone])
		order.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, points, tones)
	# The sun crosses from 5 in the morning to 8 at night, and the moon the rest.
	var along := (hour - 5.0) / 15.0 if not night else fposmod(hour - 19.9, 24.0) / 9.1
	var at := c + Vector2(lerpf(-0.62, 0.62, along) * r, (0.34 - 0.86 * sin(clampf(along, 0.0, 1.0) * PI)) * r)
	if night:
		draw_circle(at, 7.5, Color("f4efd8"), true, -1.0, true)
		draw_circle(at + Vector2(3.4, -2.2), 6.2, (sky[0] as Color).lerp(sky[1], 0.2), true, -1.0, true)
		for s: Vector2 in [Vector2(-0.45, -0.35), Vector2(0.35, -0.55), Vector2(0.5, 0.05), Vector2(-0.15, -0.7)]:
			if (c + s * r).distance_to(at) > 11.0:
				draw_circle(c + s * r, 1.1, Color(CREAM, 0.9), true, -1.0, true)
	else:
		draw_circle(at, 11.0, Color(1.0, 0.85, 0.5, 0.35), true, -1.0, true)
		draw_circle(at, 7.6, Color("ffc94d"), true, -1.0, true)
	draw_arc(c, r, 0.0, TAU, 56, Cloth.THREAD if chosen else CREAM, 5.0 if chosen else 3.0, true)
	draw_arc(c, r - 4.0, PI * 1.12, PI * 1.42, 12, Color(1, 1, 1, 0.55), 2.2, true)  # The shine on the glaze.
