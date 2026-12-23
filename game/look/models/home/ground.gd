extends RefCounted
## Floors, fences and things that lie on the ground. See FurnitureModels for what these constants mean, and Joins for the
## pieces that run on into their neighbours.

const HEIGHT := {"picket_fence": 0.80, "hedge": 0.72, "gate": 0.95, "deck": 0.055, "mosaic": 0.05, "checker_tile": 0.055, "sand_garden": 0.42,
	"round_rug": 0.05, "long_mat": 0.05, "picnic_blanket": 0.36, "bunting": 2.30}
const FLOOR := Vector3(0, -0.23, 0)  ## Sitting on something flat, from the middle of a tile.
const SEATS := {"round_rug": [[FLOOR, 0.0, "floor"]], "long_mat": [[FLOOR, 0.0, "floor"]], "picnic_blanket": [[FLOOR, 0.0, "floor"]]}
const UNDER := {"picket_fence": [0.60, 0.20, 0.70], "hedge": [0.62, 0.42, 0.82], "gate": [[-0.44, 0, 0.17, 0.17, 0.75], [0.44, 0, 0.17, 0.17, 0.75], [0, 0, 0.5, 0.14, 0.35]],
	"deck": [0.62, 0.62, 0.45], "mosaic": [0.62, 0.62, 0.35], "checker_tile": [0.62, 0.62, 0.35], "sand_garden": [1.18, 1.18, 0.75], "round_rug": [1.16, 1.16, 0.45],
	"long_mat": [1.65, 0.56, 0.42], "picnic_blanket": [1.12, 1.12, 0.40], "bunting": [[-1.38, 0, 0.28, 0.28, 0.75], [1.38, 0, 0.28, 0.28, 0.75]]}
const TOUCH := {"gate": [Vector3(0, 0.45, 0), Vector3(-0.35, 0.5, 0), Vector3(0.35, 0.5, 0)],
	"sand_garden": [Vector3(0, 0.08, 0), Vector3(-0.6, 0.1, -0.6), Vector3(0.6, 0.1, -0.6), Vector3(-0.6, 0.1, 0.6), Vector3(0.6, 0.1, 0.6)],
	"bunting": [Vector3(0, 1.80, 0), Vector3(-0.75, 1.85, 0), Vector3(0.75, 1.85, 0), Vector3(-1.38, 1.1, 0), Vector3(1.38, 1.1, 0)]}
const TILE := Color("4f93a3")
const RUG := Color("c95f4a")
const PAINT := {"picket_fence": Joins.WHITE, "gate": HomeKit.SEA, "mosaic": HomeKit.CORAL, "checker_tile": TILE, "round_rug": RUG, "long_mat": HomeKit.SEA,
	"picnic_blanket": HomeKit.CORAL, "bunting": HomeKit.CORAL}
const MOVES := {"gate": {"left": Vector3(-0.40, 0, 0), "right": Vector3(0.40, 0, 0)}, "sand_garden": {"rake": Vector3(0.86, 0.17, 0)}, "bunting": {"flags": Vector3(0, 2.12, 0)}}
const MATTER := {"picket_fence": "wood", "hedge": "earth", "gate": "wood", "deck": "wood", "mosaic": "stone", "checker_tile": "stone", "sand_garden": "stone",
	"round_rug": "cloth", "long_mat": "cloth", "picnic_blanket": "cloth", "bunting": "wood"}
const PATTERNS := ["", "rings", "spiral", "scales"]  ## What the sand can be raked into. The first is waves.
const ROCKS := [[Vector3(-0.36, 0, -0.30), 0.20, 0.30], [Vector3(0.38, 0, -0.12), 0.15, 0.17], [Vector3(-0.08, 0, 0.42), 0.13, 0.12]]  ## Where, how wide, how tall.
const DISHES := [Vector3(0.10, 0.045, 0.05), Vector3(-0.22, 0.045, 0.02), Vector3(-0.02, 0.045, -0.26)]  ## Where bowls stand on the blanket.
const GRID := Color("efe4cd")


static func drawn(thing: Dictionary, _sim: Sim) -> String:
	var how: String = PATTERNS[int(HomeSet.own(thing, "sand", 0)) % PATTERNS.size()] if thing.id == "sand_garden" else ""
	return thing.id + ("~" + how if how != "" else "")


## What the bowls on a blanket are, and which way a gate stands open.
static func dress(node: Node3D, thing: Dictionary, look: Look, _sim: Sim) -> void:
	if thing.id == "gate":
		swing(node, float(HomeSet.own(thing, "open", 0)))
	elif thing.id == "picnic_blanket":
		var on: Array = HomeSet.own(thing, "dishes", [])
		for i in mini(on.size(), DISHES.size()):
			look.put_mesh(FoodModels.bowl(on[i]), node, DISHES[i])


## 0 is shut, and 1 and -1 are open to either side.
static func swing(gate: Node3D, k: float) -> void:
	gate.get_node("left").rotation.y = -1.45 * k
	gate.get_node("right").rotation.y = 1.45 * k


static func make_more() -> void:
	Joins.make_all()
	for how: String in PATTERNS.slice(1):
		ObjectModels.get_mesh("sand_garden~" + how)


# --- Fences -------------------------------------------------------------------------------------------------------------


static func _picket_fence(m: MeshKit) -> void:
	Joins._draw_picket_fence(m, "alone")


static func _hedge(m: MeshKit) -> void:
	Joins._draw_hedge(m, "alone")


## Two posts. The two halves of the gate hang between them.
static func _gate(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 0.445, 0, 0), Vector3(s * 0.445, 0.84, 0)], [0.060, 0.052], HomeKit.PALE_WOOD, 9, 1)
		m.ball(Vector3(s * 0.445, 0.875, 0), Vector3(0.075, 0.070, 0.075), HomeKit.PALE_WOOD.lightened(0.10), 11, 7)
		HomeKit.binding(m, Vector3(s * 0.445, 0.22, 0), 0.064, 0.05, 2)
		HomeKit.binding(m, Vector3(s * 0.445, 0.60, 0), 0.062, 0.05, 2)


static func _gate__left(m: MeshKit) -> void:
	_leaf(m, -1.0)


static func _gate__right(m: MeshKit) -> void:
	_leaf(m, 1.0)


## Half a gate: rounded slats that climb towards the post, two rails and a brace.
static func _leaf(m: MeshKit, s: float) -> void:
	m.part(1, "hang")
	for y: float in [0.22, 0.56]:
		m.box(Vector3(s * 0.205, y, 0), Vector3(0.37, 0.065, 0.032), HomeKit.SEA.darkened(0.08), Vector3.ZERO, 0.0)
	HomeKit.plank(m, Vector3(s * 0.36, 0.24, 0), Vector3(s * 0.05, 0.54, 0), 0.030, 0.05, HomeKit.SEA.darkened(0.08))
	for i in 4:
		var x := 0.055 + i * 0.098
		Joins.picket(m, Vector3(s * x, 0.05, 0), 0.62 + 0.14 * sin((x + 0.02) / 0.40 * PI * 0.5) - 0.02, Vector3(1, 0, 0), HomeKit.SEA, 0.043)
	if s > 0.0:
		for z: float in [-0.036, 0.036]:  # A knob on either side.
			m.ball(Vector3(0.055, 0.42, z), 0.030, HomeKit.BRASS, 9, 6)


# --- Floors -------------------------------------------------------------------------------------------------------------


## Five planks from edge to edge, so that one tile runs straight on into the next.
static func _deck(m: MeshKit) -> void:
	var tones := [Color("b9925f"), Color("c49d6c"), Color("ad8757"), Color("bf9664"), Color("b48d5e")]
	for i in 5:
		m.part(1 + i, "lay")
		var z := -0.4 + i * 0.2
		var cut: float = [2.0, 0.18, 2.0, -0.22, 2.0][i]  # Some are in two lengths.
		for span: Vector2 in [Vector2(-0.5, 0.5)] if cut > 1.0 else [Vector2(-0.5, cut - 0.006), Vector2(cut + 0.006, 0.5)]:
			_board(m, span, z, m.vary(tones[i], 0.03))
			for x: float in [span.x + 0.055, span.y - 0.055]:
				for dz: float in [-0.05, 0.05]:
					m.ball(Vector3(x, 0.053, z + dz), Vector3(0.011, 0.004, 0.011), HomeKit.IRON.lightened(0.1), 5, 3)
	m.box(Vector3(0, 0.012, 0), Vector3(1.0, 0.02, 0.98), HomeKit.DARK_WOOD.darkened(0.35), Vector3.ZERO, 0.0)


## A plank with rounded long edges and a little grain.
static func _board(m: MeshKit, span: Vector2, z: float, color: Color) -> void:
	var o := m.rng.randf() * 9.0
	m.surf(maxi(2, roundi((span.y - span.x) * 9.0)), 6, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 6.0)
		return Vector3(lerpf(span.x, span.y, u), [0.0, 0.040, 0.052, 0.054, 0.052, 0.040, 0.0][i], z + [-0.095, -0.095, -0.080, 0.0, 0.080, 0.095, 0.095][i]),
		func(u: float, v: float, _p: Vector3) -> Color:
			return color.darkened(0.10 * maxf(0.0, sin(u * (span.y - span.x) * 7.0 + v * 5.0 + o)) + (0.12 if v < 0.2 or v > 0.8 else 0.0)), false, false)


## One small glazed chip: four corners in the plane, a bevel, and a flat top.
static func _chip(m: MeshKit, corners: Array, color: Color, high := 0.048, gap := 0.008) -> void:
	var middle := Vector2.ZERO
	for c: Vector2 in corners:
		middle += c / corners.size()
	var foot := []
	var top := []
	for c: Vector2 in corners:
		var d := (c - middle)
		var out := d.length()
		foot.append(middle + d * maxf(0.2, 1.0 - gap / out))
		top.append(middle + d * maxf(0.1, 1.0 - (gap + 0.014) / out))
	var inside := Vector3(middle.x, 0, middle.y)
	var up := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	var n := corners.size()
	for i in n:
		m.quad(up.call(foot[i], high - 0.014), up.call(foot[(i + 1) % n], high - 0.014), up.call(top[(i + 1) % n], high), up.call(top[i], high), color.darkened(0.06), inside)
	m.quad(up.call(top[0], high), up.call(top[1], high), up.call(top[2], high), up.call(top[3], high), color, inside)


## Chips laid in rings round one corner. A band leaves by the middle of two sides, so four tiles turned the right way
## make a circle, and others make waves. The same colours stand either side of that middle, so any turn meets well.
static func _mosaic(m: MeshKit) -> void:
	m.part(1, "set")
	m.box(Vector3(0, 0.017, 0), Vector3(1.0, 0.034, 1.0), GRID.darkened(0.16), Vector3.ZERO, 0.0)
	var wide := 1.0 / 9.0
	for ring in 13:
		m.part(2 + mini(ring / 3, 3), "hang")
		var count := maxi(1, roundi((ring + 0.5) * wide * PI * 0.5 / 0.135))
		for i in count:
			var corners := []
			var clipped := true
			for c: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
				var a := (i + c.x) / count * PI * 0.5
				var p := Vector2(cos(a), sin(a)) * (ring + c.y) * wide
				if p.x < 0.995 and p.y < 0.995:
					clipped = false
				corners.append(Vector2(minf(p.x, 1.0), minf(p.y, 1.0)) - Vector2(0.5, 0.5))
			var size := absf((corners[2] - corners[0]).cross(corners[3] - corners[1])) * 0.5
			if clipped or size < 0.0022:
				continue
			var color := HomeKit.CORAL if ring in [3, 5] else HomeKit.CORAL.lightened(0.10) if ring == 4 else Color("e9b44c") if ring == 0 else Color("4f93a3") if ring >= 11 else GRID
			_chip(m, corners, m.vary(color, 0.025), 0.048, 0.007)


## Four glazed squares, light and dark by turns. The next tile carries on the pattern.
static func _checker_tile(m: MeshKit) -> void:
	m.part(1, "set")
	m.box(Vector3(0, 0.017, 0), Vector3(1.0, 0.034, 1.0), GRID.darkened(0.22), Vector3.ZERO, 0.0)
	for i in 4:
		m.part(2 + i, "set")
		var at := Vector2(-0.25 + 0.5 * (i % 2), -0.25 + 0.5 * (i / 2))
		var color := TILE if (i % 2 + i / 2) % 2 == 0 else Color("f3e9d4")
		var tone := m.vary(color, 0.02)
		m.surf(12, 5, func(u: float, v: float) -> Vector3:  # A shallow pillow, square with soft corners.
			var a := u * TAU + PI * 0.25
			var k := pow(pow(absf(cos(a)), 9.0) + pow(absf(sin(a)), 9.0), -1.0 / 9.0)
			var j := roundi(v * 5.0)
			var r: float = [0.241, 0.241, 0.225, 0.15, 0.07, 0.0][j] * k
			return Vector3(at.x + cos(a) * r, [0.02, 0.040, 0.050, 0.053, 0.054, 0.054][j], at.y + sin(a) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return tone.darkened(0.10 if v < 0.3 else 0.0), true)


# --- Sand ---------------------------------------------------------------------------------------------------------------


static func _sand_garden(m: MeshKit) -> void:
	_tray(m)
	for i in 9:  # Waves from side to side, that part round the rocks.
		var z := -0.70 + i * 0.175
		_ridge(m, range(33).map(func(j: int) -> Vector3:
			var x := lerpf(-0.80, 0.80, j / 32.0)
			var p := Vector3(x, 0, z + 0.045 * sin(x * 7.5))
			for rock: Array in ROCKS:
				var d: Vector3 = p - rock[0]
				var near: float = rock[1] + 0.05
				if absf(d.x) < near * 1.9:
					p.z += signf(d.z) * maxf(0.0, near * sqrt(maxf(0.0, 1.0 - pow(d.x / (near * 1.9), 2.0))) - absf(d.z)) * 0.9
			return p))


static func _sand_garden_rings(m: MeshKit) -> void:
	_tray(m)
	for i in ROCKS.size():
		for k in 6:
			var r: float = ROCKS[i][1] + 0.075 + k * 0.115
			var count := maxi(16, roundi(r * 44.0))
			_broken(m, range(count + 1).map(func(j: int) -> Vector3: return ROCKS[i][0] + Vector3(cos(j * TAU / count), 0, sin(j * TAU / count)) * r), func(p: Vector3) -> bool:
				return range(ROCKS.size()).all(func(o: int) -> bool: return o == i or p.distance_to(ROCKS[o][0]) - ROCKS[o][1] > r - ROCKS[i][1] + 0.05))


static func _sand_garden_spiral(m: MeshKit) -> void:
	_tray(m)
	_broken(m, range(121).map(func(j: int) -> Vector3:
		var a := 1.2 + pow(j / 120.0, 0.62) * TAU * 6.4
		return Vector3(cos(a), 0, sin(a)) * (0.02 + a * 0.0245)), _clear_of_rocks)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_broken(m, range(9).map(func(j: int) -> Vector3:
			var a := j / 8.0 * PI * 0.5
			return Vector3(s.x * (0.82 - 0.22 * cos(a)), 0, s.y * (0.82 - 0.22 * sin(a)))), _clear_of_rocks)


## Rows of half circles, each row in the gaps of the last, like the scales of a fish.
static func _sand_garden_scales(m: MeshKit) -> void:
	_tray(m)
	for row in 5:
		for i in 5:
			var at := Vector3(-0.80 + i * 0.40 + (0.20 if row % 2 else 0.0), 0, 0.80 - row * 0.32)
			for r: float in [0.205, 0.105]:
				_broken(m, range(11).map(func(j: int) -> Vector3: return at + Vector3(-cos(j * PI / 10.0) * r, 0, -sin(j * PI / 10.0) * r * 1.45)), _clear_of_rocks)


static func _clear_of_rocks(p: Vector3) -> bool:
	return ROCKS.all(func(rock: Array) -> bool: return p.distance_to(rock[0]) > rock[1] + 0.035)


## Draws only as much of a ridge as lies on the sand and where `ok` allows it.
static func _broken(m: MeshKit, line: Array, ok: Callable) -> void:
	var piece := []
	for p: Vector3 in line:
		if absf(p.x) < 0.815 and absf(p.z) < 0.815 and ok.call(p):
			piece.append(p)
			continue
		if piece.size() > 2:
			_ridge(m, piece)
		piece = []
	if piece.size() > 2:
		_ridge(m, piece)


## One raised line that the rake leaves between its teeth.
static func _ridge(m: MeshKit, line: Array) -> void:
	var n := line.size() - 1
	m.surf(n, 2, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n)
		var along: Vector3 = (line[mini(i + 1, n)] - line[maxi(i - 1, 0)]).normalized()
		var thin := smoothstep(0.0, 0.12, minf(u, 1.0 - u) + 0.03)
		return line[i] + along.cross(Vector3.UP) * (v - 0.5) * 0.070 * thin + Vector3(0, 0.094 + 0.024 * thin * (1.0 - absf(v - 0.5) * 2.0), 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("fff6df") if absf(v - 0.5) < 0.1 else Color("d3bb8c"), false, false)


## A shallow box of pale sand with three mossy rocks in it.
static func _tray(m: MeshKit) -> void:
	m.part(1, "lay")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-0.97, 0.075, s * 0.905), Vector3(0.97, 0.075, s * 0.905)], [0.078, 0.078], m.vary(HomeKit.WOOD, 0.03), 10, 2)
	m.part(2, "lay")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.905, 0.080, -0.88), Vector3(s * 0.905, 0.080, 0.88)], [0.074, 0.074], m.vary(HomeKit.WOOD.lightened(0.06), 0.03), 10, 2)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		m.ball(Vector3(s.x * 0.905, 0.085, s.y * 0.905), Vector3(0.092, 0.095, 0.092), HomeKit.DARK_WOOD, 9, 6)
	m.part(3, "set")
	m.surf(8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.72, 0.095, (v - 0.5) * 1.72), func(_u: float, _v: float, _p: Vector3) -> Color: return m.vary(Color("ead6ab"), 0.012), false, false)
	m.part(4, "set")
	for rock: Array in ROCKS:
		var r: float = rock[1]
		var tall: float = rock[2]
		m.ball(rock[0] + Vector3(0, 0.08 + tall * 0.25, 0), Vector3(r, tall * 0.75, r * 0.86), m.vary(HomeKit.DARK_STONE, 0.03), 13, 8, 0.07)
		m.ball(rock[0] + Vector3(-r * 0.2, 0.08 + tall * 0.66, r * 0.05), Vector3(r * 0.66, tall * 0.36, r * 0.58), HomeKit.LEAF, 10, 6, 0.08)


## It lies along the edge, teeth up, until somebody uses it.
static func _sand_garden__rake(m: MeshKit) -> void:
	m.part(1, "lay")
	m.stick(Vector3(0.905, 0.185, 0.72), Vector3(0.905, 0.185, -0.55), 0.024, HomeKit.PALE_WOOD, 8)
	m.stick(Vector3(0.76, 0.185, -0.56), Vector3(0.985, 0.185, -0.56), 0.028, HomeKit.CORAL, 8)
	for i in 4:
		m.stick(Vector3(0.785 + i * 0.060, 0.185, -0.56), Vector3(0.785 + i * 0.060, 0.255, -0.59), 0.013, HomeKit.CORAL, 5)


# --- Cloth --------------------------------------------------------------------------------------------------------------


## A rope of rags, wound round and round and stitched flat.
static func _round_rug(m: MeshKit) -> void:
	var bands := [HomeKit.GOLD, HomeKit.CREAM, RUG, RUG, HomeKit.CREAM, Color("4f7f86"), HomeKit.CREAM, RUG, RUG]
	for part in 3:
		m.part(1 + part, "rope")
		m.surf(44, 6, func(u: float, v: float) -> Vector3:
			var r := (part * 3 + v * 3.0) / 9.0 * 0.93
			var ring := absf(sin(v * 3.0 * PI))
			return Vector3(cos(u * TAU) * r, 0.022 + 0.026 * ring if part < 2 or v < 1.0 else 0.004, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color:
				var band := mini(part * 3 + int(v * 2.99), 8)
				var c: Color = bands[band]
				return c.darkened(0.09 if int(u * 44.0 + band) % 2 else 0.0), true, false)
	m.part(4, "hang")
	for i in 30:  # A short fringe all round.
		var a := i * TAU / 30.0
		var d := Vector3(cos(a), 0, sin(a))
		m.stick(d * 0.90 + Vector3(0, 0.02, 0), d * 0.985 + Vector3(0, 0.014, 0), 0.016, HomeKit.CREAM, 4)


## A long woven runner with diamonds down the middle.
static func _long_mat(m: MeshKit) -> void:
	m.part(1, "rope")
	m.surf(54, 12, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.70, 0.036 + 0.008 * sin(u * 17.0) * sin(v * PI), (v - 0.5) * 0.84), func(u: float, v: float, _p: Vector3) -> Color:
			var x := (u - 0.5) * 2.70
			var side := absf(v - 0.5) * 2.0
			var end := 1.35 - absf(x)
			if side > 0.80:
				return HomeKit.CREAM if side < 0.92 else HomeKit.SEA.darkened(0.12)
			if end < 0.32:
				return [HomeKit.GOLD, HomeKit.CREAM, HomeKit.CORAL][int(end / 0.107) % 3]
			var d := absf(fposmod(x + 0.25, 0.5) - 0.25) / 0.25 + side / 0.80
			return HomeKit.GOLD if d < 0.42 else HomeKit.CREAM if d < 1.0 else HomeKit.SEA, false, false)
	m.part(2, "hang")
	for i in 13:
		for s: float in [-1.0, 1.0]:
			var z := -0.39 + i * 0.065
			m.stick(Vector3(s * 1.34, 0.032, z), Vector3(s * 1.46, 0.014, z + 0.01 * sin(i * 3.0)), 0.013, HomeKit.CREAM, 4)


## A checked cloth thrown down not quite straight, and a basket with a lid at the back corner.
static func _picnic_blanket(m: MeshKit) -> void:
	m.part(1, "drape")
	m.surf(32, 32, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.88
		var z := (v - 0.5) * 1.88
		var edge := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
		return Vector3(x + 0.015 * sin(z * 9.0) * edge, 0.028 + 0.010 * sin(x * 6.0 + z * 3.0) + 0.006 * sin(z * 11.0) - 0.010 * smoothstep(0.9, 1.0, edge), z + 0.015 * sin(x * 8.0) * edge),
		func(u: float, v: float, _p: Vector3) -> Color:
			var a := int(minf(u, 0.999) * 8.0) % 2
			var b := int(minf(v, 0.999) * 8.0) % 2
			return HomeKit.CORAL if a and b else HomeKit.CORAL.lerp(HomeKit.CREAM, 0.42) if a or b else HomeKit.CREAM, false, false)
	m.xf = Transform3D(Basis(Vector3.UP, 0.62), Vector3(-0.765, 0.03, -0.765))
	var cane := Color("c08a4c")
	m.part(2, "shape")
	var weave := func(u: float, v: float, _p: Vector3) -> Color: return cane.darkened(0.18 if (int(u * 19.9) + int(v * 4.9)) % 2 else 0.0)
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 3.5) + pow(absf(sin(a)), 3.5), -1.0 / 3.5) * (0.88 + 0.12 * v)
		return Vector3(cos(a) * k * 0.185, 0.165 * v, sin(a) * k * 0.135), weave, true)
	m.part(3, "lay")
	m.ball(Vector3(0, 0.165, 0), Vector3(0.200, 0.040, 0.150), cane.lightened(0.10), 16, 6)
	m.surf(5, 5, func(u: float, v: float) -> Vector3:  # A cloth shut in the lid.
		return Vector3((u - 0.5) * 0.17, 0.172 - 0.085 * v * v, 0.128 + 0.030 * smoothstep(0.0, 0.4, v)), HomeKit.CREAM, false, false)
	m.part(4, "hang")
	m.tube([Vector3(-0.185, 0.13, 0), Vector3(-0.150, 0.26, 0), Vector3(0, 0.315, 0), Vector3(0.150, 0.26, 0), Vector3(0.185, 0.13, 0)], [0.016, 0.016, 0.018, 0.016, 0.016], cane.darkened(0.12), 6, 12)
	m.xf = Transform3D.IDENTITY


## Two posts, with a string of flags between them that hangs in a separate piece.
static func _bunting(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 1.385, 0, 0), Vector3(s * 1.385, 2.19, 0)], [0.058, 0.044], HomeKit.PALE_WOOD, 9, 1)
		m.ball(Vector3(s * 1.385, 2.225, 0), Vector3(0.072, 0.070, 0.072), HomeKit.GOLD, 11, 7)
		m.ball(Vector3(s * 1.385, 0.03, 0), Vector3(0.105, 0.065, 0.105), HomeKit.STONE, 11, 6, 0.05)
		HomeKit.binding(m, Vector3(s * 1.385, 2.12, 0), 0.054, 0.07, 3)


static func _string_at(t: float) -> Vector3:
	return Vector3(lerpf(-1.36, 1.36, t), 2.12 - 0.60 * t * (1.0 - t), 0)


static func _bunting__flags(m: MeshKit) -> void:
	m.part(1, "rope")
	m.tube(range(9).map(func(i: int) -> Vector3: return _string_at(i / 8.0)), range(9).map(func(_i: int) -> float: return 0.012), HomeKit.ROPE, 5, 16)
	m.part(2, "hang")
	var tones := [HomeKit.CORAL, HomeKit.CREAM, HomeKit.GOLD, HomeKit.CORAL, HomeKit.SEA]
	for i in 11:
		var a := _string_at((i + 0.10) / 11.0)
		var b := _string_at((i + 0.90) / 11.0)
		var color: Color = tones[i % 5]
		m.surf(6, 5, func(u: float, v: float) -> Vector3:
			var top := a.lerp(b, u)
			var tip := (a + b) * 0.5 - Vector3(0, 0.235, 0)
			return top.lerp(tip, v) + Vector3(0, 0, 0.022 * sin(u * PI * 2.0 + i) * sin(v * PI) + 0.004), func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.14) if v < 0.12 else color,
			false, false, func(_u: float, v: float) -> float: return 0.035 * v)
