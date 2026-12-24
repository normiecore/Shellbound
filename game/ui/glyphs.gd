class_name Glyphs
extends RefCounted
## Small plain signs, drawn like a brush mark on a glazed button: what kind of thing an idea is, and what a setting is for.
## Each is drawn round `at` and fits in a circle of radius `r`. They differ in shape, so colour is never needed to tell them apart.

## The glaze behind each kind of idea. Cream reads well on all of them.
const GLAZE := {"go": Color("2f6c99"), "find": Color("9c6420"), "meet": Color("ab4c3b"), "make": Color("7d5138"), "grow": Color("457a3d"),
	"cook": Color("a8502a"), "animal": Color("23736d"), "crab": Color("9c4663"), "try": Color("66549a"), "wait": Color("4a6076")}


## Everything here is painted once, into one picture, while the game opens. Drawn from that, all the signs on a cloth cost
## one drawing together, and not five to ten each.
const CELL := 72.0  ## Room for one, in points. The largest is a time of day.
const ACROSS := 8
const SHARP := 3.0
const MARKS := ["sound", "music", "labels", "ideas", "text", "still", "down", "right", "left", "ask"]

static var sheet: Texture2D
static var _place := {}


static func paint(parent: Node) -> void:
	if sheet or DisplayServer.get_name() == "headless":
		return
	var jobs := {}
	for kind: String in GLAZE:
		jobs["button:" + kind] = func(on: CanvasItem, at: Vector2) -> void: _button(on, kind, at, 20.0, GLAZE[kind])
	for what: String in MARKS:
		jobs["mark:" + what] = func(on: CanvasItem, at: Vector2) -> void: _mark(on, what, at, 20.0, Color.WHITE, Cloth.DYE)
	jobs.dot = func(on: CanvasItem, at: Vector2) -> void: on.draw_circle(at, 20.0, Color.WHITE, true, -1.0, true)
	jobs.ring = func(on: CanvasItem, at: Vector2) -> void: on.draw_arc(at, 18.0, 0, TAU, 40, Color.WHITE, 7.0, true)
	jobs.chosen = func(on: CanvasItem, at: Vector2) -> void: on.draw_arc(at, SkyDial.SIZE * 0.5 - 3.0, 0, TAU, 64, Cloth.THREAD, 5.0, true)
	jobs.cog = func(on: CanvasItem, at: Vector2) -> void:
		on.draw_circle(at + Vector2(0, 2), 23.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
		on.draw_circle(at, 22.0, Cloth.CREAM, true, -1.0, true)
		on.draw_circle(at, 20.0, Cloth.DYE, true, -1.0, true)
	var names := jobs.keys() + SkyDial.LIGHTS
	var size := Vector2(ACROSS, ceili(names.size() / float(ACROSS))) * CELL
	var first := _view(parent, size)
	var table := Control.new()
	first.add_child(table)
	for i in names.size():
		_place[names[i]] = Rect2(Vector2(i % ACROSS, i / ACROSS) * CELL * SHARP, Vector2.ONE * CELL * SHARP)
		var middle := (Vector2(i % ACROSS, i / ACROSS) + Vector2(0.5, 0.5)) * CELL
		if not jobs.has(names[i]):
			var dial := SkyDial.new()
			dial.hour = Look.hour_of(names[i])
			dial.position = middle - Vector2.ONE * SkyDial.SIZE * 0.5
			first.add_child(dial)
	table.draw.connect(func() -> void:
		for i in names.size():
			if jobs.has(names[i]):
				jobs[names[i]].call(table, (Vector2(i % ACROSS, i / ACROSS) + Vector2(0.5, 0.5)) * CELL))
	# Soft edges come out mixed with the black of an empty picture. The second pass takes that out again.
	var second := _view(parent, size)
	var clean := TextureRect.new()
	clean.texture = first.get_texture()
	clean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clean.size = size
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; render_mode blend_disabled; void fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(c.rgb / max(c.a, 0.004), c.a); }"
	clean.material = ShaderMaterial.new()
	clean.material.shader = shader
	second.add_child(clean)
	for i in 2:
		await parent.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = second.get_texture().get_image()
	if picture:
		picture.generate_mipmaps()
		sheet = ImageTexture.create_from_image(picture)
	first.queue_free()
	second.queue_free()


static func _view(parent: Node, size: Vector2) -> SubViewport:
	var view := SubViewport.new()
	view.size = size * SHARP
	view.size_2d_override = size
	view.size_2d_override_stretch = true
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(view)
	return view


## One of the painted things, `scale` times as large as it was painted.
static func put(on: CanvasItem, what: String, at: Vector2, scale := 1.0, color := Color.WHITE) -> void:
	if sheet and _place.has(what):
		on.draw_texture_rect_region(sheet, Rect2(at - Vector2.ONE * CELL * 0.5 * scale, Vector2.ONE * CELL * scale), _place[what], color)


## A glazed button with a sign on it.
static func button(on: CanvasItem, what: String, at: Vector2, r: float, glaze: Color, faint := 1.0) -> void:
	if sheet:
		put(on, "button:" + what, at, r / 20.0, Color(1, 1, 1, faint))
	else:
		_button(on, what, at, r, glaze, faint)


## A sign by itself.
static func mark(on: CanvasItem, what: String, at: Vector2, r: float, ink: Color, behind: Color) -> void:
	if sheet and _place.has("mark:" + what):
		put(on, "mark:" + what, at, r / 20.0, ink)
	else:
		_mark(on, what, at, r, ink, behind)


static func _button(on: CanvasItem, what: String, at: Vector2, r: float, glaze: Color, faint := 1.0) -> void:
	on.draw_circle(at + Vector2(0, r * 0.10), r + 1.0, Color(0.02, 0.06, 0.10, 0.28 * faint), true, -1.0, true)
	on.draw_circle(at, r, Color(Cloth.CREAM, faint), true, -1.0, true)
	on.draw_circle(at, r - 2.0, Color(glaze, faint), true, -1.0, true)
	on.draw_arc(at, r - 4.5, PI * 1.12, PI * 1.42, 10, Color(1, 1, 1, 0.45 * faint), 1.6, true)
	_mark(on, what, at, r * 0.56, Color(Cloth.CREAM, faint), glaze)


## `behind` is the colour it is drawn on, for the holes in it.
static func _mark(on: CanvasItem, what: String, at: Vector2, r: float, ink: Color, behind: Color) -> void:
	var w := maxf(1.6, r * 0.24)
	var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * r
	var dot := func(x: float, y: float, size: float, color := ink) -> void: on.draw_circle(p.call(x, y), size * r, color, true, -1.0, true)
	var line := func(points: Array, wide := w) -> void:
		var out := PackedVector2Array(points.map(func(v: Vector2) -> Vector2: return at + v * r))
		on.draw_polyline(out, ink, wide, true)
		for end: Vector2 in [out[0], out[-1]]:
			on.draw_circle(end, wide * 0.5, ink, true, -1.0, true)
	var shape := func(points: Array, color := ink) -> void:
		var out := PackedVector2Array(points.map(func(v: Vector2) -> Vector2: return at + v * r))
		on.draw_colored_polygon(out, color)
		out.append(out[0])
		on.draw_polyline(out, color, 1.0, true)
	match what:
		"go":  # A pin on a map.
			dot.call(0, -0.32, 0.66)
			shape.call([Vector2(-0.56, 0.0), Vector2(0.56, 0.0), Vector2(0, 1.02)])
			dot.call(0, -0.32, 0.27, behind)
		"find":  # A looking glass.
			on.draw_arc(p.call(-0.2, -0.2), r * 0.62, 0, TAU, 28, ink, w, true)
			line.call([Vector2(0.30, 0.30), Vector2(0.88, 0.88)], w * 1.35)
		"meet":  # Somebody saying something.
			var bubble := []
			for i in 24:
				bubble.append(Vector2(cos(i * TAU / 24.0) * 0.98, sin(i * TAU / 24.0) * 0.72 - 0.16))
			shape.call(bubble)
			shape.call([Vector2(-0.55, 0.30), Vector2(0.05, 0.48), Vector2(-0.62, 0.98)])
			for x: float in [-0.42, 0.0, 0.42]:
				dot.call(x, -0.16, 0.14, behind)
		"make":  # A mallet.
			line.call([Vector2(-0.72, 0.86), Vector2(0.18, -0.20)], w * 1.25)
			var along := Vector2(0.76, 0.65)
			var up := Vector2(0.65, -0.76)
			var head := Vector2(0.26, -0.32)
			shape.call([head - along * 0.62 - up * 0.32, head + along * 0.62 - up * 0.32, head + along * 0.62 + up * 0.34, head - along * 0.62 + up * 0.34])
		"grow":  # Two leaves on a stalk.
			line.call([Vector2(0, 0.95), Vector2(0, -0.10)])
			for s: float in [-1.0, 1.0]:
				var leaf := []
				var tip := Vector2(s * 0.98, -0.72 if s > 0 else -0.42)
				var root := Vector2(0, 0.10 if s > 0 else 0.34)
				var side := (tip - root).orthogonal() * 0.30
				for i in 9:
					leaf.append(root.lerp(tip, i / 8.0) + side * sin(i / 8.0 * PI))
				for i in range(7, 0, -1):
					leaf.append(root.lerp(tip, i / 8.0) - side * sin(i / 8.0 * PI))
				shape.call(leaf)
		"cook":  # A pot, steaming.
			var pot := [Vector2(-0.78, 0.02), Vector2(0.78, 0.02)]
			for i in 9:
				var a := i * PI / 8.0
				pot.append(Vector2(cos(a) * 0.72, 0.30 + sin(a) * 0.62))
			shape.call(pot)
			line.call([Vector2(-0.98, 0.04), Vector2(0.98, 0.04)])
			for x: float in [-0.36, 0.10, 0.56]:
				line.call([Vector2(x, -0.30), Vector2(x - 0.16, -0.52), Vector2(x + 0.04, -0.72), Vector2(x - 0.12, -0.96)], w * 0.7)
		"animal":  # A paw.
			var pad := []
			for i in 20:
				var a := i * TAU / 20.0
				pad.append(Vector2(cos(a) * 0.56, 0.40 + sin(a) * 0.46))
			shape.call(pad)
			for toe: Vector2 in [Vector2(-0.80, -0.10), Vector2(-0.32, -0.58), Vector2(0.32, -0.58), Vector2(0.80, -0.10)]:
				dot.call(toe.x, toe.y, 0.24)
		"crab":
			var back := []
			for i in 24:
				back.append(Vector2(cos(i * TAU / 24.0) * 0.62, 0.28 + sin(i * TAU / 24.0) * 0.42))
			shape.call(back)
			for s: float in [-1.0, 1.0]:
				line.call([Vector2(s * 0.52, 0.14), Vector2(s * 0.86, -0.20)], w * 0.8)
				on.draw_arc(p.call(s * 0.74, -0.52), r * 0.27, PI * (1.75 if s < 0 else 1.5), PI * (3.5 if s < 0 else 3.25), 14, ink, w * 1.2, true)
				line.call([Vector2(s * 0.20, 0.0), Vector2(s * 0.22, -0.34)], w * 0.6)
				dot.call(s * 0.22, -0.40, 0.14)
				line.call([Vector2(s * 0.50, 0.52), Vector2(s * 0.92, 0.80)], w * 0.7)
		"try":  # A sparkle.
			for star: Array in [[Vector2(-0.16, 0.10), 0.92], [Vector2(0.70, -0.68), 0.38]]:
				var points := []
				for i in 8:
					var a := i * TAU / 8.0 - PI * 0.5
					points.append(star[0] + Vector2(cos(a), sin(a)) * star[1] * (1.0 if i % 2 == 0 else 0.30))
				shape.call(points)
		"wait":  # Sand running through a glass.
			shape.call([Vector2(-0.58, -0.78), Vector2(0.58, -0.78), Vector2(0.06, 0), Vector2(-0.06, 0)])
			shape.call([Vector2(-0.58, 0.78), Vector2(0.58, 0.78), Vector2(0.06, 0), Vector2(-0.06, 0)])
			for y: float in [-0.88, 0.88]:
				line.call([Vector2(-0.68, y), Vector2(0.68, y)])
		"sound":
			shape.call([Vector2(-0.95, -0.30), Vector2(-0.55, -0.30), Vector2(-0.05, -0.78), Vector2(-0.05, 0.78), Vector2(-0.55, 0.30), Vector2(-0.95, 0.30)])
			for size: float in [0.42, 0.80]:
				on.draw_arc(p.call(0.05, 0), r * size, -PI * 0.28, PI * 0.28, 12, ink, w * 0.9, true)
		"music":
			line.call([Vector2(-0.32, 0.60), Vector2(-0.32, -0.66), Vector2(0.70, -0.88), Vector2(0.70, 0.38)], w * 0.95)
			line.call([Vector2(-0.32, -0.46), Vector2(0.70, -0.68)], w)
			dot.call(-0.56, 0.64, 0.30)
			dot.call(0.46, 0.42, 0.30)
		"labels":
			shape.call([Vector2(-0.95, 0), Vector2(-0.45, -0.58), Vector2(0.95, -0.58), Vector2(0.95, 0.58), Vector2(-0.45, 0.58)])
			dot.call(-0.42, 0, 0.17, behind)
		"ideas":
			dot.call(0, -0.26, 0.64)
			shape.call([Vector2(-0.36, 0.14), Vector2(0.36, 0.14), Vector2(0.28, 0.52), Vector2(-0.28, 0.52)])
			line.call([Vector2(-0.22, 0.84), Vector2(0.22, 0.84)], w * 0.9)
		"text":
			line.call([Vector2(-0.98, 0.70), Vector2(-0.42, -0.74), Vector2(0.14, 0.70)], w * 0.9)
			line.call([Vector2(-0.74, 0.24), Vector2(-0.10, 0.24)], w * 0.8)
			on.draw_arc(p.call(0.60, 0.36), r * 0.32, 0, TAU, 18, ink, w * 0.8, true)
			line.call([Vector2(0.94, 0.02), Vector2(0.94, 0.70)], w * 0.8)
		"still":
			for y: float in [-0.52, 0.0, 0.52]:
				var wave := []
				for i in 13:
					wave.append(Vector2(-0.92 + i * 0.153, y + 0.17 * sin(i * TAU / 6.0)))
				line.call(wave, w * 0.85)
		"down":
			line.call([Vector2(-0.6, -0.28), Vector2(0, 0.32), Vector2(0.6, -0.28)])
		"right":
			line.call([Vector2(-0.28, -0.6), Vector2(0.32, 0), Vector2(-0.28, 0.6)])
		"ask":  # A question mark.
			on.draw_arc(p.call(0, -0.40), r * 0.44, -PI * 1.02, PI * 0.42, 18, ink, w, true)
			line.call([Vector2(0.10, 0.02), Vector2(0, 0.36)])
			dot.call(0, 0.84, 0.17)
		"left":
			line.call([Vector2(0.28, -0.6), Vector2(-0.32, 0), Vector2(0.28, 0.6)])


static var _woven: ImageTexture


## Two threads of the weave, to be repeated all over a cloth in one drawing.
static func _weave() -> ImageTexture:
	if _woven == null:
		var picture := Image.create_empty(2, 6, false, Image.FORMAT_RGBA8)
		picture.fill(Color(Cloth.DYE_DARK, 0.0))
		for x in 2:
			picture.set_pixel(x, 0, Color(Cloth.DYE_DARK, 0.18))
			picture.set_pixel(x, 3, Color(Cloth.DYE_DARK, 0.42))
		_woven = ImageTexture.create_from_image(picture)
	return _woven


## A strip of the satchel's cloth hanging down, unrolled as far as `out` (0 to 1), with what is still rolled at its foot.
static func strip(on: CanvasItem, box: Rect2, out: float) -> void:
	on.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var high := box.size.y * out
	if high < 1.0:
		return
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var foot := top + high
	for i in 5:
		on.draw_rect(Rect2(left - i * 2.0, top + 4.0, box.size.x + i * 4.0, high + i * 2.0), Color(0.02, 0.06, 0.10, 0.09))
	on.draw_rect(Rect2(left, top, box.size.x, high), Cloth.DYE)
	on.draw_texture_rect(_weave(), Rect2(left, top, box.size.x, high), true)
	for x: float in [left + 5.0, right - 5.0]:
		on.draw_line(Vector2(x, top + 3.0), Vector2(x, foot - 3.0), Color(Cloth.THREAD, 0.75), 1.6)
	on.draw_line(Vector2(left, top), Vector2(right, top), Cloth.THREAD, 2.4)
	var roll := lerpf(3.0, 15.0, 1.0 - out)
	for i in 6:  # Rounder where it is still rolled, and only a hem once it hangs.
		var k := i / 5.0
		on.draw_rect(Rect2(left - 2.0, foot - roll * 0.5 + roll * k * 0.8, box.size.x + 4.0, roll * 0.2 + 0.6), Cloth.THREAD.lerp(Cloth.DYE, 0.72 * absf(k - 0.35) if out > 0.98 else 0.45 + 0.4 * absf(k - 0.3)))
