class_name Stamps
extends Control
## The pictures of the guest book, as if cut in a potato and pressed on: a round patch of ink with the picture left clear in
## it. They differ in shape, so colour is never needed to tell them apart. As a Control it is one of them, a little askew.

const CLEAR := Color("fdf3dd")
const INKS := {"shell": Color("c4583b"), "crab": Color("b8442f"), "wave": Color("2f7f86"), "flower": Color("9a4f86"), "cup": Color("3c6ea3"), "fish": Color("2b7a6c"),
	"moon": Color("3d4f86"), "boat": Color("a9651e"), "lantern": Color("b27a12"), "bird": Color("4a6d8c"), "leaf": Color("4d7d43"), "star": Color("7a5a9c")}

var id := ""


## `side` is how wide it is, and `turn` how far it was pressed askew.
static func one(which: String, side: float, turn := 0.0) -> Stamps:
	var s := Stamps.new()
	s.id = which
	s.custom_minimum_size = Vector2.ONE * side
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void:
		s.draw_set_transform(s.size * 0.5, turn)
		press(s, which, Vector2.ZERO, side * 0.47))
	return s


static func press(on: CanvasItem, which: String, at: Vector2, r: float) -> void:
	if not INKS.has(which):
		return
	var ink: Color = INKS[which]
	var edge := PackedVector2Array()
	for i in 48:  # Cut by hand, so not quite round.
		var a := i * TAU / 48.0
		edge.append(at + Vector2(cos(a), sin(a)) * r * (0.975 + 0.018 * sin(a * 3.0 + which.length()) + 0.012 * sin(a * 7.0)))
	on.draw_colored_polygon(edge, ink)
	edge.append(edge[0])
	on.draw_polyline(edge, ink, 1.0, true)
	var cut := Cut.new(on, at, r, ink)
	cut.call("_" + which)


## One picture while it is being cut. Everything is measured in the patch's half width.
class Cut:
	var on: CanvasItem
	var at: Vector2
	var r: float
	var ink: Color

	func _init(canvas: CanvasItem, middle: Vector2, half: float, color: Color) -> void:
		on = canvas
		at = middle
		r = half
		ink = color

	func shape(points: Array, color := CLEAR) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(at + p * r)
		on.draw_colored_polygon(out, color)
		out.append(out[0])
		on.draw_polyline(out, color, 1.0, true)

	func dot(x: float, y: float, half: float, color := CLEAR) -> void:
		on.draw_circle(at + Vector2(x, y) * r, half * r, color, true, -1.0, true)

	func line(points: Array, wide: float, color := CLEAR) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(at + p * r)
		on.draw_polyline(out, color, wide * r, true)
		for end: Vector2 in [out[0], out[-1]]:
			on.draw_circle(end, wide * r * 0.5, color, true, -1.0, true)

	func oval(x: float, y: float, wide: float, high: float, turn := 0.0, from := 0.0, to := TAU) -> Array:
		return range(25).map(func(i: int) -> Vector2: return Vector2(x, y) + (Vector2(cos(lerpf(from, to, i / 24.0)) * wide, sin(lerpf(from, to, i / 24.0)) * high)).rotated(turn)).slice(0, 24 if to - from >= TAU else 25)

	func _shell() -> void:
		var fan := []
		for i in 31:
			var a := lerpf(PI * 1.10, PI * 1.90, i / 30.0)
			fan.append(Vector2(0, 0.42) + Vector2(cos(a), sin(a)) * (0.94 + 0.045 * absf(sin(i / 30.0 * PI * 6.0))) * Vector2(0.72, 1.0))
		shape([Vector2(0.14, 0.44), Vector2(-0.14, 0.44)] + fan)
		shape([Vector2(-0.24, 0.40), Vector2(0.24, 0.40), Vector2(0.18, 0.56), Vector2(-0.18, 0.56)])
		for i in 5:
			var a := lerpf(PI * 1.24, PI * 1.76, i / 4.0)
			line([Vector2(0, 0.42) + Vector2(cos(a) * 0.72, sin(a)) * 0.22, Vector2(0, 0.42) + Vector2(cos(a) * 0.72, sin(a)) * 0.80], 0.055, ink)

	func _crab() -> void:
		shape(oval(0, 0.14, 0.42, 0.29))
		for s: float in [-1.0, 1.0]:
			for i in 3:
				line([Vector2(s * 0.34, 0.16 + i * 0.09), Vector2(s * (0.60 - i * 0.03), 0.18 + i * 0.14), Vector2(s * (0.62 - i * 0.07), 0.32 + i * 0.13)], 0.07)
			line([Vector2(s * 0.33, 0.02), Vector2(s * 0.56, -0.14)], 0.10)
			shape(oval(s * 0.55, -0.32, 0.17, 0.21, s * 0.3))
			shape([Vector2(s * 0.50, -0.30), Vector2(s * 0.40, -0.60), Vector2(s * 0.56, -0.60)], ink)
			line([Vector2(s * 0.13, -0.08), Vector2(s * 0.15, -0.24)], 0.06)
			dot(s * 0.15, -0.28, 0.085)
			dot(s * 0.15, -0.28, 0.035, ink)
		line(oval(0, 0.10, 0.17, 0.13, 0.0, 0.35, PI - 0.35), 0.05, ink)

	func _wave() -> void:
		var crest := []
		for i in 25:
			var a := lerpf(PI * 0.98, PI * 2.15, i / 24.0)
			crest.append(Vector2(0.06, 0.02) + Vector2(cos(a) * 0.62, sin(a) * 0.52))
		var under := []
		for i in 21:
			var a := lerpf(PI * 2.30, PI * 1.15, i / 20.0)
			under.append(Vector2(0.20, 0.06) + Vector2(cos(a), sin(a)) * lerpf(0.20, 0.36, i / 20.0))
		shape(crest + under + [Vector2(-0.02, 0.34), Vector2(0.34, 0.44), Vector2(0.72, 0.36), Vector2(0.60, 0.56), Vector2(-0.52, 0.58)])
		for p: Vector2 in [Vector2(0.62, -0.44), Vector2(0.40, -0.62), Vector2(0.76, -0.18)]:
			dot(p.x, p.y, 0.055)

	func _flower() -> void:
		line([Vector2(0, 0.0), Vector2(0.03, 0.40), Vector2(-0.02, 0.76)], 0.08)
		shape(oval(0.20, 0.50, 0.20, 0.08, -0.6))
		for i in 7:
			var a := i * TAU / 7.0 - PI * 0.5
			shape(oval(cos(a) * 0.31, -0.16 + sin(a) * 0.31, 0.22, 0.115, a))
		dot(0, -0.16, 0.155, ink)
		dot(0, -0.16, 0.095)

	func _cup() -> void:
		shape([Vector2(-0.50, -0.10)] + oval(-0.02, -0.08, 0.48, 0.52, 0.0, 0.0, PI).slice(0, 25))
		line(oval(0.52, 0.06, 0.17, 0.17, 0.0, -PI * 0.55, PI * 0.62), 0.09)
		shape(oval(-0.02, 0.56, 0.58, 0.075))
		for x: float in [-0.22, 0.02, 0.24]:
			line([Vector2(x, -0.24), Vector2(x + 0.07, -0.36), Vector2(x - 0.03, -0.48), Vector2(x + 0.04, -0.62)], 0.055)
		dot(-0.02, 0.16, 0.10, ink)

	func _fish() -> void:
		shape(oval(-0.10, 0, 0.50, 0.30))
		shape([Vector2(0.30, 0.0), Vector2(0.72, -0.32), Vector2(0.62, 0.0), Vector2(0.72, 0.32)])
		shape([Vector2(-0.18, -0.26), Vector2(0.10, -0.50), Vector2(0.18, -0.22)])
		dot(-0.38, -0.06, 0.055, ink)
		line(oval(-0.36, 0, 0.18, 0.25, 0.0, -PI * 0.36, PI * 0.36), 0.05, ink)
		for x: float in [0.02, 0.20]:
			line(oval(x - 0.12, 0, 0.12, 0.13, 0.0, -PI * 0.42, PI * 0.42), 0.045, ink)

	func _moon() -> void:
		var out := oval(-0.02, 0, 0.60, 0.60, 0.0, PI * 0.28, PI * 1.72)
		var back := oval(0.22, 0, 0.44, 0.49, 0.0, PI * 1.67, PI * 0.33)
		shape(out + back)
		star(0.36, -0.14, 0.17)
		dot(0.50, 0.24, 0.05)
		dot(0.22, 0.20, 0.035)

	func star(x: float, y: float, half: float, turn := 0.0) -> void:
		var points := []
		for i in 10:
			points.append(Vector2(x, y) + Vector2.UP.rotated(i * TAU / 10.0 + turn) * half * (1.0 if i % 2 == 0 else 0.46))
		shape(points)

	func _boat() -> void:
		shape([Vector2(-0.60, 0.22), Vector2(0.60, 0.22), Vector2(0.40, 0.48), Vector2(-0.38, 0.48)])
		line([Vector2(0.0, 0.18), Vector2(0.0, -0.66)], 0.06)
		shape([Vector2(0.08, -0.62), Vector2(0.52, 0.10), Vector2(0.08, 0.10)])
		shape([Vector2(-0.08, -0.46), Vector2(-0.42, 0.10), Vector2(-0.08, 0.10)])
		line([Vector2(-0.56, 0.64), Vector2(-0.30, 0.59), Vector2(-0.04, 0.65), Vector2(0.24, 0.59), Vector2(0.52, 0.64)], 0.055)

	func _lantern() -> void:
		line(oval(0, -0.42, 0.20, 0.24, 0.0, PI, TAU), 0.06)
		shape([Vector2(-0.30, -0.30), Vector2(0.30, -0.30), Vector2(0.20, -0.44), Vector2(-0.20, -0.44)])
		shape([Vector2(-0.30, -0.24), Vector2(0.30, -0.24), Vector2(0.36, 0.44), Vector2(-0.36, 0.44)])
		shape([Vector2(-0.42, 0.50), Vector2(0.42, 0.50), Vector2(0.42, 0.62), Vector2(-0.42, 0.62)])
		shape([Vector2(0, -0.12), Vector2(0.13, 0.12), Vector2(0.12, 0.26), Vector2(0, 0.34), Vector2(-0.12, 0.26), Vector2(-0.13, 0.12)], ink)

	func _bird() -> void:
		shape(oval(0.0, 0.10, 0.42, 0.27, -0.22))
		dot(0.36, -0.20, 0.20)
		shape([Vector2(0.52, -0.26), Vector2(0.78, -0.16), Vector2(0.53, -0.09)])
		shape([Vector2(-0.28, 0.06), Vector2(-0.76, 0.22), Vector2(-0.70, 0.38), Vector2(-0.24, 0.30)])
		shape(oval(-0.06, 0.08, 0.25, 0.13, -0.35), ink)
		shape(oval(-0.05, 0.06, 0.19, 0.075, -0.35))
		dot(0.40, -0.24, 0.04, ink)
		for x: float in [-0.02, 0.14]:
			line([Vector2(x, 0.34), Vector2(x + 0.02, 0.62)], 0.05)
		line([Vector2(-0.36, 0.65), Vector2(0.46, 0.65)], 0.05)

	func _leaf() -> void:
		var side := func(s: float) -> Array: return range(17).map(func(i: int) -> Vector2: return Vector2(s * 0.40 * sin(i / 16.0 * PI) * (1.0 - 0.28 * i / 16.0), lerpf(0.42, -0.72, i / 16.0)).rotated(0.45))
		var back: Array = side.call(-1.0)
		back.reverse()
		shape(side.call(1.0) + back.slice(1, 16))
		line([Vector2(0, 0.76).rotated(0.45), Vector2(0, 0.40).rotated(0.45)], 0.07)
		line([Vector2(0, 0.42).rotated(0.45), Vector2(0, -0.50).rotated(0.45)], 0.05, ink)
		for i in 3:
			for s: float in [-1.0, 1.0]:
				line([Vector2(0, 0.24 - i * 0.24).rotated(0.45), Vector2(s * 0.21, 0.06 - i * 0.24).rotated(0.45)], 0.04, ink)

	func _star() -> void:
		star(0, 0.02, 0.66)
		star(0, 0.02, 0.34)
		dot(0, 0.02, 0.10, ink)
		for a: float in [0.62, 2.0, 4.1, 5.2]:
			dot(cos(a) * 0.74, sin(a) * 0.74, 0.045)
