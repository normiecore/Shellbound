class_name GameClock
extends RefCounted
## Real time, plus an offset that only the test menu uses to try a later evening early.

var skipped := 0.0


func now() -> float:
	return Time.get_unix_time_from_system() + skipped


func local_hour() -> float:
	var minutes: float = Time.get_time_zone_from_system().bias
	return fposmod((now() + minutes * 60.0) / 3600.0, 24.0)


static func light_at(hour: float) -> String:
	if hour >= 5.0 and hour < 8.0:
		return "dawn"
	if hour >= 8.0 and hour < 17.0:
		return "day"
	if hour >= 17.0 and hour < 20.0:
		return "dusk"
	return "night"
