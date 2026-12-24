class_name Postcard
extends Control
## A postcard, drawn in its own units so that the one on the screen and the one that is sent are the same drawing.
## With no picture the window is left open, and the world shows through it.

const CARD := Vector2(360, 480)
const WINDOW := Rect2(22, 22, 316, 380)
const RING := 14.0  ## How wide the pattern round the edge is.
const GAP := 6.0  ## Between then and now.
const STRIP := 0.36  ## Where the strip begins that each of them shows, down the picture.
const THEN_NOW := ["Then", "Now"]
const INK := Color("1d3a52")
const CREAM := Color("fff4dc")
## Card, pattern and second pattern colours round the edge, then the paper inside it and the ink on that.
const BORDERS := {
	"plain": ["f3e6c8", "c9a86a", "c9a86a", "fdf6e6", "1d3a52"],
	"waves": ["33549a", "f4ead2", "8fb0d8", "fdf6e6", "25407a"],
	"rope": ["2f6f78", "e7c98c", "b98f52", "fdf6e6", "1f4a55"],
	"shells": ["f2b8a0", "fdf6e6", "d9694a", "fdf6e6", "7a3b30"],
	"stars": ["16244a", "ffd98a", "8fa3d8", "1d2d57", "fff4dc"],
	"ferns": ["2c5b3c", "9cc46a", "5f9d4c", "f8f5e2", "234a31"],
	"ice": ["bfe0e8", "ffffff", "7fb4c8", "f7fbfb", "2f5f78"],
}

var border := "plain":
	set(to):
		border = to
		queue_redraw()
var words := "":  ## What it says, along the bottom.
	set(to):
		words = to
		queue_redraw()
var under := "":  ## Where and when, or who and, on a line of its own, when. Smaller.
	set(to):
		under = to
		queue_redraw()
var friend_code := "":  ## Goes under the name of the game when there is one. See core/visits.gd.
	set(to):
		friend_code = to
		queue_redraw()
var picture: Texture2D:
	set(to):
		picture = to
		queue_redraw()
var before: Texture2D:  ## The same view as it was long ago. With it the picture is in two halves, then over now.
	set(to):
		before = to
		queue_redraw()
var backdrop := false  ## Paints a calm shore behind a picture that is see-through round its edges.
var _bold := Paper.font("Alegreya", 700)
var _small := Paper.font("Nunito", 750)
var _icon: Texture2D = load("res://icon.png")


func _init() -> void:
	size = CARD
	custom_minimum_size = CARD
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Array = BORDERS[border].map(func(hex: String) -> Color: return Color(hex))
	var hole := WINDOW
	if backdrop:
		_shore()
	if picture and before:
		_two(hole, c)
	elif picture:
		draw_texture_rect(picture, hole, false)
	# Card, then paper, each as four strips round the window.
	_frame(Rect2(Vector2.ZERO, CARD), hole, c[0])
	_frame(Rect2(Vector2.ONE * RING, CARD - Vector2.ONE * RING * 2.0), hole, c[3])
	_pattern(c)
	draw_rect(Rect2(Vector2.ONE * RING, CARD - Vector2.ONE * RING * 2.0), Color(c[2], 0.7), false, 1.0)
	draw_rect(hole.grow(0.5), Color(c[4], 0.55), false, 1.0)
	_write(c[4])


## Both cut to the same broad strip, a little below the middle, where the ground is.
func _two(hole: Rect2, c: Array) -> void:
	var high := (hole.size.y - GAP) * 0.5
	var tops := [hole.position.y, hole.position.y + high + GAP]
	for i in 2:
		var from: Texture2D = [before, picture][i]
		var whole := from.get_size()
		var at := Rect2(hole.position.x, tops[i], hole.size.x, high)
		draw_texture_rect_region(from, at, Rect2(0, whole.y * STRIP, whole.x, whole.y * high / hole.size.y))
		var said: String = THEN_NOW[i]
		var wide := _bold.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18.0
		draw_rect(Rect2(at.position.x, at.end.y - 22.0, wide, 22.0), c[3])
		draw_string(_bold, Vector2(at.position.x + 9.0, at.end.y - 6.5), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c[4])
	draw_rect(Rect2(hole.position.x, hole.position.y + high, hole.size.x, GAP), c[3])


func _frame(outer: Rect2, hole: Rect2, color: Color) -> void:
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, hole.position.y - outer.position.y)), color)
	draw_rect(Rect2(outer.position.x, hole.end.y, outer.size.x, outer.end.y - hole.end.y), color)
	draw_rect(Rect2(outer.position.x, hole.position.y, hole.position.x - outer.position.x, hole.size.y), color)
	draw_rect(Rect2(hole.end.x, hole.position.y, outer.end.x - hole.end.x, hole.size.y), color)


## Words on the left, the game on the right.
func _write(ink: Color) -> void:
	var middle := (WINDOW.end.y + CARD.y - RING) * 0.5
	var mark := 30.0
	var name_wide := _bold.get_string_size(GameName.text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var code_wide := _small.get_string_size(friend_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x if friend_code != "" else 0.0
	var right := WINDOW.end.x - maxf(name_wide, code_wide)
	_round_picture(_icon, Rect2(right - mark - 7.0, middle - mark * 0.5, mark, mark), 7.0)
	draw_string(_bold, Vector2(right, middle + (4.5 if friend_code == "" else -2.0)), GameName.text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	if friend_code != "":
		draw_string(_small, Vector2(right, middle + 12.0), friend_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(ink, 0.8))
	var room := right - mark - 7.0 - 12.0 - WINDOW.position.x
	var lines := under.split("\n")
	var up := 7.0 * (lines.size() - 1)
	if words != "":
		var big := _fitting(_bold, words, room, 21, 12)
		draw_string(_bold, Vector2(WINDOW.position.x, middle - 1.0 - up), words, HORIZONTAL_ALIGNMENT_LEFT, room, big, ink)
	for i in lines.size():
		var small := _fitting(_small, lines[i], room, 12, 8)
		draw_string(_small, Vector2(WINDOW.position.x, middle + (16.0 if words != "" else 4.5) - up + 14.0 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, room, small, Color(ink, 0.8))


func _fitting(font: Font, text: String, room: float, most: int, least: int) -> int:
	var at := most
	while at > least and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, at).x > room:
		at -= 1
	return at


func _round_picture(texture: Texture2D, at: Rect2, radius: float) -> void:
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	for corner in 4:
		var middle := Vector2(at.end.x - radius if corner in [0, 3] else at.position.x + radius, at.end.y - radius if corner in [0, 1] else at.position.y + radius)
		for i in 7:
			var p := middle + Vector2.from_angle(corner * PI * 0.5 + i / 6.0 * PI * 0.5) * radius
			points.append(p)
			spots.append((p - at.position) / at.size)
	draw_colored_polygon(points, Color.WHITE, spots, texture)


## Sky, a strip of sea and sand, with a soft shadow where somebody stands.
func _shore() -> void:
	var w := WINDOW
	var sea := w.position.y + w.size.y * 0.42
	var sand := w.position.y + w.size.y * 0.56
	_blend(Rect2(w.position, Vector2(w.size.x, sea - w.position.y)), Color("a9c4cf"), Color("f3e3c8"))
	_blend(Rect2(w.position.x, sea, w.size.x, sand - sea), Color("4a70ae"), Color("7fa9c4"))
	_blend(Rect2(w.position.x, sand, w.size.x, w.end.y - sand), Color("efdcb2"), Color("dcbf8a"))
	for line: Array in [[0.445, 0.10, 0.30], [0.462, 0.52, 0.86], [0.492, 0.28, 0.58], [0.512, 0.04, 0.22], [0.522, 0.66, 0.97]]:
		var from := w.position + w.size * Vector2(line[1], line[0])
		draw_line(from, Vector2(w.position.x + w.size.x * line[2], from.y), Color("f4ead2", 0.55), 1.6, true)
	var foam := PackedVector2Array()
	for i in 33:
		foam.append(Vector2(w.position.x + w.size.x * i / 32.0, sand + 2.6 * sin(i * 0.62) + 1.2 * sin(i * 1.7)))
	draw_polyline(foam, Color("fdf6e6"), 4.0, true)
	for i in 46:  # Specks in the glaze, always in the same places.
		var at := Vector2(fposmod(sin(i * 12.99) * 437.5, 1.0), 0.60 + 0.38 * fposmod(sin(i * 78.23) * 437.5, 1.0))
		draw_circle(w.position + w.size * at, 0.8 + 0.5 * fposmod(i * 0.77, 1.0), Color(0.45, 0.30, 0.18, 0.38), true, -1.0, true)
	for i in 6:
		draw_set_transform(Vector2(w.get_center().x, w.position.y + w.size.y * 0.765), 0.0, Vector2(1.0, 0.27))
		draw_circle(Vector2.ZERO, 112.0 - i * 13.0, Color(0.30, 0.20, 0.14, 0.055), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _blend(at: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon([at.position, Vector2(at.end.x, at.position.y), at.end, Vector2(at.position.x, at.end.y)], [top, top, bottom, bottom])


# --- Patterns ---------------------------------------------------------------------------------------------------------


## Goes round the edge with even steps, turning so that "up" is always outwards, with something in each corner.
func _pattern(c: Array) -> void:
	if border == "plain":
		draw_rect(Rect2(Vector2.ONE * 6.0, CARD - Vector2.ONE * 12.0), c[1], false, 1.6)
		return
	var step: float = {"waves": 14.0, "rope": 11.0, "shells": 19.0, "stars": 22.0, "ferns": 13.0, "ice": 13.0}[border]
	var mid := RING * 0.5
	var corners := [Vector2(mid, mid), Vector2(CARD.x - mid, mid), CARD - Vector2(mid, mid), Vector2(mid, CARD.y - mid)]
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var long := from.distance_to(to)
		var count := roundi(long / step)
		for i in range(0 if border in ["waves", "rope"] else 1, count):
			var k := (i + (0.5 if border in ["waves", "rope"] else 0.0)) / count
			draw_set_transform(from.lerp(to, k), side * PI * 0.5)
			_motif(i, long / count, c)
		draw_set_transform(from, side * PI * 0.5 - PI * 0.25)
		_corner(c)
	draw_set_transform(Vector2.ZERO)


func _motif(i: int, wide: float, c: Array) -> void:
	match border:
		"waves":
			for ring: Array in [[wide * 0.5, c[1], 1.3], [wide * 0.29, c[2], 1.3]]:
				draw_arc(Vector2(0, 5.0), ring[0], PI, TAU, 14, ring[1], ring[2], true)
		"rope":
			draw_line(Vector2(-wide * 0.5, 3.0), Vector2(wide * 0.5, -3.0), c[2], 6.5, true)
			draw_line(Vector2(-wide * 0.42, 2.0), Vector2(wide * 0.42, -3.4), c[1], 4.0, true)
		"shells":
			if i % 2:
				draw_circle(Vector2.ZERO, 1.7, c[1], true, -1.0, true)
			else:
				_shell(c[1], c[2], 5.2)
		"stars":
			if i % 3 == 1:
				_star(3.9, c[1])
			else:
				draw_circle(Vector2(0, 2.2 if i % 2 else -2.2), 1.1, c[2], true, -1.0, true)
		"ferns":
			draw_line(Vector2(-wide * 0.5, 0), Vector2(wide * 0.5, 0), c[2], 1.2, true)
			for s: float in [-1.0, 1.0]:
				_leaf(Vector2(-3.0, 0), Vector2(4.0, s * 5.2), c[1] if i % 2 else c[2])
		"ice":
			var up := -1.0 if i % 2 else 1.0
			draw_colored_polygon([Vector2(-wide * 0.46, 5.0 * up), Vector2(0, -5.2 * up), Vector2(0, 5.0 * up)], Color(c[1], 0.95))
			draw_colored_polygon([Vector2(0, 5.0 * up), Vector2(0, -5.2 * up), Vector2(wide * 0.46, 5.0 * up)], Color(c[2], 0.75))


func _corner(c: Array) -> void:
	match border:
		"waves", "rope", "ice":
			draw_circle(Vector2.ZERO, 6.6, c[0], true, -1.0, true)
			draw_circle(Vector2.ZERO, 4.6, c[1], true, -1.0, true)
			draw_circle(Vector2.ZERO, 2.3, c[2], true, -1.0, true)
		"shells":
			_shell(c[1], c[2], 6.4)
		"stars":  # A new moon.
			draw_circle(Vector2.ZERO, 5.4, c[1], true, -1.0, true)
			draw_circle(Vector2(2.6, -1.4), 4.6, c[0], true, -1.0, true)
		"ferns":
			for a: float in [-0.9, 0.0, 0.9]:
				_leaf(Vector2.ZERO, Vector2(0, -7.0).rotated(a), c[1])
			draw_circle(Vector2.ZERO, 1.8, c[2], true, -1.0, true)


func _shell(body: Color, line: Color, r: float) -> void:
	var fan := PackedVector2Array([Vector2(0, r * 0.8)])
	for i in 9:
		var a := lerpf(-PI * 0.95, -PI * 0.05, i / 8.0)
		fan.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.92))
	draw_colored_polygon(fan, body)
	for i: float in [-0.55, 0.0, 0.55]:
		draw_line(Vector2(0, r * 0.6), Vector2(sin(i), -cos(i)) * r * 0.8, Color(line, 0.8), 0.8, true)


func _star(r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(points, color)


func _leaf(from: Vector2, to: Vector2, color: Color) -> void:
	var across := (to - from).orthogonal() * 0.24
	draw_colored_polygon([from, from.lerp(to, 0.35) + across, from.lerp(to, 0.7) + across * 0.8, to, from.lerp(to, 0.7) - across * 0.8, from.lerp(to, 0.35) - across], color)
