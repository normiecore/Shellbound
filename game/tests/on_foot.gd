extends RefCounted
## Finds ways that are shut although they look open: two places a few steps apart, on ground that joins them, with a long
## walk between them because of what stands there, whether a person, a thing or a bed.
##   const OnFoot := preload("res://tests/on_foot.gd")
##   for one: Array in OnFoot.shut(main.shore, area): ...
## Water and steep ground don't count, as anybody can see those.

const NEAR := 4  ## Steps apart, if nothing stood there.
const FAR := 14  ## Steps more than that before it counts. Going round a log or a fence takes up to twelve.


## The worst first: [how many steps more, from, to]. `shore` is the landing, `area` one of its parts().
static func shut(shore: Shore, area: Shore) -> Array:
	var feet := Walker.new(null)
	feet._middle = shore.at
	feet._open = shore.can_walk
	var bare := Walker.new(null)
	bare._middle = shore.at
	bare._open = func(t: Vector2i) -> bool: return Shore.tile_height(shore.place, t) > 0.0
	var out := []
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			var from := Vector2i(x, y) + area._origin
			if not shore.can_walk(from):
				continue
			var now := {}
			var could := {}
			feet.find_path(from, {}, {}, now)
			bare.find_path(from, {}, {}, could)
			for dx in range(-3, 4):
				for dy in range(0, 4):
					var to := from + Vector2i(dx, dy)
					if dy == 0 and dx <= 0 or not shore.can_walk(to) or not could.has(to):
						continue
					var straight := _steps(could, from, to)
					var more := _steps(now, from, to) - straight
					if straight <= NEAR and more >= FAR:
						out.append([more, from, to])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


static func _steps(came: Dictionary, from: Vector2i, to: Vector2i) -> int:
	var n := 0
	while to != from:
		if not came.has(to):
			return 999
		to = came[to]
		n += 1
	return n
