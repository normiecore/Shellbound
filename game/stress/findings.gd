class_name Findings
extends RefCounted
## What the stress test found on this phone, kept in a file of its own as it goes, so that nothing is lost if the phone
## closes the app in the middle. It stays on the phone until somebody sends it.

const FILE := "user://stress_test.json"
const ALLOWED := [260000, 180]  ## Triangles and draws in one view, as scripts/places.py holds every place to.
const GARDEN := 100 + Land.MOST  ## Squares in all three gardens at home with every extra one laid.
const CALLED := {"detail": "Plants in full detail", "things": "Separate things", "garden": "A whole garden"}

var data := {}


func is_empty() -> bool:
	return data.is_empty()


func read() -> void:
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	data = kept if kept is Dictionary and kept.get("parts") is Dictionary and kept.get("warm") is Array else {}
	if data.get("ended", "") == "running":  # Nobody stopped it.
		data.ended = "closed"


func begin(phone: Dictionary, version: String) -> void:
	data = {"version": version, "model": str(phone.get("model", "")), "system": str(phone.get("system", "")), "battery": float(phone.get("battery", -1.0)), "charging": bool(phone.get("charging", false)),
		"parts": {}, "warm": [], "warmed": 0.0, "away": 0, "ended": "running", "now": {}}
	save()


## One stretch while it grows. The most that was steady is what counts.
func growing(what: String, one: Dictionary, steady: bool) -> void:
	data.now = one.merged({"part": what})
	if not data.parts.has(what):
		data.parts[what] = {"many": -1}
	if steady and int(one.many) > int(data.parts[what].many):
		data.parts[what].merge(one, true)
	save()


## Why it didn't grow any further: "frames", "memory", or "most" when the test itself has no more.
func reached(what: String, why: String) -> void:
	data.parts[what]["why"] = why
	save()


## One stretch while the phone warms up. Only what changed is kept: [seconds, squares, triangles, draws, frames, heat].
func warming(seconds: float, one: Dictionary, steady: bool, heat: int) -> void:
	data.now = one.merged({"part": "warm"})
	data.warmed = seconds
	if steady:
		var last: Array = data.warm[-1] if not data.warm.is_empty() else []
		if last.is_empty() or int(last[1]) != int(one.squares) or int(last[5]) != heat:
			data.warm.append([seconds, one.squares, one.triangles, one.draws, one.rate, heat])
	save()


func put_away() -> void:
	if data.get("ended", "") == "running":  # An iPhone tells of it twice.
		data.away += 1
		data.ended = "away"  # Whoever closes the app from here did so by hand.
		save()


func come_back() -> void:
	if data.get("ended", "") == "away":
		data.ended = "running"
		save()


func end(how: String, phone: Dictionary) -> void:
	data.ended = how
	data["battery_after"] = float(phone.get("battery", -1.0))
	data.charging = data.charging or bool(phone.get("charging", false))
	save()


func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


## For the page and for sending.
func report() -> String:
	if data.is_empty():
		return "Not run yet."
	var lines: Array[String] = ["Stress test, %s %s" % [GameName.text(), data.version]]
	if data.model:
		lines.append("%s, iOS %s" % [data.model, data.system])
	lines.append("")
	lines.append("At a steady 60 frames a second, before it warmed up:")
	for what: String in CALLED:
		if data.parts.has(what):
			lines.append("%s: %s" % [CALLED[what], _most(what, data.parts[what])])
	if data.parts.is_empty():
		lines.append("Nothing was found yet.")
	if not data.warm.is_empty():
		var last: Array = data.warm[-1]
		lines.append("")
		lines.append("After %s: %d squares, %s triangles, %d draws. That is %s times the triangles and %s times the draws we allow." % [_long(data.warmed), last[1], _commas(last[2]), last[3], _times(last[2], ALLOWED[0]), _times(last[3], ALLOWED[1])])
		for one: Array in data.warm.slice(-8):
			lines.append("From %s: %d squares, %s" % [_long(one[0]), one[1], Gauge.HEAT[clampi(int(one[5]), 0, 3)]])
	elif data.warmed > 0.0:
		lines.append("")
		lines.append("While it warmed up it was never steady.")
	lines.append("")
	lines.append(_ending())
	if data.battery >= 0.0 and data.get("battery_after", -1.0) >= 0.0:
		lines.append("Battery: %d%% to %d%%%s" % [roundi(data.battery * 100.0), roundi(data.battery_after * 100.0), ", charging" if data.charging else ""])
	lines.append("We allow %s triangles and %d draws today. The largest garden there can be has %d squares." % [_commas(ALLOWED[0]), ALLOWED[1], GARDEN])
	return "\n".join(lines)


## One line for the page about how the game runs, or "".
func in_short() -> String:
	if data.is_empty() or data.warm.is_empty():
		return ""
	var last: Array = data.warm[-1]
	return "Stress test: %s triangles and %d draws after %s" % [_commas(last[2]), last[3], _long(data.warmed)]


func _most(what: String, p: Dictionary) -> String:
	if int(p.many) < 0:
		return "not steady even with nothing added"
	var size := "%d squares, " % int(p.squares) if what == "garden" else ""
	var more := {"most": ", and it could take more", "memory": ", where memory ran short", "frames": ""}.get(p.get("why", ""), " so far") as String
	return "%s%s triangles, %d draws%s" % [size, _commas(p.triangles), int(p.draws), more]


func _ending() -> String:
	var away := " The app was put away %s." % ("once" if data.away == 1 else "%d times" % data.away) if data.away > 0 else ""
	match data.ended:
		"done": return "It ran to the end." + away
		"hot": return "It stopped because the phone was very hot." + away
		"saving": return "It stopped because Low Power Mode was switched on, which halves the frames." + away
		"closed": return "The app closed by itself at %s triangles, %d draws." % [_commas(data.now.get("triangles", 0)), int(data.now.get("draws", 0))] + away
		"away": return "The app was closed while it was put away." + away
	return "It was stopped by hand." + away


static func _long(seconds: float) -> String:
	return "%d seconds" % roundi(seconds) if seconds < 90.0 else "%d minutes" % roundi(seconds / 60.0)


static func _times(what: float, of: float) -> String:
	return "%.1f" % (what / of)


static func _commas(of: float) -> String:
	var digits := str(roundi(of))
	var out := ""
	for i in digits.length():
		out += ("," if i > 0 and (digits.length() - i) % 3 == 0 else "") + digits[i]
	return out
