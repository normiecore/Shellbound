class_name Gauge
extends Node
## Keeps count of how smoothly the game runs, place by place, and how hot the phone says it is, so that a tester can send
## it in two touches. Everything stays on the phone until they do. It also passes on what the phone knows about its
## owner's wishes: larger text, less movement, and whether something else, such as the news, is playing.

const FILE := "user://how_it_runs.json"
const HEAT := ["normal", "a little warm", "hot", "very hot"]
const SLOW := 0.025  ## A frame longer than this is seen as a stutter at 60 a second. At 30 it is twice as long.
const ASK_AFTER := 720.0  ## Seconds of play before a tester is asked, once for each version.
const JUST := 0.6  ## Seconds for which something that has happened may be the cause of a pause.
const MOVES := {"HOME": "coming home", "PROW": "sitting down between the eyes", "LOOKING": "looking at the whole crab", "SHORE": "stepping ashore", "MOVING": "leaving", "PASTIME": "beginning a pastime"}
const PLACES := {"home": "At home", "seat": "Between the eyes", "crab": "The whole crab", "book": "Crab book", "long_sand": "Long Sand", "river_mouth": "River Mouth",
	"green_pool": "Green Pool", "dunes": "Dunes", "middle": "The Middle", "burrows": "The Burrows", "washing_cove": "Washing Cove", "iceberg": "Near an iceberg", "grass_shoulder": "Grass Shoulder", "sounding_caves": "Sounding Caves"}

var game: Node
var phone := {}  ## What the phone last said about itself: heat, saving, battery, charging, model, system, other_sound, less_motion, text.
var data := {}
var ticks: Callable = Time.get_ticks_usec  ## A test counts frames instead.
var _apple: Node
var _before := 0
var _look_in := 0.0
var _save_in := 30.0
var _skip := 30  ## Frames left out, after starting or coming back.
var _asking := 0.0
var _was := {}  ## How things stood in the last frame. See _notice.
var _lately := ""
var _lately_at := -99.0  ## In seconds of play.


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	_apple = game.backup.apple
	if _apple:
		_apple.happened.connect(_on_apple)
		_apple.ask("phone")
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if kept is Dictionary and kept.get("version") == game.version_text() and kept.get("places") is Dictionary:
		data = kept
	else:
		data = {"version": game.version_text(), "places": {}, "heat": [0.0, 0.0, 0.0, 0.0], "played": 0.0, "asked": false, "less_sharp": 0.0}


func _on_apple(event: Dictionary) -> void:
	if event.get("e") != "phone":
		return
	var first := phone.is_empty()
	phone = event
	game.look.set_heat(clampi(int(event.get("heat", 0)), 0, 3))
	game.look.set_saving(event.get("saving", false))
	game.sound.others = event.get("other_sound", false)
	if first:
		data["battery_from"] = [event.get("battery", -1.0), data.played]
	if first or game.wishes_changed():
		game.apply_wishes()


## Where the time is being counted, or "" while moving between places.
func _here() -> String:
	if game.crabs.book and is_instance_valid(game.crabs.book):
		return "book"
	match game.mode:
		game.Mode.HOME: return "iceberg" if Berg.is_near(game.sim) else "home"
		game.Mode.PROW: return "seat"
		game.Mode.LOOKING: return "crab"
		game.Mode.SHORE: return game.ashore.part().place
	return ""


func _process(_dt: float) -> void:
	var now: int = ticks.call()
	var took := (now - _before) / 1000000.0
	_before = now
	if game.mode == game.Mode.LOADING:
		_skip = 30
		return
	_look_in -= took
	if _look_in <= 0.0:
		_look_in = 10.0
		if _apple:
			_apple.ask("phone")
	if _skip > 0 or took > 1.0:  # Not the first frames, nor the gap while the phone was put away.
		_skip -= 1
		return
	data.played += took
	_notice()
	data.heat[clampi(int(phone.get("heat", 0)), 0, 3)] += took
	if game.look.sharpness() < Look.SHARPNESS[0]:
		data.less_sharp += took
	var place := _here()
	if place != "":
		var p: Array = data.places.get_or_add(place, [0, 0.0, 0, 0.0, ""])  # Frames, seconds, slow frames, the longest, and what had just happened then.
		p[0] += 1
		p[1] += took
		p[2] += int(took > (SLOW * 2.0 if game.look.is_halved() else SLOW))
		if took > p[3]:
			p[3] = took
			p.resize(5)
			p[4] = _lately if data.played - _lately_at < JUST + took else ""
	_save_in -= took
	if _save_in <= 0.0:
		_save_in = 30.0
		save()
	_perhaps_ask(took)


## What has changed since the last frame, in words for the tester's page, so that a long pause can be traced to its cause.
func _notice() -> void:
	var now := {
		"mode": game.mode,
		"page": game.hud.is_covered(),
		"sheet": game.hud.is_open(),
		"satchel": game.hud.cloth.open,
		"passing": game.wildlife.going_by.id,
		"light": game.light_now(),
		"walking": game.sim.is_walking(),
		"saving": game.save_file.is_writing(),
	}
	for what: String in now:
		if _was.is_empty() or _was[what] == now[what]:
			continue
		var words := ""
		match what:
			"mode": words = MOVES.get(game.Mode.find_key(game.mode), "")
			"page": words = "opening a page" if now.page else "closing a page"
			"sheet": words = "opening a note" if now.sheet else "closing a note"
			"satchel": words = "opening the satchel" if now.satchel else "closing the satchel"
			"passing": words = "an animal passing by" if now.passing != "" else ""
			"light": words = "the light changing"
			"walking": words = "the crab setting off" if now.walking else "the crab arriving"
			"saving": words = "saving" if now.saving else ""
		if words != "":
			_lately = words
			_lately_at = data.played
			break  # The first in the list is what the others came from.
	_was = now


func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_skip = 30
		if not data.is_empty():
			save()


## Once for each test version, at a quiet moment at home.
func _perhaps_ask(dt: float) -> void:
	if data.asked or data.played < ASK_AFTER or _apple == null or not ProjectSettings.get_setting("shellbound/test_version", false):
		return
	var calm: bool = game.mode == game.Mode.HOME and not game.hud.is_open() and not game.hud.cloth.open and game.hud.toast_text() == "" \
			and not game.hands.busy() and not game.chores.busy() and not game.crabs.busy() and not game.postcards.is_open() and game.travel.untouched > 4.0 and game.travel.untouched < 40.0
	_asking = _asking + dt if calm else 0.0
	if _asking < 1.5:
		return
	data.asked = true
	save()
	game.hud.open_choice("Would you send us how smoothly %s runs on your phone? It's only numbers, and you see them first." % GameName.text(),
		[["Show me", open_page.bind(game.hud.close)], ["No thanks", game.hud.close]])


# --- The page and the message ---------------------------------------------------------------------------------------


func open_page(back: Callable) -> void:
	var answers := []
	if _apple:
		answers.append(["Send it", send])
	else:
		answers.append(["Copy it", func() -> void:
			DisplayServer.clipboard_set(report())
			game.hud.close()
			game.hud.say("Copied. Paste it into a message.", 4.0)])
	answers.append(["Back", back])
	game.hud.open_note(report(), answers)


func send() -> void:
	save()
	_apple.ask("share", {"text": report()})


func report() -> String:
	var lines: Array[String] = ["How %s runs" % GameName.text(), data.version]
	if not phone.is_empty():
		lines.append("%s, iOS %s%s" % [phone.get("model", "iPhone"), phone.get("system", "?"), ", Low Power Mode on" if phone.get("saving", false) else ""])
	lines.append("Played %s in this version" % _minutes(data.played))
	lines.append("")
	lines.append("Frames a second (%s):" % ("30 was chosen" if game.look.wanted == 30 else "30 now, because 60 was too much" if game.look.is_halved() else "60 is the aim"))
	var some := false
	for id: String in data.places:
		var p: Array = data.places[id]
		if p[1] < 3.0:
			continue
		some = true
		lines.append("%s: %d, %s of frames slow, longest %d ms%s" % [PLACES.get(id, id), roundi(p[0] / p[1]), _share(p[2] / float(p[0])), roundi(p[3] * 1000.0), " after " + p[4] if p.size() > 4 and p[4] else ""])
	if not some:
		lines.append("Not counted yet. Play for a minute first.")
	lines.append("")
	if phone.is_empty():
		lines.append("Heat: this phone doesn't say")
	else:
		var heat: Array[String] = []
		for i in 4:
			if data.heat[i] >= 1.0:
				heat.append("%s for %s" % [HEAT[i], _minutes(data.heat[i])])
		lines.append("Heat: now %s%s" % [HEAT[clampi(int(phone.get("heat", 0)), 0, 3)], ". So far " + ", ".join(heat) if not heat.is_empty() else ""])
		var from: Array = data.get("battery_from", [-1.0, 0.0])
		if float(phone.get("battery", -1.0)) >= 0.0 and float(from[0]) >= 0.0:
			lines.append("Battery: %d%% to %d%% over %s%s" % [roundi(float(from[0]) * 100.0), roundi(float(phone.battery) * 100.0), _minutes(data.played - float(from[1])), ", charging" if phone.get("charging", false) else ""])
	lines.append("Drawn at %s of full sharpness%s" % [_share(game.look.sharpness() / Look.SHARPNESS[0]), ", less for %s" % _minutes(data.less_sharp) if data.less_sharp >= 1.0 else ""])
	return "\n".join(lines)


static func _share(of: float) -> String:
	return "%s%%" % (str(roundi(of * 100.0)) if of >= 0.1 or of == 0.0 else "%.1f" % (of * 100.0))


static func _minutes(seconds: float) -> String:
	if seconds < 90.0:
		return "%d seconds" % roundi(seconds)
	return "%d minutes" % roundi(seconds / 60.0)
