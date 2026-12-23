class_name CarvedLetters
extends RefCounted
## Fat round letters for names on signs: A to Z, 0 to 9, space, apostrophe and hyphen. Small letters are written large.
## Each is a few strokes in a box one unit high, laid down with Relief.stroke.

const ROOM := 0.36  ## Between one letter and the next, so that the strokes don't touch.
const GAP := 0.30  ## How wide a space is.


static func can_write(text: String) -> bool:
	if text.strip_edges() == "":
		return false
	for c in text.to_upper().replace("’", "'"):
		if c != " " and shape(c).is_empty():
			return false
	return true


## The strokes of one letter, each a list of points. Nothing if it isn't known.
static func shape(c: String) -> Array:
	match c:
		"A": return [[_p(0, 0), _p(0.35, 1)], [_p(0.35, 1), _p(0.70, 0)], [_p(0.14, 0.33), _p(0.56, 0.33)]]
		"B": return [_stem(), _bowl(1.0, 0.54, 0.26), _bowl(0.54, 0.0, 0.32)]
		"C": return [Relief.arc(_p(0.42, 0.5), _p(0.42, 0.5), 48, 312, 9)]
		"D": return [_stem(), _bowl(1.0, 0.0, 0.22)]
		"E": return [_stem(), [_p(0, 1), _p(0.50, 1)], [_p(0, 0.52), _p(0.42, 0.52)], [_p(0, 0), _p(0.50, 0)]]
		"F": return [_stem(), [_p(0, 1), _p(0.50, 1)], [_p(0, 0.52), _p(0.42, 0.52)]]
		"G": return [Relief.arc(_p(0.42, 0.5), _p(0.42, 0.5), 48, 350, 10), [_p(0.46, 0.44), _p(0.82, 0.44)]]
		"H": return [_stem(), _stem(0.60), [_p(0, 0.5), _p(0.60, 0.5)]]
		"I": return [_stem()]
		"J": return [[_p(0.46, 1), _p(0.46, 0.6)] + Relief.arc(_p(0.22, 0.26), _p(0.24, 0.26), 0, -165, 6)]
		"K": return [_stem(), [_p(0.56, 1), _p(0.02, 0.42)], [_p(0.20, 0.58), _p(0.60, 0)]]
		"L": return [_stem(), [_p(0, 0), _p(0.48, 0)]]
		"M": return [_stem(), [_p(0, 1), _p(0.41, 0.36)], [_p(0.41, 0.36), _p(0.82, 1)], _stem(0.82)]
		"N": return [_stem(), [_p(0, 1), _p(0.62, 0)], _stem(0.62)]
		"O": return [Relief.arc(_p(0.42, 0.5), _p(0.42, 0.5), 90, 450, 14)]
		"P": return [_stem(), _bowl(1.0, 0.42, 0.24)]
		"Q": return [Relief.arc(_p(0.42, 0.5), _p(0.42, 0.5), 90, 450, 14), [_p(0.50, 0.26), _p(0.82, -0.06)]]
		"R": return [_stem(), _bowl(1.0, 0.46, 0.24), [_p(0.24, 0.46), _p(0.56, 0)]]
		"S": return [Relief.arc(_p(0.29, 0.75), _p(0.27, 0.25), 35, 262, 7) + Relief.arc(_p(0.29, 0.25), _p(0.29, 0.25), 82, -145, 7)]
		"T": return [_stem(0.33), [_p(0, 1), _p(0.66, 1)]]
		"U": return [[_p(0, 1), _p(0, 0.6)] + Relief.arc(_p(0.31, 0.31), _p(0.31, 0.31), 180, 360, 7) + [_p(0.62, 0.6), _p(0.62, 1)]]
		"V": return [[_p(0, 1), _p(0.35, 0)], [_p(0.35, 0), _p(0.70, 1)]]
		"W": return [[_p(0, 1), _p(0.25, 0)], [_p(0.25, 0), _p(0.50, 0.70)], [_p(0.50, 0.70), _p(0.75, 0)], [_p(0.75, 0), _p(1.0, 1)]]
		"X": return [[_p(0, 1), _p(0.62, 0)], [_p(0.62, 1), _p(0, 0)]]
		"Y": return [[_p(0, 1), _p(0.33, 0.46)], [_p(0.66, 1), _p(0.33, 0.46)], [_p(0.33, 0.46), _p(0.33, 0)]]
		"Z": return [[_p(0, 1), _p(0.58, 1)], [_p(0.58, 1), _p(0, 0)], [_p(0, 0), _p(0.60, 0)]]
		"0": return [Relief.arc(_p(0.33, 0.5), _p(0.33, 0.5), 90, 450, 14)]
		"1": return [[_p(0, 0.76), _p(0.24, 1)], _stem(0.24)]
		"2": return [Relief.arc(_p(0.29, 0.71), _p(0.29, 0.29), 160, -35, 7) + [_p(0.02, 0.02)], [_p(0.0, 0), _p(0.58, 0)]]
		"3": return [Relief.arc(_p(0.26, 0.76), _p(0.26, 0.24), 150, -90, 7), Relief.arc(_p(0.26, 0.27), _p(0.29, 0.27), 90, -150, 7)]
		"4": return [[_p(0.40, 1), _p(0, 0.30)], [_p(0, 0.30), _p(0.60, 0.30)], [_p(0.42, 0.62), _p(0.42, 0)]]
		"5": return [[_p(0.50, 1), _p(0.06, 1)], [_p(0.06, 1), _p(0.03, 0.56)], Relief.arc(_p(0.26, 0.31), _p(0.30, 0.31), 130, -145, 8)]
		"6": return [Relief.arc(_p(0.30, 0.29), _p(0.30, 0.29), 90, 450, 12), [_p(0.44, 1), _p(0.14, 0.68), _p(0.0, 0.32)]]
		"7": return [[_p(0, 1), _p(0.56, 1)], [_p(0.56, 1), _p(0.18, 0)]]
		"8": return [Relief.arc(_p(0.29, 0.76), _p(0.24, 0.24), 90, 450, 11), Relief.arc(_p(0.29, 0.27), _p(0.29, 0.27), 90, 450, 12)]
		"9": return [Relief.arc(_p(0.30, 0.71), _p(0.30, 0.29), 90, 450, 12), [_p(0.60, 0.68), _p(0.46, 0.32), _p(0.16, 0)]]
		"'": return [[_p(0.04, 1.02), _p(0, 0.78)]]
		"-": return [[_p(0, 0.45), _p(0.28, 0.45)]]
	return []


static func _p(x: float, y: float) -> Vector2:
	return Vector2(x, y)


static func _stem(x := 0.0) -> Array:
	return [_p(x, 0), _p(x, 1)]


## From the stem at one height, round and back to it at another.
static func _bowl(top: float, foot: float, out: float) -> Array:
	var half := (top - foot) * 0.5
	return [_p(0, top)] + Relief.arc(_p(out, foot + half), _p(maxf(half, 0.24) if half < 0.4 else 0.42, half), 90, -90, 7) + [_p(0, foot)]


static func _wide(c: String) -> float:
	var most := 0.0
	for path: Array in shape(c):
		for p: Vector2 in path:
			most = maxf(most, p.x)
	return most


## Writes `text` about the middle of whatever `place` lays things on, as large as fits into `room` metres.
static func write(m: MeshKit, text: String, room: Vector2, lift: float, color: Color, place: Callable) -> void:
	text = text.to_upper().replace("’", "'").strip_edges()
	var wide := -ROOM
	for c in text:
		wide += (GAP if c == " " else _wide(c) + ROOM)
	var tall := minf(room.y / 1.24, room.x / (wide + 0.24) * 1.55)  # A long name is written narrower, up to a point.
	var across := minf(tall * 0.95, room.x / (wide + 0.24))
	var half := minf(tall * 0.125, across * 0.150)
	var x := -wide * across * 0.5
	for c in text:
		if c == " ":
			x += GAP * across
			continue
		var tint := m.vary(color, 0.02)
		for path: Array in shape(c):
			Relief.stroke(m, path.map(func(p: Vector2) -> Vector2: return Vector2(x + p.x * across, (p.y - 0.5) * tall)), half, lift, tint, place)
		x += (_wide(c) + ROOM) * across
