class_name Limits
extends RefCounted
## How the stress test finds what a phone can take. Nothing here draws or knows about the phone. It is told how frames went
## and says how much to draw next, so a test can play it through with a pretend phone. The page is stress_page.gd.


## Whether a stretch of frames was a steady 60 a second.
class Stretch extends RefCounted:
	const SLOW := 0.025  ## A frame longer than this was missed.
	const LEAST := 58.0  ## Frames a second.
	const MOST_SLOW := 0.03  ## Part of the frames that may be missed. The phone has other things to do too.

	var frames := 0
	var seconds := 0.0
	var slow := 0

	func add(took: float) -> void:
		frames += 1
		seconds += took
		slow += int(took > SLOW)

	func rate() -> float:
		return frames / seconds if seconds > 0.0 else 0.0

	func is_steady() -> bool:
		return rate() >= LEAST and slow <= frames * MOST_SLOW


## Climbs until it is too much, then halves the gap between what went well and what didn't.
class Climb extends RefCounted:
	const FASTER := 1.3
	const NEAR := 0.05  ## Close enough: the gap is this part of what went well.

	var many := 0  ## How much to draw now.
	var good := -1  ## The most that was steady, or -1 if not even nothing was.
	var bad := -1  ## The least that wasn't, or -1 if nothing was too much.
	var done := false
	var _again := false
	var _most: int
	var _first: int

	func _init(first: int, most: int) -> void:
		_first = first
		_most = most

	## One bad stretch can be bad luck, so it is tried twice.
	func tell(steady: bool) -> void:
		if not steady and not _again:
			_again = true
			return
		_again = false
		if steady:
			good = many
		else:
			bad = many
		if bad < 0:
			done = many >= _most
			many = mini(maxi(_first, ceili(many * FASTER)), _most)
		elif good < 0 or bad - good <= maxi(1, floori(good * NEAR)):
			done = true
		else:
			many = (good + bad) / 2


## Goes on drawing as much as was steady while the phone warms up, and takes some away whenever it no longer is.
class Warm extends RefCounted:
	const LESS := 0.92

	var many := 0
	var drops := 0
	var _bad := 0

	func _init(from: int) -> void:
		many = maxi(from, 0)

	## Returns whether there is less to draw now.
	func tell(steady: bool) -> bool:
		_bad = 0 if steady else _bad + 1
		if _bad < 2 or many == 0:
			return false
		_bad = 0
		drops += 1
		many = mini(many - 1, floori(many * LESS))
		return true
