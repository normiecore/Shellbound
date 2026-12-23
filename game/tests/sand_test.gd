extends "res://tests/pastime_kit.gd"
## Drawing in wet sand, by hand.

var sand: Pastime


func play() -> void:
	sand = pastime("sand")
	var code: String = main.look.paint.shader.code
	for line: String in SandModels.HOOKS:
		check(code.count(line) == 1, "paint.gdshader still has the line %s" % line.strip_edges())
	check(sand.idea().is_empty(), "he does not speak of sand in the garden")
	light("day")
	await stand_on("long_sand")
	await wait(1.5)
	await picture("shore")
	await begin_it()
	await wait(3.0)
	await picture("empty")
	await draw_face()
	await wait(0.3)
	await picture("face")
	light("dusk")
	await wait(1.0)
	await picture("dusk")
	light("night")
	await wait(1.0)
	await picture("night")


## A point on the drawing as it is on the screen: 0 to 1 from left to right, and from the feet up to the sea.
func at(x: float, y: float) -> Vector2:
	var p := Vector2((1.0 - x) * SandModels.SIZE.x, y * SandModels.SIZE.y)
	return on_screen(sand._sheets[sand._place].global_transform * sand._on_sand(p, 0.0))


func begin_it() -> void:
	await bring(func() -> Vector2: return at(0.5, 0.5))
	await tap_at(at(0.5, 0.5))
	await until(func() -> bool: return sand.on, "touching the wet sand begins it")


func round_(x: float, y: float, r: float, from := 0.0, to := TAU, n := 28) -> Array:
	var out := []
	for i in n + 1:
		var a := lerpf(from, to, float(i) / n)
		out.append(at(x + cos(a) * r, y + sin(a) * r * SandModels.SIZE.x / SandModels.SIZE.y))
	return out


func draw_face() -> void:
	await stroke(round_(0.5, 0.55, 0.30, 1.6, 1.6 + TAU), 1.8)
	await stroke([at(0.40, 0.62), at(0.40, 0.60)], 0.15)
	await stroke([at(0.60, 0.62), at(0.60, 0.60)], 0.15)
	await stroke(round_(0.5, 0.55, 0.17, PI + 0.4, TAU - 0.4, 14), 0.7)
