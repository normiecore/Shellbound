class_name WareModels
extends RefCounted
## A pot in one of the pottery traditions: its clay, a glaze that runs and gathers, and what is painted or cut on it.
## What each one is lives in WARES. The patterns are pictures of a stuff (tools/kiln/stuffs/pots.py), so a pot costs no draw
## of its own. Pots without a ware are drawn as they always were, in look/models/pottery.gd.

const FLOOR := 0.036  ## Above the soft shadow under it, which lies on the ground and would show in the bottom of a bowl.
const LIT := -2.05  ## Shining, with the pattern at full strength.

## body    the bare clay, seen at the foot
## coat    the glaze: thin on the rim, as it mostly is, and where it has gathered
## stops   how far up from the foot the glaze ends, and how much that line wanders
## stuff   the pattern, or what the surface is like
## round   how many times the pattern goes round, for each time it is as tall as it is wide
## once    the pattern goes round once and no more, however wide the pot
## inside  whether the pattern goes on inside a bowl
const WARES := {
	"tobikanna": {"body": "8b6a52", "thin": "b18a5c", "coat": "f3e8cf", "deep": "ddcaa4", "stops": [0.10, 0.004], "stuff": "tobikanna", "inside": true},
	"nagashi": {"body": "8b6a52", "thin": "7a5636", "coat": "efe3c6", "deep": "cfc39c", "stops": [0.10, 0.010], "stuff": "poured", "inside": true},
	"takokarakusa": {"body": "efe9dc", "thin": "ffffff", "coat": "ffffff", "deep": "e6eff4", "stops": [0.05, 0.002], "stuff": "takokarakusa"},
	"longquan": {"body": "a0705a", "thin": "cbd8c0", "coat": "93bba5", "deep": "5e9484", "stops": [0.07, 0.003], "stuff": "carved_petals"},
	"jun": {"body": "77604f", "thin": "a99f7c", "coat": "9db9d3", "deep": "6b8fbd", "stops": [0.13, 0.018], "stuff": "copper_splash", "once": true},
	"aztec": {"body": "cb8a58", "thin": "d3935f", "coat": "cf8d5a", "deep": "bd7848", "stops": [0.0, 0.0], "stuff": "aztec_lines", "inside": true},
	"kashan": {"body": "ddcdb0", "thin": "7ad4c8", "coat": "2fb5b3", "deep": "0d818e", "stops": [0.12, 0.022], "stuff": "water_weed", "inside": true},
}


static func draw(rings: Array, id: String, how := {}) -> ArrayMesh:
	var ware: Dictionary = WARES[id]
	var sides: int = how.get("sides", 32)
	var grows: float = how.get("grows", 1.0)
	var line := Pottery.outline(rings, 48)
	var tall := Pottery.height(rings)
	var wide := Pottery.widest(rings)
	var along := 0.0
	for i in line.size() - 1:
		along += line[i].distance_to(line[i + 1])
	var number := Stuffs.number(ware.stuff)
	var plain := Stuffs.number("smooth")
	var times := 1.0 if ware.get("once", false) else maxf(2.0, roundf(TAU * wide * 0.92 / along))
	var body := Color(ware.body)
	var thin := Color(ware.thin)
	var coat := Color(ware.coat)
	var deep := Color(ware.deep)
	var bones := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(), "on": PackedVector2Array(), "stuff": PackedFloat32Array()}
	# The lines where one coat ends, each at its own height all the way round. Rows lie between them, so every edge is crisp.
	var stops := []
	for i in sides + 1:
		var a := float(i % sides) / sides * TAU
		stops.append(ware.stops[0] + ware.stops[1] * (sin(a * 2.0 + 1.0) + 0.6 * sin(a * 5.0 + 2.0) + 0.4 * sin(a * 9.0)))
	var glazed: bool = ware.stops[0] > 0.0
	var parts := []  # [from, to, rows, which coat]
	if glazed:
		parts.append([func(_i: int) -> float: return 0.0, func(i: int) -> float: return stops[i], 2, 0])
	parts.append([func(i: int) -> float: return stops[i] if glazed else 0.0, func(_i: int) -> float: return 1.0, 13, 1])
	for part: Array in parts:
		for k in int(part[2]) + 1:
			var s: float = float(k) / part[2]
			for i in sides + 1:
				var low: float = part[0].call(i)
				var high: float = part[1].call(i)
				var t := lerpf(low, high, s)
				var a := float(i % sides) / sides * TAU
				var y := t * tall
				var r := Pottery.wide_at(line, y)
				var slope := (Pottery.wide_at(line, minf(y + 0.008, tall)) - Pottery.wide_at(line, maxf(y - 0.008, 0.0))) / (minf(y + 0.008, tall) - maxf(y - 0.008, 0.0))
				var shade := body
				var lies := 0.0
				if part[3] == 1:
					shade = coat.lerp(deep, 0.75 * pow(1.0 - (t - low) / maxf(1.0 - low, 0.01), 1.8))
					# On the very edge of it a glaze gathers in a roll.
					var roll := exp(-(t - low) * tall / 0.012) if glazed else 0.0
					shade = shade.lerp(deep, 0.8 * roll)
					lies = 0.0022 + 0.0030 * roll if glazed else 0.0
					shade = shade.lerp(thin, smoothstep(0.93, 0.995, t))
				shade.a = lerpf(0.62, 1.0, smoothstep(0.0, 0.16, t))
				var way := Vector2(cos(a), sin(a))
				bones.points.append(Vector3(way.x * (r + lies), y, way.y * (r + lies)) * grows)
				bones.normals.append(Vector3(way.x, -slope, way.y).normalized())
				bones.colors.append(shade)
				bones.on.append(Vector2(float(i) / sides * times, t))
				bones.stuff.append_array([float(number if part[3] == 1 else plain), 0.0])
	# Over the rim and down inside.
	var rim: float = rings[-1][1]
	var wall := Pottery.WALL
	var inner := []
	for k in 5:
		var a := k * PI / 4.0
		inner.append([rim - wall * 0.5 + cos(a) * wall * 0.5, tall + sin(a) * wall * 0.55, Vector2(cos(a), sin(a)), 1.0, 0.0])
	var goes_on: bool = ware.get("inside", false) and rim > wide * 0.9
	var inside_deep := 6
	for k in range(0, inside_deep + 1):
		var y := lerpf(tall, FLOOR, float(k) / inside_deep)
		inner.append([maxf(Pottery.wide_at(line, y) - wall, 0.02), y, Vector2(-0.95, 0.3 + 0.6 * float(k) / inside_deep), 1.0 - (0.45 if goes_on else 0.75) * sqrt(float(k) / inside_deep), y / tall if goes_on else -1.0])
	inner.append([0.0, FLOOR - 0.002, Vector2(0, 1), 0.5 if goes_on else 0.22, -1.0])
	for k in inner.size():
		var row: Array = inner[k]
		var shade := thin if k < 5 else thin.lerp(coat, minf(1.0, (k - 4) * 0.5)).lerp(deep, 0.6 * smoothstep(5.0, 10.0, float(k)))
		shade.a = row[3]
		for i in sides + 1:
			var way := Vector2(cos(i * TAU / sides), sin(i * TAU / sides))
			bones.points.append(Vector3(way.x * row[0], row[1], way.y * row[0]) * grows)
			bones.normals.append(Vector3(way.x * row[2].x, row[2].y, way.y * row[2].x))
			bones.colors.append(shade)
			bones.on.append(Vector2(float(i) / sides * times, row[4] if row[4] > 0.0 else row[1] / tall))
			bones.stuff.append_array([float(number if row[4] > 0.0 else plain), 0.0])
	return _whole(bones, sides)


static func _whole(bones: Dictionary, sides: int) -> ArrayMesh:
	var tris := PackedInt32Array()
	var count: int = bones.points.size() / (sides + 1)
	for j in count - 1:
		for i in sides:
			var a := j * (sides + 1) + i
			if bones.points[a].is_equal_approx(bones.points[a + sides + 1]) and bones.points[a + 1].is_equal_approx(bones.points[a + sides + 2]):
				continue
			tris.append_array([a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2])
	var extras := PackedVector2Array()
	extras.resize(bones.points.size())
	extras.fill(Vector2(0, LIT))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = bones.points
	arrays[Mesh.ARRAY_NORMAL] = bones.normals
	arrays[Mesh.ARRAY_COLOR] = bones.colors
	arrays[Mesh.ARRAY_TEX_UV] = bones.on
	arrays[Mesh.ARRAY_TEX_UV2] = extras
	arrays[Mesh.ARRAY_CUSTOM0] = bones.stuff
	arrays[Mesh.ARRAY_INDEX] = tris
	return Better.build(arrays, {})
