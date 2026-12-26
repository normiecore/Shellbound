class_name Pull
extends RefCounted
## How a tray with rows of things is pulled up by a finger: it goes to any height and settles where whole rows show. The satchel
## and every other tray of things use this, so that they feel the same. It only knows sizes. Whoever has the tray draws it.

const STEP := 30.0  ## Higher than its lowest by this much, it is up.
const MARK := 44.0  ## The button that does the same.

var up := false  ## Higher than its lowest.
var rise := 0.0  ## How far it has come up: 0 is its lowest, 1 as high as it goes.
var want := 1.0  ## Where it comes to rest when it is up.
var high: float:  ## The height now.
	get: return lerpf(_low, full(), rise)
var _head := 0.0
var _row := 1.0
var _count := 0
var _low := 0.0
var _highest := 0.0
var _finger := -1.0  ## The height the finger asks for while it pulls.


## What lies above the rows, one row, how many of them there are, and the lowest and highest it may be. Call it whenever one
## changes. As many rows stay in sight as before, or it would grow by itself and cut one in half when there are more things.
func fit(head: float, row: float, count: int, low: float, highest: float) -> void:
	if head == _head and maxf(1.0, row) == _row and count == _count and low == _low and highest == _highest:
		return
	var shown := rows()
	var was := high
	_head = head
	_row = maxf(1.0, row)
	_count = count
	_low = low
	_highest = highest
	if up and _finger < 0.0:
		want = 1.0 if shown < 2 else _part(tall(mini(shown, _fits())))
		rise = _part(was)


## As high as it goes: all the rows there are, or as many whole ones as there is room for.
func full() -> float:
	return maxf(_low, tall(_fits()))


## Height with this many whole rows.
func tall(rows_shown: int) -> float:
	return _head + rows_shown * _row + 8.0


## How many rows are in sight where it comes to rest, 0 at its lowest. This is what to keep for the next time.
func rows() -> int:
	return roundi((lerpf(_low, full(), want) - _head - 8.0) / _row) if up else 0


## How far the rows can be slid, or so many of them if fewer are shown than it is sized for.
func widest(count := _count) -> float:
	return maxf(0.0, tall(count) - lerpf(_low, full(), want if up else 0.0))


## A finger pulls it by this much, up is more than 0.
func drag(points: float) -> void:
	_finger = clampf((high if _finger < 0.0 else _finger) + points, _low, full())
	up = _finger > _low + STEP
	rise = _part(_finger)
	want = rise if up else 1.0


## The finger has gone, this fast. It goes on to the nearest height that shows whole rows.
func let_go(speed := 0.0) -> void:
	if _finger < 0.0:
		return
	var at := clampf(_finger + speed * 0.08, _low, full())
	_finger = -1.0
	var best := 0
	for i in range(1, _fits() + 1):
		if tall(i) > _low + STEP and absf(tall(i) - at) < absf((tall(best) if best > 0 else _low) - at):
			best = i
	up = best > 0
	want = _part(tall(best)) if up else 1.0


## All the way up, or down to its lowest.
func go(all: bool) -> void:
	_finger = -1.0
	up = all
	want = 1.0


## There at once with this many rows, as it was left the last time. 0 is its lowest.
func begin(rows_shown := 0) -> void:
	var count := mini(rows_shown, _fits())
	_finger = -1.0
	up = tall(count) > _low + STEP
	want = _part(tall(count)) if up else 1.0
	rise = want if up else 0.0


func step(dt: float, still := false) -> void:
	if _finger < 0.0:
		var to := want if up else 0.0
		rise = to if still or absf(to - rise) < 0.001 else lerpf(rise, to, 1.0 - exp(-dt * 12.0))


func _fits() -> int:
	return maxi(0, mini(_count, floori((_highest - _head - 8.0) / _row)))


func _part(height: float) -> float:
	return clampf((height - _low) / maxf(1.0, full() - _low), 0.0, 1.0)


## What a finger does that came down on the rows or above them and has gone this far: it moves the "tray", slides the "rows", or
## "" for neither. `down` is how far the rows are slid. `slid` is that this finger has slid them, and then it goes on doing that.
static func moves(is_up: bool, on_rows: bool, by: Vector2, down: float, slid: bool) -> String:
	if on_rows and is_up and (down > 0.0 or slid):  # Rows slide back to their beginning first.
		return "rows"
	var upright := absf(by.y) > absf(by.x) * 1.2
	if upright and (is_up and (by.y > Tray.PULLED if on_rows else absf(by.y) > 8.0) or not is_up and not on_rows and by.y < -8.0):
		return "tray"
	return "rows" if on_rows and is_up and by.y < -8.0 else ""


## How far the rows are slid a moment later, when no finger is on them: they come to rest with none cut in half.
static func rest(down: float, row: float, widest_down: float, dt: float, still := false) -> float:
	var to := clampf(roundf(down / row) * row, 0.0, widest_down)
	return to if still or absf(to - down) < 0.5 else lerpf(down, to, 1.0 - exp(-dt * 12.0))


## The button, with a picture of what it changes to: many rows, or one. An arrow would look like the button that closes the tray.
static func mark(on: CanvasItem, box: Rect2, held: bool, is_full: bool) -> void:
	Tray.well(on, box, false, held)
	for x in 3:
		for y: float in ([0.0] if is_full else [-5.0, 5.0]):
			on.draw_rect(Rect2(box.get_center() + Vector2(x * 10.0 - 13.5, y - 3.5), Vector2(7, 7)), Color("fff4dc"))
