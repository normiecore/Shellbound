class_name GameClock
extends RefCounted
## Real time, plus an offset that only the test menu uses to try a later evening early.

const TEST_RATE := 160.0  ## Frames a second in tests, the same as in scripts/test.py.

static var _test_start := OS.get_environment("TEST_CLOCK").to_float()

var skipped := 0.0


func now() -> float:
	return time() + skipped


## The real time. In tests it starts when they say and goes on with the frames, so that they always go the same way.
static func time() -> float:
	var seconds := Time.get_unix_time_from_system()  # In steps on purpose: see works() in friends/apple.gd.
	if _test_start != 0.0:
		seconds = _test_start + Engine.get_process_frames() / TEST_RATE
	return seconds


func local_hour() -> float:
	return hour_of(now())


## The same as the light goes by it, which follows the time of year. See core/season.gd.
func light_hour() -> float:
	return Season.light_hour(local_hour(), now())


## What the clock on the wall says at a moment.
static func hour_of(at: float) -> float:
	return fposmod((at + zone()) / 3600.0, 24.0)


## How far the phone's own time is ahead of UTC, in seconds. Read off the two clocks, because the engine's own answer is an
## hour out in Newfoundland and the Marquesas, which are some hours and a half behind. Zones go by quarters of an hour.
static func zone() -> float:
	var here := Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system())
	return snappedf(here - Time.get_unix_time_from_system(), 900.0)


## Takes the hour that the light goes by, light_hour() above.
static func light_at(hour: float) -> String:
	if hour >= 5.0 and hour < 8.0:
		return "dawn"
	if hour >= 8.0 and hour < 17.0:
		return "day"
	if hour >= 17.0 and hour < 20.0:
		return "dusk"
	return "night"
